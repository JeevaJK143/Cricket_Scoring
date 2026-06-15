import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/utils/colors.dart';
import '../provider/match_history_provider.dart';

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
                onTap: () {}, // Planned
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
        const Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text("Jeeva", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            Text("Member", style: TextStyle(color: Colors.white54, fontSize: 10)),
          ],
        ),
        const SizedBox(width: 12),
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

  Widget _buildRecentMatchCard(Map<String, dynamic> match) {
    final int matchId = match['id'];
    // For simplicity, we fetch the match state from provider indirectly or just show basic info
    // A better way would be a specialized provider that fetches summary for each match
    // For now, I'll just show team names and date as per the image
    
    return GestureDetector(
      onTap: () => context.push('/match', extra: matchId),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFF1B222E),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white10),
        ),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _buildMatchTeamInfo(
                  match['host_team'], 
                  "${match['t1_runs'] ?? 0}/${match['t1_wickets'] ?? 0}", 
                  "${match['t1_overs'] ?? '0.0'} ov", 
                  const Color(0xFFFF5722)
                ),
                const Text("VS", style: TextStyle(color: Colors.white38, fontWeight: FontWeight.bold)),
                _buildMatchTeamInfo(
                  match['visitor_team'], 
                  "${match['t2_runs'] ?? 0}/${match['t2_wickets'] ?? 0}", 
                  "${match['t2_overs'] ?? '0.0'} ov", 
                  const Color(0xFFCE93D8)
                ),
              ],
            ),
            const Divider(color: Colors.white10, height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.calendar_today, size: 12, color: Colors.white38),
                const SizedBox(width: 6),
                Text(
                  match['created_at'].toString().split(' ')[0],
                  style: const TextStyle(color: Colors.white38, fontSize: 12),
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