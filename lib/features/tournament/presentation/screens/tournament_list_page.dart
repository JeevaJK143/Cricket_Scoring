import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/utils/colors.dart';
import '../providers/tournament_provider.dart';
import '../widgets/tournament_card.dart';
import 'create_tournament_page.dart';
import 'tournament_dashboard_page.dart';

class TournamentListPage extends ConsumerStatefulWidget {
  const TournamentListPage({super.key});

  @override
  ConsumerState<TournamentListPage> createState() => _TournamentListPageState();
}

class _TournamentListPageState extends ConsumerState<TournamentListPage> {
  final TextEditingController _searchController = TextEditingController();
  bool _isSearching = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(tournamentListProvider);
    final notifier = ref.read(tournamentListProvider.notifier);

    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      appBar: AppBar(
        backgroundColor: const Color(0xFF2E4172),
        elevation: 0,
        title: _isSearching
            ? TextField(
                controller: _searchController,
                autofocus: true,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(
                  hintText: 'Search tournaments...',
                  hintStyle: TextStyle(color: Colors.white54),
                  border: InputBorder.none,
                ),
                onChanged: (val) => notifier.setSearchQuery(val),
              )
            : const Text(
                'Tournaments',
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
              ),
        actions: [
          IconButton(
            icon: Icon(_isSearching ? Icons.close : Icons.search, color: Colors.white),
            onPressed: () {
              setState(() {
                if (_isSearching) {
                  _isSearching = false;
                  _searchController.clear();
                  notifier.setSearchQuery('');
                } else {
                  _isSearching = true;
                }
              });
            },
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.sort, color: Colors.white),
            color: AppColors.cardBackground,
            onSelected: (val) => notifier.setSortBy(val),
            itemBuilder: (context) => [
              PopupMenuItem(value: 'Newest', child: Text('Sort by Newest', style: TextStyle(color: AppColors.textPrimary))),
              PopupMenuItem(value: 'Name', child: Text('Sort by Name', style: TextStyle(color: AppColors.textPrimary))),
              PopupMenuItem(value: 'Matches', child: Text('Sort by Matches Count', style: TextStyle(color: AppColors.textPrimary))),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          // Filter Chips Row
          Container(
            color: const Color(0xFF2E4172),
            padding: const EdgeInsets.only(left: 16, right: 16, bottom: 12),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: ['All', 'Active', 'Upcoming', 'Completed', 'Archived'].map((status) {
                  final isSelected = state.statusFilter == status;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(status),
                      selected: isSelected,
                      selectedColor: const Color(0xFFFBC02D),
                      backgroundColor: const Color(0xFF1B222E),
                      labelStyle: TextStyle(
                        color: isSelected ? Colors.black : Colors.white70,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                      onSelected: (sel) {
                        if (sel) notifier.setStatusFilter(status);
                      },
                    ),
                  );
                }).toList(),
              ),
            ),
          ),

          // Main List View
          Expanded(
            child: state.isLoading
                ? const Center(child: CircularProgressIndicator())
                : state.tournaments.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.emoji_events_outlined, size: 64, color: AppColors.textTertiary),
                            const SizedBox(height: 12),
                            Text(
                              'No Tournaments Found',
                              style: TextStyle(color: AppColors.textSecondary, fontSize: 16, fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Create your first tournament to manage teams, fixtures & scores!',
                              style: TextStyle(color: AppColors.textTertiary, fontSize: 12),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 20),
                            ElevatedButton.icon(
                              onPressed: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(builder: (_) => const CreateTournamentPage()),
                                );
                              },
                              icon: const Icon(Icons.add, color: Colors.black),
                              label: const Text('Create Tournament', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFFFBC02D),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              ),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: state.tournaments.length,
                        itemBuilder: (context, index) {
                          final t = state.tournaments[index];
                          return TournamentCard(
                            tournament: t,
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => TournamentDashboardPage(tournamentId: t.id!),
                                ),
                              );
                            },
                            onEdit: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => CreateTournamentPage(initialTournament: t),
                                ),
                              );
                            },
                            onDuplicate: () async {
                              final ok = await notifier.duplicateTournament(t.id!);
                              if (context.mounted && ok) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('Tournament duplicated!')),
                                );
                              }
                            },
                            onArchive: () async {
                              final ok = await notifier.archiveTournament(t.id!);
                              if (context.mounted && ok) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      t.status == 'Archived' ? 'Tournament unarchived!' : 'Tournament archived!',
                                    ),
                                  ),
                                );
                              }
                            },
                            onDelete: () {
                              showDialog(
                                context: context,
                                builder: (ctx) => AlertDialog(
                                  backgroundColor: AppColors.cardBackground,
                                  title: Text('Delete Tournament', style: TextStyle(color: AppColors.textPrimary)),
                                  content: Text(
                                    'Are you sure you want to delete "${t.name}"?',
                                    style: TextStyle(color: AppColors.textSecondary),
                                  ),
                                  actions: [
                                    TextButton(
                                      onPressed: () => Navigator.pop(ctx),
                                      child: const Text('Cancel'),
                                    ),
                                    ElevatedButton(
                                      style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
                                      onPressed: () async {
                                        Navigator.pop(ctx);
                                        await notifier.deleteTournament(t.id!);
                                      },
                                      child: const Text('Delete', style: TextStyle(color: Colors.white)),
                                    ),
                                  ],
                                ),
                              );
                            },
                          );
                        },
                      ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const CreateTournamentPage()),
          );
        },
        backgroundColor: const Color(0xFFFBC02D),
        icon: const Icon(Icons.add, color: Colors.black),
        label: const Text(
          'New Tournament',
          style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
        ),
      ),
    );
  }
}
