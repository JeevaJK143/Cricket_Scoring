import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/utils/colors.dart';
import '../../domain/services/global_search_service.dart';
import '../providers/global_search_provider.dart';
import 'tournament_dashboard_page.dart';
import 'player_list_page.dart';
import 'fixture_list_page.dart';
import '../../../match/presentation/screens/match_page.dart';

class GlobalSearchPage extends ConsumerStatefulWidget {
  const GlobalSearchPage({super.key});

  @override
  ConsumerState<GlobalSearchPage> createState() => _GlobalSearchPageState();
}

class _GlobalSearchPageState extends ConsumerState<GlobalSearchPage> {
  final _controller = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  IconData _iconFor(SearchResultType type) {
    switch (type) {
      case SearchResultType.tournament:
        return Icons.emoji_events;
      case SearchResultType.team:
        return Icons.shield;
      case SearchResultType.player:
        return Icons.person;
      case SearchResultType.fixture:
        return Icons.event_note;
      case SearchResultType.match:
        return Icons.sports_cricket;
    }
  }

  String _labelFor(SearchResultType type) {
    switch (type) {
      case SearchResultType.tournament:
        return 'Tournament';
      case SearchResultType.team:
        return 'Team';
      case SearchResultType.player:
        return 'Player';
      case SearchResultType.fixture:
        return 'Fixture';
      case SearchResultType.match:
        return 'Match';
    }
  }

  void _onTapResult(SearchResult r) {
    switch (r.type) {
      case SearchResultType.tournament:
        Navigator.push(context, MaterialPageRoute(builder: (_) => TournamentDashboardPage(tournamentId: r.id)));
        break;
      case SearchResultType.team:
      case SearchResultType.player:
        Navigator.push(context, MaterialPageRoute(builder: (_) => PlayerListPage(teamId: r.id)));
        break;
      case SearchResultType.fixture:
        Navigator.push(context, MaterialPageRoute(builder: (_) => FixtureListPage(tournamentId: r.id)));
        break;
      case SearchResultType.match:
        Navigator.push(context, MaterialPageRoute(builder: (_) => MatchPage(matchId: r.id)));
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final resultsAsync = ref.watch(globalSearchProvider(_query));

    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      appBar: AppBar(
        backgroundColor: const Color(0xFF2E4172),
        foregroundColor: Colors.white,
        title: TextField(
          controller: _controller,
          autofocus: true,
          style: const TextStyle(color: Colors.white),
          decoration: const InputDecoration(
            hintText: 'Search tournaments, teams, players, fixtures, matches...',
            hintStyle: TextStyle(color: Colors.white54),
            border: InputBorder.none,
          ),
          onChanged: (v) => setState(() => _query = v),
        ),
      ),
      body: _query.trim().isEmpty
          ? Center(child: Text('Start typing to search everything', style: TextStyle(color: AppColors.textTertiary)))
          : resultsAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (err, _) => Center(child: Text('Error: $err', style: const TextStyle(color: Colors.redAccent))),
              data: (results) {
                if (results.isEmpty) {
                  return Center(child: Text('No results', style: TextStyle(color: AppColors.textTertiary)));
                }
                return ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: results.length,
                  itemBuilder: (context, i) {
                    final r = results[i];
                    return Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      color: AppColors.cardBackground,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      child: ListTile(
                        leading: Icon(_iconFor(r.type), color: const Color(0xFFFBC02D)),
                        title: Text(r.title, style: TextStyle(color: AppColors.textPrimary)),
                        subtitle: Text('${_labelFor(r.type)} • ${r.subtitle}', style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                        onTap: () => _onTapResult(r),
                      ),
                    );
                  },
                );
              },
            ),
    );
  }
}
