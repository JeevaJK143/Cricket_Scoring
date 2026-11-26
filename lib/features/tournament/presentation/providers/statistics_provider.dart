import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/database/db_balls.dart';
import '../../data/models/player_model.dart';
import '../../domain/services/match_stats_extractor.dart';
import '../../domain/services/tournament_statistics_calculator.dart';
import 'fixture_list_provider.dart';
import 'team_list_provider.dart';

final statisticsProvider = FutureProvider.family<TournamentStatisticsData, int>((ref, tournamentId) async {
  final teams = ref.watch(teamListProvider(tournamentId));
  final fixtures = ref.watch(fixtureListProvider(tournamentId));
  final teamIds = teams.where((t) => t.id != null).map((t) => t.id!).toSet();

  final db = await DBBalls.instance.database;
  final playerRows = await db.query('players');
  final players = playerRows.map((e) => Player.fromMap(e)).where((p) => teamIds.contains(p.teamId)).toList();
  final playerTeamMap = {for (final p in players) if (p.id != null) p.id!: p.teamId};

  final breakdowns = <MatchStatsBreakdown>[];
  for (final fixture in fixtures) {
    if (fixture.matchId == null) continue;
    final match = await DBBalls.instance.getMatch(fixture.matchId!);
    if (match == null) continue;

    final balls = await DBBalls.instance.getBallsByMatch(fixture.matchId!);
    final playersPerSide = match['players_per_side'] as int? ?? 11;
    final lastManStands = (match['last_man_stands'] as int? ?? 0) == 1;

    final breakdown = MatchStatsExtractor.extract(
      balls: balls,
      playerTeamMap: playerTeamMap,
      teams: teams,
      players: players,
      oversLimit: match['overs'] as int? ?? 20,
      wicketLimit: lastManStands ? playersPerSide : playersPerSide - 1,
      wideRun: match['wide_run'] as int? ?? 1,
      noBallRun: match['no_ball_run'] as int? ?? 1,
    );
    if (breakdown != null) breakdowns.add(breakdown);
  }

  return TournamentStatisticsCalculator.compute(teams: teams, players: players, breakdowns: breakdowns);
});
