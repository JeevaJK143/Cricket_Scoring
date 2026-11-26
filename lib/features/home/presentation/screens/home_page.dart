import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/utils/colors.dart';
import '../provider/match_history_provider.dart';
import '../../../tournament/presentation/screens/tournament_list_page.dart';
import '../../../tournament/presentation/screens/global_search_page.dart';
import '../../../tournament/presentation/screens/settings_page.dart';

class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage> {
  int _selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    final matchesAsync = ref.watch(matchHistoryProvider);

    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      bottomNavigationBar: _buildBottomNav(),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 20),
              _buildHeader(),
              const SizedBox(height: 32),
              _buildActionCard(
                title: "Start Match",
                subtitle: "Create a new casual match and profile match.",
                icon: Icons.play_circle_fill,
                image: "assets/images/cricket_palyer.png",
                onTap: () => context.push('/setup'),
              ),
              const SizedBox(height: 16),
              _buildActionCard(
                title: "Start Tournament",
                subtitle: "Organize multiple teams, groups, and championship finals.",
                icon: Icons.emoji_events,
                image: "assets/images/tournament.png",
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const TournamentListPage()),
                  );
                },
              ),
              const SizedBox(height: 32),
              const Text(
                "Recent Matches",
                style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              matchesAsync.when(
                data: (matches) => matches.isEmpty 
                  ? _buildEmptyState()
                  : ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: matches.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 12),
                      itemBuilder: (context, index) => _buildRecentMatchCard(matches[index]),
                    ),
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (err, _) => Center(child: Text("Error: $err", style: const TextStyle(color: Colors.red))),
              ),
              const SizedBox(height: 30),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: const Color(0xFFFBC02D),
            boxShadow: [BoxShadow(color: const Color(0xFFFBC02D).withValues(alpha: 0.3), blurRadius: 10)],
          ),
          child: const Icon(Icons.sports_cricket, color: Colors.black, size: 24),
        ),
        const SizedBox(width: 12),
        const Text(
          "Cric11",
          style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold),
        ),
        const Spacer(),
        IconButton(
          icon: const Icon(Icons.search, color: Colors.white70),
          tooltip: 'Search',
          onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const GlobalSearchPage())),
        ),
        IconButton(
          icon: const Icon(Icons.settings_outlined, color: Colors.white70),
          tooltip: 'Settings',
          onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsPage())),
        ),
        const SizedBox(width: 4),
        const CircleAvatar(
          radius: 20,
          backgroundColor: Color(0xFF2E4172),
          child: Icon(Icons.person, color: Colors.white70),
        ),
      ],
    );
  }

  Widget _buildActionCard({required String title, required String subtitle, required IconData icon, required String image, required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 160,
        width: double.infinity,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: const LinearGradient(
            colors: [Color(0xFF1B222E), Color(0xFF262E3B)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          border: Border.all(color: Colors.white10),
          boxShadow: [BoxShadow(color: Colors.black26, blurRadius: 10, offset: const Offset(0, 5))],
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          children: [
            Positioned(
              right: -20,
              bottom: -20,
              child: Icon(icon, size: 100, color: Colors.white.withValues(alpha: 0.05)),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, color: const Color(0xFFFBC02D), size: 32),
                  const SizedBox(height: 12),
                  Text(title, style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Text(subtitle, style: const TextStyle(color: Colors.white54, fontSize: 12)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String? _computeResult(Map<String, dynamic> match) {
    final oversLimit = match['overs'] as int? ?? 20;
    final playersLimit = match['players_per_side'] as int? ?? 11;
    final lastManStands = (match['last_man_stands'] as int? ?? 0) == 1;
    final wicketLimit = lastManStands ? playersLimit : playersLimit - 1;

    final t1Runs = match['t1_runs'] as int? ?? 0;
    final t1Wickets = match['t1_wickets'] as int? ?? 0;
    final t1Balls = match['t1_balls'] as int? ?? 0;
    final t2Runs = match['t2_runs'] as int? ?? 0;
    final t2Wickets = match['t2_wickets'] as int? ?? 0;
    final t2Balls = match['t2_balls'] as int? ?? 0;

    final bool hostBatFirst =
        (match['toss_winner'] == 'Host' && match['elected_to'] == 'Bat') ||
        (match['toss_winner'] == 'Visitor' && match['elected_to'] == 'Bowl');
    final t1Name = hostBatFirst ? (match['host_team'] as String) : (match['visitor_team'] as String);
    final t2Name = hostBatFirst ? (match['visitor_team'] as String) : (match['host_team'] as String);

    final inn1Done = t1Balls >= oversLimit * 6 || t1Wickets >= wicketLimit;
    final inn2Started = t2Balls > 0 || t2Wickets > 0;
    final inn2Done = t2Balls >= oversLimit * 6 || t2Wickets >= wicketLimit;
    final chased = t2Runs >= t1Runs + 1;

    if (!inn2Started) return inn1Done ? 'Inn 2 pending' : null;
    if (!inn2Done && !chased) return null; // in progress

    if (chased) {
      final wkts = wicketLimit - t2Wickets;
      return '$t2Name won by $wkts wkt${wkts != 1 ? "s" : ""}';
    }
    final diff = t1Runs - t2Runs;
    if (diff == 0) return 'Match Tied';
    return '$t1Name won by $diff run${diff != 1 ? "s" : ""}';
  }

  Widget _buildRecentMatchCard(Map<String, dynamic> match) {
    final int matchId = match['id'];
    final bool hostBatFirst =
        (match['toss_winner'] == 'Host' && match['elected_to'] == 'Bat') ||
        (match['toss_winner'] == 'Visitor' && match['elected_to'] == 'Bowl');
    final t1Name = hostBatFirst ? match['host_team'] as String : match['visitor_team'] as String;
    final t2Name = hostBatFirst ? match['visitor_team'] as String : match['host_team'] as String;
    final t1Runs = match['t1_runs'] as int? ?? 0;
    final t1Wkts = match['t1_wickets'] as int? ?? 0;
    final t1Ov = match['t1_overs'] as String? ?? '0.0';
    final t2Runs = match['t2_runs'] as int? ?? 0;
    final t2Wkts = match['t2_wickets'] as int? ?? 0;
    final t2Ov = match['t2_overs'] as String? ?? '0.0';
    final result = _computeResult(match);
    final bool matchDone = result != null && !result.contains('pending');
    final bool inProgress = result == null;

    return GestureDetector(
      onTap: () => context.push('/match', extra: matchId),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFF1B222E),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: matchDone ? Colors.white12 : Colors.blueAccent.withValues(alpha: 0.3)),
        ),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(child: _buildMatchTeamInfo(t1Name, '$t1Runs/$t1Wkts', '$t1Ov ov', const Color(0xFFFF5722))),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: Column(children: [
                    const Text('VS', style: TextStyle(color: Colors.white38, fontWeight: FontWeight.bold, fontSize: 12)),
                    const SizedBox(height: 4),
                    if (inProgress)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(color: Colors.blueAccent.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(4)),
                        child: const Text('LIVE', style: TextStyle(color: Colors.blueAccent, fontSize: 9, fontWeight: FontWeight.bold)),
                      ),
                  ]),
                ),
                Expanded(child: _buildMatchTeamInfo(t2Name, '$t2Runs/$t2Wkts', '$t2Ov ov', const Color(0xFFCE93D8))),
              ],
            ),
            const Divider(color: Colors.white10, height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // Date
                Row(children: [
                  const Icon(Icons.calendar_today, size: 11, color: Colors.white24),
                  const SizedBox(width: 5),
                  Text(match['created_at'].toString().split(' ')[0], style: const TextStyle(color: Colors.white38, fontSize: 11)),
                ]),
                // Result
                if (result != null)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: matchDone
                          ? (result.contains('Tied') ? Colors.orangeAccent.withValues(alpha: 0.15) : Colors.greenAccent.withValues(alpha: 0.12))
                          : Colors.white.withValues(alpha: 0.05),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      result,
                      style: TextStyle(
                        color: matchDone
                            ? (result.contains('Tied') ? Colors.orangeAccent : Colors.greenAccent)
                            : Colors.white38,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMatchTeamInfo(String name, String score, String overs, Color avatarColor) {
    return Column(
      children: [
        CircleAvatar(
          radius: 20,
          backgroundColor: avatarColor.withValues(alpha: 0.2),
          child: Text(name[0], style: TextStyle(color: avatarColor, fontWeight: FontWeight.bold)),
        ),
        const SizedBox(height: 8),
        Text(name, style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold)),
        const SizedBox(height: 4),
        Text(score, style: const TextStyle(color: Colors.white70, fontSize: 12)),
        Text(overs, style: const TextStyle(color: Colors.white38, fontSize: 10)),
      ],
    );
  }

  Widget _buildEmptyState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: const Color(0xFF1B222E),
        borderRadius: BorderRadius.circular(16),
      ),
      child: const Column(
        children: [
          Icon(Icons.history, color: Colors.white10, size: 48),
          SizedBox(height: 12),
          Text("No recent matches yet", style: TextStyle(color: Colors.white38)),
        ],
      ),
    );
  }

  Widget _buildBottomNav() {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF0F141C),
        border: Border(top: BorderSide(color: Colors.white10)),
      ),
      child: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: (index) => setState(() => _selectedIndex = index),
        backgroundColor: Colors.transparent,
        elevation: 0,
        type: BottomNavigationBarType.fixed,
        selectedItemColor: const Color(0xFFFBC02D),
        unselectedItemColor: Colors.white38,
        selectedFontSize: 10,
        unselectedFontSize: 10,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: "Home"),
          BottomNavigationBarItem(icon: Icon(Icons.people), label: "My Team"),
          BottomNavigationBarItem(icon: Icon(Icons.emoji_events), label: "Tournament"),
          BottomNavigationBarItem(icon: Icon(Icons.person), label: "Profile"),
        ],
      ),
    );
  }
}