import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../data/models/team_model.dart';
import '../providers/team_list_provider.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';

class TeamListPage extends ConsumerWidget {
  final int? tournamentId;
  const TeamListPage({this.tournamentId, super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final teams = ref.watch(teamListProvider(tournamentId));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Teams'),
        backgroundColor: const Color(0xFF2E4172),
      ),
      body: ListView.builder(
        itemCount: teams.length,
        itemBuilder: (context, index) {
          final team = teams[index];
          return ListTile(
            leading: team.logoPath != null && team.logoPath!.isNotEmpty
                ? CircleAvatar(backgroundImage: FileImage(File(team.logoPath!)))
                : const CircleAvatar(child: Icon(Icons.group)),
            title: Text(team.name),
            subtitle: Row(
              children: [
                if (team.primaryColor != null)
                  Container(width: 16, height: 16, margin: const EdgeInsets.only(right: 4), decoration: BoxDecoration(color: _hexToColor(team.primaryColor!), shape: BoxShape.circle)),
                if (team.secondaryColor != null)
                  Container(width: 16, height: 16, decoration: BoxDecoration(color: _hexToColor(team.secondaryColor!), shape: BoxShape.circle)),
              ],
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: const Icon(Icons.people),
                  onPressed: () {
                    context.push('/players', extra: team.id);
                  },
                ),
                IconButton(
                  icon: const Icon(Icons.delete, color: Colors.redAccent),
                  onPressed: () async {
                    await ref.read(teamListProvider(tournamentId).notifier).deleteTeam(team.id!);
                  },
                ),
              ],
            ),
            onTap: () async {
              await _showTeamDialog(context, ref, existingTeam: team, tournamentId: tournamentId);
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          await _showTeamDialog(context, ref, tournamentId: tournamentId);
        },
        label: const Text('Add Team'),
        icon: const Icon(Icons.add),
        backgroundColor: const Color(0xFFFBC02D),
      ),
    );
  }

  Future<void> _showTeamDialog(BuildContext context, WidgetRef ref, {Team? existingTeam, int? tournamentId}) async {
    final formKey = GlobalKey<FormState>();
    final nameController = TextEditingController(text: existingTeam?.name ?? '');
    final primaryColorController = TextEditingController(text: existingTeam?.primaryColor ?? '');
    final secondaryColorController = TextEditingController(text: existingTeam?.secondaryColor ?? '');
    String? logoPath = existingTeam?.logoPath;

    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(existingTeam == null ? 'Create Team' : 'Edit Team'),
        content: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: nameController,
                  decoration: const InputDecoration(labelText: 'Team Name'),
                  validator: (v) => v == null || v.isEmpty ? 'Enter name' : null,
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    ElevatedButton.icon(
                      onPressed: () async {
                        final picker = ImagePicker();
                        final XFile? image = await picker.pickImage(source: ImageSource.gallery);
                        if (image != null) {
                          logoPath = image.path;
                        }
                      },
                      icon: const Icon(Icons.image),
                      label: const Text('Logo'),
                    ),
                    const SizedBox(width: 8),
                    if (logoPath != null && logoPath!.isNotEmpty)
                      CircleAvatar(backgroundImage: FileImage(File(logoPath!)), radius: 16),
                  ],
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: primaryColorController,
                  decoration: const InputDecoration(labelText: 'Primary Color (HEX)'),
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: secondaryColorController,
                  decoration: const InputDecoration(labelText: 'Secondary Color (HEX)'),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              if (formKey.currentState!.validate()) {
                final team = Team(
                  id: existingTeam?.id,
                  name: nameController.text.trim(),
                  tournamentId: existingTeam?.tournamentId ?? tournamentId,
                  logoPath: logoPath,
                  primaryColor: primaryColorController.text.trim().isEmpty ? null : primaryColorController.text.trim(),
                  secondaryColor: secondaryColorController.text.trim().isEmpty ? null : secondaryColorController.text.trim(),
                );
                if (existingTeam == null) {
                  await ref.read(teamListProvider(tournamentId).notifier).addTeam(team);
                } else {
                  await ref.read(teamListProvider(tournamentId).notifier).updateTeam(team);
                }
                Navigator.of(ctx).pop();
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  Color _hexToColor(String hex) {
    String cleaned = hex.replaceAll('#', '');
    if (cleaned.length == 6) cleaned = 'FF$cleaned';
    return Color(int.parse(cleaned, radix: 16));
  }
}
