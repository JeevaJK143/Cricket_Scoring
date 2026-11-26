import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/utils/colors.dart';
import '../../data/models/fixture_model.dart';
import '../../data/models/team_model.dart';
import '../providers/fixture_list_provider.dart';
import '../providers/team_list_provider.dart';
import '../widgets/fixture_card.dart';

class FixtureListPage extends ConsumerWidget {
  final int tournamentId;
  const FixtureListPage({required this.tournamentId, super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final fixtures = ref.watch(fixtureListProvider(tournamentId));
    final teams = ref.watch(teamListProvider(tournamentId));
    final teamsById = {for (final t in teams) if (t.id != null) t.id!: t};

    // Group fixtures by round, preserving first-seen order.
    final rounds = <String>[];
    final byRound = <String, List<Fixture>>{};
    for (final f in fixtures) {
      final key = f.round ?? 'Fixtures';
      if (!byRound.containsKey(key)) {
        rounds.add(key);
        byRound[key] = [];
      }
      byRound[key]!.add(f);
    }

    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      appBar: AppBar(
        title: const Text('Fixtures'),
        backgroundColor: const Color(0xFF2E4172),
        foregroundColor: Colors.white,
        actions: [
          if (fixtures.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.delete_sweep),
              tooltip: 'Clear all fixtures',
              onPressed: () => _confirmClearAll(context, ref),
            ),
        ],
      ),
      body: fixtures.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.event_note, size: 64, color: AppColors.textTertiary),
                  const SizedBox(height: 12),
                  Text('No Fixtures Yet', style: TextStyle(color: AppColors.textSecondary, fontSize: 16, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 6),
                  Text(
                    'Generate fixtures automatically or add them manually.',
                    style: TextStyle(color: AppColors.textTertiary, fontSize: 12),
                  ),
                ],
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: rounds.length,
              itemBuilder: (context, i) {
                final round = rounds[i];
                final roundFixtures = byRound[round]!;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8, top: 4),
                      child: Text(
                        round,
                        style: const TextStyle(color: Color(0xFFFBC02D), fontSize: 13, fontWeight: FontWeight.bold, letterSpacing: 0.5),
                      ),
                    ),
                    ...roundFixtures.map((f) => FixtureCard(
                          fixture: f,
                          teamsById: teamsById,
                          onTap: () => _showFixtureDialog(context, ref, teams: teams, existingFixture: f),
                          onEdit: () => _showFixtureDialog(context, ref, teams: teams, existingFixture: f),
                          onDelete: () => ref.read(fixtureListProvider(tournamentId).notifier).deleteFixture(f.id!),
                          onStartMatch: f.teamsResolved ? () => _startMatch(context, ref, f, teamsById) : null,
                          onContinueMatch: f.matchId != null ? () => context.push('/match', extra: f.matchId) : null,
                        )),
                    const SizedBox(height: 8),
                  ],
                );
              },
            ),
      floatingActionButton: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          FloatingActionButton.extended(
            heroTag: 'generate-fixtures',
            onPressed: () => _showGenerateDialog(context, ref, teams),
            backgroundColor: const Color(0xFF2E4172),
            icon: const Icon(Icons.auto_awesome, color: Colors.white),
            label: const Text('Generate', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
          const SizedBox(height: 10),
          FloatingActionButton.extended(
            heroTag: 'add-fixture',
            onPressed: () => _showFixtureDialog(context, ref, teams: teams),
            backgroundColor: const Color(0xFFFBC02D),
            icon: const Icon(Icons.add, color: Colors.black),
            label: const Text('Add Fixture', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  void _startMatch(BuildContext context, WidgetRef ref, Fixture fixture, Map<int, Team> teamsById) {
    context.push('/setup', extra: {
      'tournamentId': tournamentId,
      'fixture': fixture,
      'teamAName': teamsById[fixture.teamAId]?.name ?? 'Team A',
      'teamBName': teamsById[fixture.teamBId]?.name ?? 'Team B',
    });
  }

  Future<void> _confirmClearAll(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.cardBackground,
        title: Text('Clear All Fixtures', style: TextStyle(color: AppColors.textPrimary)),
        content: Text('This will delete every fixture in this tournament. This cannot be undone.', style: TextStyle(color: AppColors.textSecondary)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Clear All', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await ref.read(fixtureListProvider(tournamentId).notifier).clearAllFixtures();
    }
  }

  Future<void> _showGenerateDialog(BuildContext context, WidgetRef ref, List<Team> teams) async {
    if (teams.length < 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Add at least 2 teams to this tournament before generating fixtures.')),
      );
      return;
    }

    final existingCount = ref.read(fixtureListProvider(tournamentId)).length;
    String stage = 'RoundRobin';
    bool homeAndAway = false;
    bool shuffle = false;
    int qualifiers = 4;
    final venueController = TextEditingController();
    final selected = {for (final t in teams) t.id!: true};

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) {
          final selectedTeams = teams.where((t) => selected[t.id] == true).toList();
          return AlertDialog(
            backgroundColor: AppColors.cardBackground,
            title: Text('Generate Fixtures', style: TextStyle(color: AppColors.textPrimary)),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Format', style: TextStyle(color: AppColors.textSecondary, fontSize: 12, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    children: [
                      _formatChip('Round Robin', 'RoundRobin', stage, (v) => setState(() => stage = v)),
                      _formatChip('Knockout', 'Knockout', stage, (v) => setState(() => stage = v)),
                      _formatChip('League + Knockout', 'LeagueKnockout', stage, (v) => setState(() => stage = v)),
                      _formatChip('Custom', 'Custom', stage, (v) => setState(() => stage = v)),
                    ],
                  ),
                  const SizedBox(height: 14),
                  if (stage == 'Custom')
                    Text(
                      'Custom fixtures aren\'t auto-generated — close this and use "Add Fixture" to create them one by one.',
                      style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
                    )
                  else ...[
                    if (stage == 'RoundRobin' || stage == 'LeagueKnockout')
                      CheckboxListTile(
                        value: homeAndAway,
                        onChanged: (v) => setState(() => homeAndAway = v ?? false),
                        title: Text('Home & Away (double round robin)', style: TextStyle(color: AppColors.textPrimary, fontSize: 13)),
                        controlAffinity: ListTileControlAffinity.leading,
                        contentPadding: EdgeInsets.zero,
                        dense: true,
                      ),
                    CheckboxListTile(
                      value: shuffle,
                      onChanged: (v) => setState(() => shuffle = v ?? false),
                      title: Text('Randomize team order / seeding', style: TextStyle(color: AppColors.textPrimary, fontSize: 13)),
                      controlAffinity: ListTileControlAffinity.leading,
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                    ),
                    if (stage == 'LeagueKnockout') ...[
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Text('Qualifiers to knockout: ', style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
                          DropdownButton<int>(
                            value: qualifiers,
                            dropdownColor: AppColors.cardBackground,
                            style: TextStyle(color: AppColors.textPrimary),
                            items: const [2, 4, 8]
                                .map((n) => DropdownMenuItem(value: n, child: Text('$n')))
                                .toList(),
                            onChanged: (v) => setState(() => qualifiers = v ?? 4),
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 8),
                    TextField(
                      controller: venueController,
                      style: TextStyle(color: AppColors.textPrimary),
                      decoration: InputDecoration(labelText: 'Default Venue (optional)', labelStyle: TextStyle(color: AppColors.textSecondary)),
                    ),
                    const SizedBox(height: 10),
                    Text('Teams (${selectedTeams.length} selected)', style: TextStyle(color: AppColors.textSecondary, fontSize: 12, fontWeight: FontWeight.bold)),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 160),
                      child: SingleChildScrollView(
                        child: Column(
                          children: teams
                              .map((t) => CheckboxListTile(
                                    value: selected[t.id] ?? false,
                                    onChanged: (v) => setState(() => selected[t.id!] = v ?? false),
                                    title: Text(t.name, style: TextStyle(color: AppColors.textPrimary, fontSize: 13)),
                                    controlAffinity: ListTileControlAffinity.leading,
                                    contentPadding: EdgeInsets.zero,
                                    dense: true,
                                  ))
                              .toList(),
                        ),
                      ),
                    ),
                    if (existingCount > 0) ...[
                      const SizedBox(height: 10),
                      Text(
                        'This tournament already has $existingCount fixture(s). Generating will REPLACE them all.',
                        style: const TextStyle(color: Colors.orangeAccent, fontSize: 12),
                      ),
                    ],
                  ],
                ],
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
              if (stage != 'Custom')
                ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFFBC02D)),
                  onPressed: selectedTeams.length < 2
                      ? null
                      : () async {
                          Navigator.pop(ctx);
                          await ref.read(fixtureListProvider(tournamentId).notifier).generateFixtures(
                                stage: stage,
                                teams: selectedTeams,
                                homeAndAway: homeAndAway,
                                shuffle: shuffle,
                                qualifiers: qualifiers,
                                venue: venueController.text.trim().isEmpty ? null : venueController.text.trim(),
                                regenerate: existingCount > 0,
                              );
                        },
                  child: const Text('Generate', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _formatChip(String label, String value, String selected, void Function(String) onSelect) {
    final isSelected = selected == value;
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      selectedColor: const Color(0xFFFBC02D),
      backgroundColor: const Color(0xFF0B1019),
      labelStyle: TextStyle(color: isSelected ? Colors.black : Colors.white70, fontSize: 12, fontWeight: FontWeight.bold),
      onSelected: (_) => onSelect(value),
    );
  }

  Future<void> _showFixtureDialog(BuildContext context, WidgetRef ref, {required List<Team> teams, Fixture? existingFixture}) async {
    final formKey = GlobalKey<FormState>();
    int? teamAId = existingFixture?.teamAId;
    int? teamBId = existingFixture?.teamBId;
    bool teamAIsPlaceholder = existingFixture != null && existingFixture.teamAId == null;
    bool teamBIsPlaceholder = existingFixture != null && existingFixture.teamBId == null;
    final teamAPlaceholderController = TextEditingController(text: existingFixture?.teamAPlaceholder ?? '');
    final teamBPlaceholderController = TextEditingController(text: existingFixture?.teamBPlaceholder ?? '');
    final roundController = TextEditingController(text: existingFixture?.round ?? '');
    final matchNumberController = TextEditingController(text: existingFixture?.matchNumber?.toString() ?? '');
    final venueController = TextEditingController(text: existingFixture?.venue ?? '');
    String? date = existingFixture?.fixtureDate;
    String? time = existingFixture?.fixtureTime;
    String status = existingFixture?.status ?? 'Upcoming';

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          backgroundColor: AppColors.cardBackground,
          title: Text(existingFixture == null ? 'Add Fixture' : 'Edit Fixture', style: TextStyle(color: AppColors.textPrimary)),
          content: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _teamPicker(
                    label: 'Team A',
                    teams: teams,
                    selectedId: teamAId,
                    isPlaceholder: teamAIsPlaceholder,
                    placeholderController: teamAPlaceholderController,
                    onTeamChanged: (v) => setState(() => teamAId = v),
                    onPlaceholderToggle: (v) => setState(() => teamAIsPlaceholder = v),
                  ),
                  const SizedBox(height: 10),
                  _teamPicker(
                    label: 'Team B',
                    teams: teams,
                    selectedId: teamBId,
                    isPlaceholder: teamBIsPlaceholder,
                    placeholderController: teamBPlaceholderController,
                    onTeamChanged: (v) => setState(() => teamBId = v),
                    onPlaceholderToggle: (v) => setState(() => teamBIsPlaceholder = v),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: roundController,
                    style: TextStyle(color: AppColors.textPrimary),
                    decoration: InputDecoration(labelText: 'Round (e.g. Quarter Final)', labelStyle: TextStyle(color: AppColors.textSecondary)),
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: matchNumberController,
                    keyboardType: TextInputType.number,
                    style: TextStyle(color: AppColors.textPrimary),
                    decoration: InputDecoration(labelText: 'Match Number (optional)', labelStyle: TextStyle(color: AppColors.textSecondary)),
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: venueController,
                    style: TextStyle(color: AppColors.textPrimary),
                    decoration: InputDecoration(labelText: 'Venue', labelStyle: TextStyle(color: AppColors.textSecondary)),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () async {
                            final picked = await showDatePicker(
                              context: ctx,
                              initialDate: DateTime.now(),
                              firstDate: DateTime(2020),
                              lastDate: DateTime(2100),
                            );
                            if (picked != null) {
                              setState(() => date = '${picked.year.toString().padLeft(4, '0')}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}');
                            }
                          },
                          child: Text(date ?? 'Pick Date', style: TextStyle(color: AppColors.textSecondary)),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () async {
                            final picked = await showTimePicker(context: ctx, initialTime: TimeOfDay.now());
                            if (picked != null) {
                              setState(() => time = picked.format(ctx));
                            }
                          },
                          child: Text(time ?? 'Pick Time', style: TextStyle(color: AppColors.textSecondary)),
                        ),
                      ),
                    ],
                  ),
                  if (existingFixture != null) ...[
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      initialValue: status,
                      dropdownColor: AppColors.cardBackground,
                      style: TextStyle(color: AppColors.textPrimary),
                      decoration: InputDecoration(labelText: 'Status', labelStyle: TextStyle(color: AppColors.textSecondary)),
                      items: const ['Upcoming', 'Live', 'Completed', 'Cancelled']
                          .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                          .toList(),
                      onChanged: (v) => setState(() => status = v ?? status),
                    ),
                  ],
                ],
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFFBC02D)),
              onPressed: () async {
                final fixture = Fixture(
                  id: existingFixture?.id,
                  tournamentId: tournamentId,
                  matchNumber: matchNumberController.text.trim().isEmpty ? existingFixture?.matchNumber : int.tryParse(matchNumberController.text.trim()),
                  round: roundController.text.trim().isEmpty ? null : roundController.text.trim(),
                  stage: existingFixture?.stage ?? 'Custom',
                  venue: venueController.text.trim().isEmpty ? null : venueController.text.trim(),
                  fixtureDate: date,
                  fixtureTime: time,
                  teamAId: teamAIsPlaceholder ? null : teamAId,
                  teamBId: teamBIsPlaceholder ? null : teamBId,
                  teamAPlaceholder: teamAIsPlaceholder && teamAPlaceholderController.text.trim().isNotEmpty ? teamAPlaceholderController.text.trim() : null,
                  teamBPlaceholder: teamBIsPlaceholder && teamBPlaceholderController.text.trim().isNotEmpty ? teamBPlaceholderController.text.trim() : null,
                  status: status,
                  matchId: existingFixture?.matchId,
                );
                if (existingFixture == null) {
                  await ref.read(fixtureListProvider(tournamentId).notifier).addFixture(fixture);
                } else {
                  await ref.read(fixtureListProvider(tournamentId).notifier).updateFixture(fixture);
                }
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('Save', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _teamPicker({
    required String label,
    required List<Team> teams,
    required int? selectedId,
    required bool isPlaceholder,
    required TextEditingController placeholderController,
    required void Function(int?) onTeamChanged,
    required void Function(bool) onPlaceholderToggle,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: isPlaceholder
              ? TextField(
                  controller: placeholderController,
                  style: TextStyle(color: AppColors.textPrimary),
                  decoration: InputDecoration(labelText: '$label (TBD text)', labelStyle: TextStyle(color: AppColors.textSecondary)),
                )
              : DropdownButtonFormField<int>(
                  initialValue: selectedId,
                  dropdownColor: AppColors.cardBackground,
                  style: TextStyle(color: AppColors.textPrimary),
                  decoration: InputDecoration(labelText: label, labelStyle: TextStyle(color: AppColors.textSecondary)),
                  items: teams.map((t) => DropdownMenuItem(value: t.id, child: Text(t.name))).toList(),
                  onChanged: onTeamChanged,
                ),
        ),
        TextButton(
          onPressed: () => onPlaceholderToggle(!isPlaceholder),
          child: Text(isPlaceholder ? 'Use Team' : 'TBD', style: TextStyle(color: AppColors.textSecondary, fontSize: 11)),
        ),
      ],
    );
  }
}
