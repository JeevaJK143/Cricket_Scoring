import 'tournament_statistics_calculator.dart';

class AwardWinner {
  final String playerName;
  final String teamName;
  final String detail; // human-readable stat line backing the award
  const AwardWinner({required this.playerName, required this.teamName, required this.detail});
}

class TournamentAwards {
  AwardWinner? orangeCap; // most runs
  AwardWinner? purpleCap; // most wickets
  AwardWinner? bestBatter; // best average (min innings)
  AwardWinner? bestBowler; // best bowling average (min wickets)
  AwardWinner? bestFielder; // most dismissals
  AwardWinner? bestAllRounder; // composite bat+bowl contribution
  AwardWinner? mostValuablePlayer; // composite bat+bowl+field contribution
  AwardWinner? playerOfTheTournament; // mirrors MVP
  String? fairPlayTeamUnavailableReason;
  String? emergingPlayerUnavailableReason;
}

class AwardsCalculator {
  static const int minInningsForBestBatter = 2;
  static const int minWicketsForBestBowler = 3;

  static TournamentAwards compute(TournamentStatisticsData data) {
    final awards = TournamentAwards();

    if (data.batting.isNotEmpty) {
      final top = data.batting.first; // already sorted by runs desc
      awards.orangeCap = AwardWinner(playerName: top.playerName, teamName: top.teamName, detail: '${top.runs} runs');
    }

    if (data.bowling.isNotEmpty) {
      final top = data.bowling.first; // already sorted by wickets desc
      awards.purpleCap = AwardWinner(playerName: top.playerName, teamName: top.teamName, detail: '${top.wickets} wickets');
    }

    final qualifiedBatters = data.batting.where((b) => b.innings >= minInningsForBestBatter).toList()
      ..sort((a, b) => b.average.compareTo(a.average));
    final bestBatterSource = qualifiedBatters.isNotEmpty ? qualifiedBatters.first : (data.batting.isNotEmpty ? data.batting.first : null);
    if (bestBatterSource != null) {
      awards.bestBatter = AwardWinner(
        playerName: bestBatterSource.playerName,
        teamName: bestBatterSource.teamName,
        detail: 'Avg ${bestBatterSource.average.toStringAsFixed(1)} (${bestBatterSource.runs} runs)',
      );
    }

    final qualifiedBowlers = data.bowling.where((b) => b.wickets >= minWicketsForBestBowler).toList()
      ..sort((a, b) => a.average.compareTo(b.average));
    final bestBowlerSource = qualifiedBowlers.isNotEmpty ? qualifiedBowlers.first : (data.bowling.isNotEmpty ? data.bowling.first : null);
    if (bestBowlerSource != null) {
      awards.bestBowler = AwardWinner(
        playerName: bestBowlerSource.playerName,
        teamName: bestBowlerSource.teamName,
        detail: 'Avg ${bestBowlerSource.average.toStringAsFixed(1)} (${bestBowlerSource.wickets} wkts)',
      );
    }

    if (data.fielding.isNotEmpty) {
      final top = data.fielding.first; // already sorted by dismissals desc
      if (top.dismissals > 0) {
        awards.bestFielder = AwardWinner(
          playerName: top.playerName,
          teamName: top.teamName,
          detail: '${top.dismissals} dismissals (${top.catches}c ${top.runOuts}ro ${top.stumpings}st)',
        );
      }
    }

    // Composite scores — transparent, documented heuristics (the spec
    // doesn't define exact MVP/all-rounder formulas):
    //   MVP score        = runs + wickets*20 + fielding dismissals*10
    //   All-rounder score = same, but only among players who both batted
    //                       and bowled at least once (specialists excluded)
    final battingById = {for (final b in data.batting) b.playerId: b};
    final bowlingById = {for (final b in data.bowling) b.playerId: b};
    final fieldingById = {for (final f in data.fielding) f.playerId: f};
    final allPlayerIds = {...battingById.keys, ...bowlingById.keys, ...fieldingById.keys};

    double mvpScore(int id) {
      final runs = battingById[id]?.runs ?? 0;
      final wickets = bowlingById[id]?.wickets ?? 0;
      final dismissals = fieldingById[id]?.dismissals ?? 0;
      return runs + wickets * 20 + dismissals * 10;
    }

    if (allPlayerIds.isNotEmpty) {
      final rankedByMvp = allPlayerIds.toList()..sort((a, b) => mvpScore(b).compareTo(mvpScore(a)));
      final topId = rankedByMvp.first;
      if (mvpScore(topId) > 0) {
        final name = battingById[topId]?.playerName ?? bowlingById[topId]?.playerName ?? fieldingById[topId]?.playerName ?? 'Player';
        final team = battingById[topId]?.teamName ?? bowlingById[topId]?.teamName ?? fieldingById[topId]?.teamName ?? '';
        final runs = battingById[topId]?.runs ?? 0;
        final wickets = bowlingById[topId]?.wickets ?? 0;
        final winner = AwardWinner(playerName: name, teamName: team, detail: '$runs runs, $wickets wickets');
        awards.mostValuablePlayer = winner;
        awards.playerOfTheTournament = winner;
      }

      final allRounderIds = allPlayerIds.where((id) => (battingById[id]?.runs ?? 0) > 0 && (bowlingById[id]?.wickets ?? 0) > 0).toList()
        ..sort((a, b) => mvpScore(b).compareTo(mvpScore(a)));
      if (allRounderIds.isNotEmpty) {
        final id = allRounderIds.first;
        awards.bestAllRounder = AwardWinner(
          playerName: battingById[id]?.playerName ?? '',
          teamName: battingById[id]?.teamName ?? '',
          detail: '${battingById[id]?.runs ?? 0} runs, ${bowlingById[id]?.wickets ?? 0} wickets',
        );
      }
    }

    awards.emergingPlayerUnavailableReason = 'Requires player age/debut-tournament data, which this app doesn\'t track yet.';
    awards.fairPlayTeamUnavailableReason = 'Requires per-match discipline/conduct records, which aren\'t tracked yet.';

    return awards;
  }
}
