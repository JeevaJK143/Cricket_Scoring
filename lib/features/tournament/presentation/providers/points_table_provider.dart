import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/database/db_balls.dart';
import '../../domain/services/match_result_calculator.dart';
import '../../domain/services/points_table_calculator.dart';
import 'fixture_list_provider.dart';
import 'team_list_provider.dart';

/// Recomputed from ball-by-ball data on every read — cheap enough for the
/// match counts a local tournament has, and always correct even if a match
/// finished before its fixture's status caught up.
final pointsTableProvider = FutureProvider.family<List<PointsTableRow>, int>((ref, tournamentId) async {
  final teams = ref.watch(teamListProvider(tournamentId));
  final fixtures = ref.watch(fixtureListProvider(tournamentId));

  final db = await DBBalls.instance.database;
  final playerRows = await db.query('players');
  final playerTeamMap = {
    for (final p in playerRows) p['id'] as int: p['team_id'] as int,
  };

  final results = <MatchResultSummary>[];
  for (final fixture in fixtures) {
    if (fixture.matchId == null) continue;
    final match = await DBBalls.instance.getMatch(fixture.matchId!);
    if (match == null) continue;

    final balls = await DBBalls.instance.getBallsByMatch(fixture.matchId!);
    final oversLimit = match['overs'] as int? ?? 20;
    final playersPerSide = match['players_per_side'] as int? ?? 11;
    final lastManStands = (match['last_man_stands'] as int? ?? 0) == 1;
    final wicketLimit = lastManStands ? playersPerSide : playersPerSide - 1;

    final summary = MatchResultCalculator.compute(
      balls: balls,
      playerTeamMap: playerTeamMap,
      oversLimit: oversLimit,
      wicketLimit: wicketLimit,
      wideRun: match['wide_run'] as int? ?? 1,
      noBallRun: match['no_ball_run'] as int? ?? 1,
    );
    if (summary != null) results.add(summary);
  }

  return PointsTableCalculator.compute(teams: teams, results: results);
});
