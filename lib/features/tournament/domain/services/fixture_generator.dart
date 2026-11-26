import 'dart:math';

import '../../data/models/fixture_model.dart';
import '../../data/models/team_model.dart';

/// Pure fixture-generation logic — no DB access, so it's easy to test and
/// to preview a draft before the user commits it.
class FixtureGenerator {
  /// Round Robin — every team plays every other team once (or twice, for
  /// home & away). Uses the standard "circle method" so rounds are balanced.
  static List<Fixture> generateRoundRobin({
    required int tournamentId,
    required List<Team> teams,
    bool homeAndAway = false,
    bool shuffle = false,
    String? venue,
  }) {
    if (teams.length < 2) return [];

    final ordered = List<Team>.from(teams);
    if (shuffle) ordered.shuffle(Random());

    final List<Team?> arr = List<Team?>.from(ordered);
    final bool hasBye = arr.length % 2 != 0;
    if (hasBye) arr.add(null); // dummy "bye" opponent

    final n = arr.length;
    final rounds = n - 1;
    final half = n ~/ 2;
    final List<List<Fixture>> firstLeg = [];

    List<Team?> current = List<Team?>.from(arr);
    for (int r = 0; r < rounds; r++) {
      final roundFixtures = <Fixture>[];
      for (int i = 0; i < half; i++) {
        final t1 = current[i];
        final t2 = current[n - 1 - i];
        if (t1 != null && t2 != null) {
          roundFixtures.add(Fixture(
            tournamentId: tournamentId,
            round: 'Round ${r + 1}',
            stage: 'RoundRobin',
            venue: venue,
            teamAId: t1.id,
            teamBId: t2.id,
          ));
        }
      }
      firstLeg.add(roundFixtures);

      // Rotate: keep index 0 fixed, rotate the rest.
      final last = current.removeLast();
      current.insert(1, last);
    }

    final all = <Fixture>[];
    int matchNumber = 1;
    for (final round in firstLeg) {
      for (final f in round) {
        all.add(f.copyWith(matchNumber: matchNumber++));
      }
    }

    if (homeAndAway) {
      for (final round in firstLeg) {
        for (final f in round) {
          all.add(Fixture(
            tournamentId: tournamentId,
            round: '${f.round} (Return Leg)',
            stage: 'RoundRobin',
            venue: venue,
            teamAId: f.teamBId,
            teamBId: f.teamAId,
            matchNumber: matchNumber++,
          ));
        }
      }
    }

    return all;
  }

  /// Single-elimination knockout bracket. Byes (when the team count isn't a
  /// power of two) auto-advance a team to round 2 without a fixture.
  /// Rounds beyond the first use placeholder text ("Winner of Match N")
  /// until the earlier match is actually played.
  static List<Fixture> generateKnockout({
    required int tournamentId,
    required List<Team> teams,
    bool shuffle = false,
    String? venue,
  }) {
    if (teams.length < 2) return [];

    final ordered = List<Team>.from(teams);
    if (shuffle) ordered.shuffle(Random());

    final bracketSize = _nextPowerOfTwo(ordered.length);
    final seedOrder = _seedOrder(bracketSize);
    final slots = seedOrder
        .map((seed) => seed <= ordered.length ? ordered[seed - 1] : null)
        .toList();

    final fixtures = <Fixture>[];
    int matchNumber = 1;

    // _Slot represents either a resolved team or a not-yet-known advancer
    // (identified by the match number that will decide it).
    List<_Slot> current = [for (final t in slots) t != null ? _Slot.team(t) : _Slot.bye()];

    int matchesInRound = current.length ~/ 2;
    while (matchesInRound >= 1) {
      final roundLabel = _roundLabel(matchesInRound);
      final next = <_Slot>[];

      for (int i = 0; i < current.length; i += 2) {
        final a = current[i];
        final b = current[i + 1];

        if (a.isBye && b.isBye) {
          // Shouldn't happen with a correctly-sized bracket; guard anyway.
          next.add(_Slot.bye());
          continue;
        }
        if (a.isBye) {
          next.add(b); // b auto-advances
          continue;
        }
        if (b.isBye) {
          next.add(a); // a auto-advances
          continue;
        }

        final thisMatchNumber = matchNumber++;
        fixtures.add(Fixture(
          tournamentId: tournamentId,
          matchNumber: thisMatchNumber,
          round: roundLabel,
          stage: 'Knockout',
          venue: venue,
          teamAId: a.team?.id,
          teamBId: b.team?.id,
          teamAPlaceholder: a.team == null ? a.placeholder : null,
          teamBPlaceholder: b.team == null ? b.placeholder : null,
        ));
        next.add(_Slot.pending('Winner of Match $thisMatchNumber'));
      }

      current = next;
      matchesInRound = current.length ~/ 2;
      if (current.length == 1) break;
    }

    return fixtures;
  }

  /// League phase (round robin) followed by a knockout stage among the top
  /// N finishers. Standings aren't known yet, so the knockout fixtures use
  /// placeholders ("Group Rank 1", "Group Rank 2", ...) — once the Points
  /// Table module exists, those placeholders can be backfilled with the
  /// actual qualifying teams.
  static List<Fixture> generateLeagueKnockout({
    required int tournamentId,
    required List<Team> teams,
    int qualifiers = 4,
    bool homeAndAway = false,
    bool shuffle = false,
    String? venue,
  }) {
    final league = generateRoundRobin(
      tournamentId: tournamentId,
      teams: teams,
      homeAndAway: homeAndAway,
      shuffle: shuffle,
      venue: venue,
    ).map((f) => f.copyWith(round: 'League - ${f.round}')).toList();

    if (qualifiers < 2) return league;

    int matchNumber = (league.isEmpty ? 0 : league.last.matchNumber ?? league.length) + 1;
    final placeholderTeams = List.generate(qualifiers, (i) => 'Group Rank ${i + 1}');

    final bracketSize = _nextPowerOfTwo(qualifiers);
    final seedOrder = _seedOrder(bracketSize);
    final slots = seedOrder
        .map((seed) => seed <= qualifiers ? placeholderTeams[seed - 1] : null)
        .toList();

    final knockout = <Fixture>[];
    List<String?> current = slots;
    int matchesInRound = current.length ~/ 2;

    // Track byes as immediate advancers (rare unless qualifiers isn't a power of 2).
    while (matchesInRound >= 1) {
      final roundLabel = _roundLabel(matchesInRound);
      final next = <String?>[];
      for (int i = 0; i < current.length; i += 2) {
        final a = current[i];
        final b = current[i + 1];
        if (a == null && b == null) {
          next.add(null);
          continue;
        }
        if (a == null) {
          next.add(b);
          continue;
        }
        if (b == null) {
          next.add(a);
          continue;
        }
        final thisMatchNumber = matchNumber++;
        knockout.add(Fixture(
          tournamentId: tournamentId,
          matchNumber: thisMatchNumber,
          round: 'Knockout - $roundLabel',
          stage: 'LeagueKnockout',
          venue: venue,
          teamAPlaceholder: a,
          teamBPlaceholder: b,
        ));
        next.add('Winner of Match $thisMatchNumber');
      }
      current = next;
      matchesInRound = current.length ~/ 2;
      if (current.length == 1) break;
    }

    return [...league, ...knockout];
  }

  static int _nextPowerOfTwo(int n) {
    int size = 1;
    while (size < n) {
      size *= 2;
    }
    return size;
  }

  /// Standard tournament seeding order so top seeds don't meet early.
  /// e.g. size=8 -> [1, 8, 4, 5, 2, 7, 3, 6]
  static List<int> _seedOrder(int size) {
    if (size <= 1) return [1];
    final prev = _seedOrder(size ~/ 2);
    final result = <int>[];
    for (final s in prev) {
      result.add(s);
      result.add(size + 1 - s);
    }
    return result;
  }

  static String _roundLabel(int matchesInRound) {
    switch (matchesInRound) {
      case 1:
        return 'Final';
      case 2:
        return 'Semi Final';
      case 4:
        return 'Quarter Final';
      default:
        return 'Round of ${matchesInRound * 2}';
    }
  }
}

class _Slot {
  final Team? team;
  final String? placeholder;
  final bool isBye;

  _Slot._(this.team, this.placeholder, this.isBye);

  factory _Slot.team(Team team) => _Slot._(team, null, false);
  factory _Slot.pending(String placeholder) => _Slot._(null, placeholder, false);
  factory _Slot.bye() => _Slot._(null, null, true);
}
