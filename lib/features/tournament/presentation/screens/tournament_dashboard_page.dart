import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/utils/colors.dart';
import '../providers/tournament_provider.dart';
import '../providers/team_list_provider.dart';
import '../providers/fixture_list_provider.dart';
import 'fixture_list_page.dart';
import 'points_table_page.dart';
import 'statistics_page.dart';
import 'awards_page.dart';
import 'settings_page.dart';
import 'reports_page.dart';

class TournamentDashboardPage extends ConsumerWidget {
  final int tournamentId;

  const TournamentDashboardPage({super.key, required this.tournamentId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tournamentAsync = ref.watch(tournamentDetailProvider(tournamentId));

    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      appBar: AppBar(
        backgroundColor: const Color(0xFF2E4172),
        elevation: 0,
        title: tournamentAsync.when(
          data: (t) => Text(
            t?.name ?? 'Tournament Dashboard',
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
          ),
          loading: () => const Text('Loading...', style: TextStyle(color: Colors.white)),
          error: (_, __) => const Text('Dashboard', style: TextStyle(color: Colors.white)),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings, color: Colors.white),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => SettingsPage(tournamentId: tournamentId)),
              );
            },
          ),
        ],
      ),
      body: tournamentAsync.when(
        data: (tournament) {
          if (tournament == null) {
            return Center(
              child: Text('Tournament not found', style: TextStyle(color: AppColors.textSecondary)),
            );
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Banner Card ──────────────────────────────────────────
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF2E4172), Color(0xFF1B222E)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.3),
                        blurRadius: 10,
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              tournament.name,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.greenAccent.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: Colors.greenAccent),
                            ),
                            child: Text(
                              tournament.status,
                              style: const TextStyle(
                                color: Colors.greenAccent,
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${tournament.location ?? 'Venue TBD'}  •  ${tournament.overs} Overs (${tournament.ballType} Ball)',
                        style: const TextStyle(color: Colors.white54, fontSize: 12),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // ── Quick Stats Grid ─────────────────────────────────────
                Row(
                  children: [
                    _quickStatCard('Teams', '${ref.watch(teamListProvider(tournamentId)).length}', Icons.groups, Colors.blueAccent),
                    const SizedBox(width: 10),
                    _quickStatCard('Fixtures', '${ref.watch(fixtureListProvider(tournamentId)).length}', Icons.sports_cricket, Colors.amberAccent),
                    const SizedBox(width: 10),
                    _quickStatCard('Players', '0', Icons.person, Colors.purpleAccent),
                  ],
                ),
                const SizedBox(height: 24),

                // ── Quick Actions Section ────────────────────────────────
                Text(
                  'QUICK ACTIONS',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.1,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () {
                          context.push('/setup');
                        },
                        icon: const Icon(Icons.add, color: Colors.black),
                        label: const Text('Start Match', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFFBC02D),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                // ── Navigation Grid ─────────────────────────────────────
                Text(
                  'TOURNAMENT MODULES',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.1,
                  ),
                ),
                const SizedBox(height: 12),
                GridView.count(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisCount: 2,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 1.4,
                  children: [
                    _moduleCard(context, 'Teams', 'Manage teams & squad', Icons.shield, Colors.blue, () {
                      context.push('/teams', extra: tournamentId);
                    }),
                    _moduleCard(context, 'Fixtures', 'Schedule & Results', Icons.event_note, Colors.orange, () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => FixtureListPage(tournamentId: tournamentId)),
                      );
                    }),
                    _moduleCard(context, 'Points Table', 'Standings & NRR', Icons.leaderboard, Colors.green, () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => PointsTablePage(tournamentId: tournamentId)),
                      );
                    }),
                    _moduleCard(context, 'Statistics', 'Top Batting & Bowling', Icons.analytics, Colors.purple, () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => StatisticsPage(tournamentId: tournamentId)),
                      );
                    }),
                    _moduleCard(context, 'Awards', 'Orange Cap, MVP & more', Icons.emoji_events, Colors.pinkAccent, () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => AwardsPage(tournamentId: tournamentId)),
                      );
                    }),
                    _moduleCard(context, 'Reports', 'Generate & export', Icons.description, Colors.teal, () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => ReportsPage(tournamentId: tournamentId)),
                      );
                    }),
                  ],
                ),
              ],
            ),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(child: Text('Error: $err', style: const TextStyle(color: Colors.redAccent))),
      ),
    );
  }

  Widget _quickStatCard(String label, String value, IconData icon, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.cardBackground,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(height: 6),
            Text(
              value,
              style: TextStyle(color: AppColors.textPrimary, fontSize: 18, fontWeight: FontWeight.bold),
            ),
            Text(
              label,
              style: TextStyle(color: AppColors.textSecondary, fontSize: 11),
            ),
          ],
        ),
      ),
    );
  }

  Widget _moduleCard(BuildContext context, String title, String subtitle, IconData icon, Color color, VoidCallback onTap) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: color.withValues(alpha: 0.15),
                child: Icon(icon, color: color, size: 20),
              ),
              const SizedBox(height: 10),
              Text(
                title,
                style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.bold, fontSize: 14),
              ),
              Text(
                subtitle,
                style: TextStyle(color: AppColors.textTertiary, fontSize: 10),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
