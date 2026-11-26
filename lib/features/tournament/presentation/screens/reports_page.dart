import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/utils/colors.dart';
import '../../../../core/database/db_balls.dart';
import '../../data/models/fixture_model.dart';
import '../../data/models/team_model.dart';
import '../../data/models/player_model.dart';
import '../../domain/services/report_builder.dart';
import '../../domain/services/match_stats_extractor.dart';
import '../providers/team_list_provider.dart';
import '../providers/fixture_list_provider.dart';
import '../providers/points_table_provider.dart';
import '../providers/statistics_provider.dart';
import '../providers/awards_provider.dart';
import '../providers/tournament_provider.dart';
import 'report_viewer_page.dart';

class ReportsPage extends ConsumerWidget {
  final int tournamentId;
  const ReportsPage({required this.tournamentId, super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      appBar: AppBar(title: const Text('Reports'), backgroundColor: const Color(0xFF2E4172), foregroundColor: Colors.white),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _tile(context, 'Tournament Report', 'Overview + standings', Icons.summarize, () => _openTournamentReport(context, ref)),
          _tile(context, 'Points Table', 'Standings & NRR', Icons.leaderboard, () => _openPointsTableReport(context, ref)),
          _tile(context, 'Batting Report', 'All players, tournament-wide', Icons.sports_cricket, () => _openBattingReport(context, ref)),
          _tile(context, 'Bowling Report', 'All players, tournament-wide', Icons.sports_baseball, () => _openBowlingReport(context, ref)),
          _tile(context, 'Awards Report', 'Orange Cap, MVP & more', Icons.emoji_events, () => _openAwardsReport(context, ref)),
          _tile(context, 'Match Report', 'Result summary for one match', Icons.description, () => _openMatchPicker(context, ref)),
          _tile(context, 'Scorecard', 'Full batting & bowling for one match', Icons.receipt_long, () => _openMatchPicker(context, ref)),
        ],
      ),
    );
  }

  Widget _tile(BuildContext context, String title, String subtitle, IconData icon, VoidCallback onTap) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      color: AppColors.cardBackground,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        leading: Icon(icon, color: const Color(0xFFFBC02D)),
        title: Text(title, style: TextStyle(color: AppColors.textPrimary)),
        subtitle: Text(subtitle, style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
        trailing: Icon(Icons.chevron_right, color: AppColors.textTertiary),
        onTap: onTap,
      ),
    );
  }

  Future<T> _withLoading<T>(BuildContext context, Future<T> Function() action) async {
    showDialog(context: context, barrierDismissible: false, builder: (_) => const Center(child: CircularProgressIndicator()));
    try {
      final result = await action();
      if (context.mounted) Navigator.pop(context);
      return result;
    } catch (e) {
      if (context.mounted) Navigator.pop(context);
      rethrow;
    }
  }

  void _openViewer(BuildContext context, ReportDocument doc) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => ReportViewerPage(document: doc)));
  }

  Future<void> _openPointsTableReport(BuildContext context, WidgetRef ref) async {
    final tournament = await _withLoading(context, () => ref.read(tournamentDetailProvider(tournamentId).future));
    if (tournament == null || !context.mounted) return;
    final rows = await ref.read(pointsTableProvider(tournamentId).future);
    if (!context.mounted) return;
    _openViewer(context, ReportBuilder.pointsTableReport(tournament, rows));
  }

  Future<void> _openBattingReport(BuildContext context, WidgetRef ref) async {
    final tournament = await _withLoading(context, () => ref.read(tournamentDetailProvider(tournamentId).future));
    if (tournament == null || !context.mounted) return;
    final stats = await ref.read(statisticsProvider(tournamentId).future);
    if (!context.mounted) return;
    _openViewer(context, ReportBuilder.battingReport(tournament, stats.batting));
  }

  Future<void> _openBowlingReport(BuildContext context, WidgetRef ref) async {
    final tournament = await _withLoading(context, () => ref.read(tournamentDetailProvider(tournamentId).future));
    if (tournament == null || !context.mounted) return;
    final stats = await ref.read(statisticsProvider(tournamentId).future);
    if (!context.mounted) return;
    _openViewer(context, ReportBuilder.bowlingReport(tournament, stats.bowling));
  }

  Future<void> _openAwardsReport(BuildContext context, WidgetRef ref) async {
    final tournament = await _withLoading(context, () => ref.read(tournamentDetailProvider(tournamentId).future));
    if (tournament == null || !context.mounted) return;
    final awards = await ref.read(awardsProvider(tournamentId).future);
    if (!context.mounted) return;
    _openViewer(context, ReportBuilder.awardsReport(tournament, awards));
  }

  Future<void> _openTournamentReport(BuildContext context, WidgetRef ref) async {
    final tournament = await _withLoading(context, () => ref.read(tournamentDetailProvider(tournamentId).future));
    if (tournament == null || !context.mounted) return;
    final teams = ref.read(teamListProvider(tournamentId));
    final fixtures = ref.read(fixtureListProvider(tournamentId));
    final stats = await ref.read(statisticsProvider(tournamentId).future);
    final pointsTable = await ref.read(pointsTableProvider(tournamentId).future);
    if (!context.mounted) return;
    _openViewer(
      context,
      ReportBuilder.tournamentReport(tournament: tournament, teams: teams, fixtures: fixtures, stats: stats, pointsTable: pointsTable),
    );
  }

  Future<void> _openMatchPicker(BuildContext context, WidgetRef ref) async {
    final fixtures = ref.read(fixtureListProvider(tournamentId)).where((f) => f.matchId != null).toList();
    final teams = ref.read(teamListProvider(tournamentId));
    final teamsById = {for (final t in teams) if (t.id != null) t.id!: t};

    if (fixtures.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('No played matches yet in this tournament.')));
      return;
    }

    final selected = await showDialog<Fixture>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.cardBackground,
        title: Text('Select Match', style: TextStyle(color: AppColors.textPrimary)),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: fixtures.length,
            itemBuilder: (context, i) {
              final f = fixtures[i];
              final aName = f.teamAId != null ? (teamsById[f.teamAId]?.name ?? 'Team A') : (f.teamAPlaceholder ?? 'TBD');
              final bName = f.teamBId != null ? (teamsById[f.teamBId]?.name ?? 'Team B') : (f.teamBPlaceholder ?? 'TBD');
              return ListTile(
                title: Text('$aName vs $bName', style: TextStyle(color: AppColors.textPrimary)),
                subtitle: Text(f.round ?? f.status, style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                onTap: () => Navigator.pop(ctx, f),
              );
            },
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
        ],
      ),
    );
    if (selected == null || !context.mounted) return;

    final doc = await _withLoading(context, () => _buildMatchReport(selected, teamsById));
    if (doc == null) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('This match has no ball data yet.')));
      }
      return;
    }
    if (!context.mounted) return;
    _openViewer(context, doc);
  }

  Future<ReportDocument?> _buildMatchReport(Fixture fixture, Map<int, Team> teamsById) async {
    final match = await DBBalls.instance.getMatch(fixture.matchId!);
    if (match == null) return null;
    final balls = await DBBalls.instance.getBallsByMatch(fixture.matchId!);

    final db = await DBBalls.instance.database;
    final playerRows = await db.query('players');
    final players = playerRows.map((e) => Player.fromMap(e)).toList();
    final playerTeamMap = {for (final p in players) if (p.id != null) p.id!: p.teamId};
    final playerNames = {for (final p in players) if (p.id != null) p.id!: p.name};
    final teamNames = {for (final entry in teamsById.entries) entry.key: entry.value.name};

    final playersPerSide = match['players_per_side'] as int? ?? 11;
    final lastManStands = (match['last_man_stands'] as int? ?? 0) == 1;

    final breakdown = MatchStatsExtractor.extract(
      balls: balls,
      playerTeamMap: playerTeamMap,
      teams: teamsById.values.toList(),
      players: players,
      oversLimit: match['overs'] as int? ?? 20,
      wicketLimit: lastManStands ? playersPerSide : playersPerSide - 1,
      wideRun: match['wide_run'] as int? ?? 1,
      noBallRun: match['no_ball_run'] as int? ?? 1,
    );
    if (breakdown == null) return null;

    return ReportBuilder.matchReport(
      fixture: fixture,
      breakdown: breakdown,
      teamNames: teamNames,
      playerNames: playerNames,
      playerTeamMap: playerTeamMap,
    );
  }
}
