import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/database/db_balls.dart';
import '../../domain/repositories/fixture_repository.dart';
import '../../domain/services/fixture_generator.dart';
import '../../domain/services/match_result_calculator.dart';
import '../../data/models/fixture_model.dart';
import '../../data/models/team_model.dart';
import '../../data/repositories/fixture_repository_impl.dart';
import '../../data/datasources/fixture_local_datasource.dart';

final fixtureRepositoryProvider = Provider<FixtureRepository>((ref) {
  return FixtureRepositoryImpl(
    localDataSource: FixtureLocalDataSourceImpl(),
  );
});

class FixtureListNotifier extends StateNotifier<List<Fixture>> {
  final FixtureRepository _repository;
  final int _tournamentId;

  FixtureListNotifier(this._repository, this._tournamentId) : super([]) {
    loadFixtures();
  }

  Future<void> loadFixtures() async {
    final fixtures = await _repository.getFixturesByTournament(_tournamentId);
    state = fixtures;
    await _syncLiveFixturesToCompleted(fixtures);
  }

  /// A fixture is flipped to 'Live' the moment its match is created, but
  /// nothing else updates it from there — the match-scoring screen doesn't
  /// know fixtures exist. So on every load, check any still-'Live' fixture
  /// against its match's actual ball-by-ball state and flip it to
  /// 'Completed' once the match has actually finished.
  Future<void> _syncLiveFixturesToCompleted(List<Fixture> fixtures) async {
    final liveWithMatch = fixtures.where((f) => f.status == 'Live' && f.matchId != null).toList();
    if (liveWithMatch.isEmpty) return;

    bool changed = false;
    for (final fixture in liveWithMatch) {
      final match = await DBBalls.instance.getMatch(fixture.matchId!);
      if (match == null) continue;

      final balls = await DBBalls.instance.getBallsByMatch(fixture.matchId!);
      final db = await DBBalls.instance.database;
      final playerRows = await db.query('players');
      final playerTeamMap = {for (final p in playerRows) p['id'] as int: p['team_id'] as int};

      final playersPerSide = match['players_per_side'] as int? ?? 11;
      final lastManStands = (match['last_man_stands'] as int? ?? 0) == 1;
      final summary = MatchResultCalculator.compute(
        balls: balls,
        playerTeamMap: playerTeamMap,
        oversLimit: match['overs'] as int? ?? 20,
        wicketLimit: lastManStands ? playersPerSide : playersPerSide - 1,
        wideRun: match['wide_run'] as int? ?? 1,
        noBallRun: match['no_ball_run'] as int? ?? 1,
      );

      if (summary != null && summary.isComplete) {
        await _repository.updateFixture(fixture.copyWith(status: 'Completed'));
        changed = true;
      }
    }

    if (changed) {
      state = await _repository.getFixturesByTournament(_tournamentId);
    }
  }

  /// Generates fixtures for [stage] and appends them to any existing ones.
  /// Callers should confirm with the user before calling this again on a
  /// tournament that already has fixtures (use [regenerate] to replace).
  Future<void> generateFixtures({
    required String stage, // 'League' | 'RoundRobin' | 'Knockout' | 'LeagueKnockout'
    required List<Team> teams,
    bool homeAndAway = false,
    bool shuffle = false,
    int qualifiers = 4,
    String? venue,
    bool regenerate = false,
  }) async {
    if (regenerate) {
      await _repository.deleteFixturesByTournament(_tournamentId);
    }

    List<Fixture> drafts;
    switch (stage) {
      case 'RoundRobin':
      case 'League':
        drafts = FixtureGenerator.generateRoundRobin(
          tournamentId: _tournamentId,
          teams: teams,
          homeAndAway: homeAndAway,
          shuffle: shuffle,
          venue: venue,
        );
        break;
      case 'Knockout':
        drafts = FixtureGenerator.generateKnockout(
          tournamentId: _tournamentId,
          teams: teams,
          shuffle: shuffle,
          venue: venue,
        );
        break;
      case 'LeagueKnockout':
        drafts = FixtureGenerator.generateLeagueKnockout(
          tournamentId: _tournamentId,
          teams: teams,
          qualifiers: qualifiers,
          homeAndAway: homeAndAway,
          shuffle: shuffle,
          venue: venue,
        );
        break;
      default:
        drafts = [];
    }

    if (drafts.isNotEmpty) {
      await _repository.createFixtures(drafts);
    }
    await loadFixtures();
  }

  Future<void> addFixture(Fixture fixture) async {
    await _repository.createFixture(fixture);
    await loadFixtures();
  }

  Future<void> updateFixture(Fixture fixture) async {
    await _repository.updateFixture(fixture);
    await loadFixtures();
  }

  Future<void> deleteFixture(int id) async {
    await _repository.deleteFixture(id);
    await loadFixtures();
  }

  Future<void> clearAllFixtures() async {
    await _repository.deleteFixturesByTournament(_tournamentId);
    await loadFixtures();
  }
}

final fixtureListProvider =
    StateNotifierProvider.family<FixtureListNotifier, List<Fixture>, int>((ref, tournamentId) {
  final repo = ref.watch(fixtureRepositoryProvider);
  return FixtureListNotifier(repo, tournamentId);
});
