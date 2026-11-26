import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/models/player_model.dart';
import '../providers/player_list_provider.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';

class PlayerListPage extends ConsumerWidget {
  final int teamId;
  const PlayerListPage({required this.teamId, super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final players = ref.watch(playerListProvider(teamId));
    return Scaffold(
      appBar: AppBar(
        title: Text('Players (Team $teamId)'),
        backgroundColor: const Color(0xFF2E4172),
      ),
      body: ListView.builder(
        itemCount: players.length,
        itemBuilder: (context, index) {
          final player = players[index];
          return ListTile(
            leading: player.photoPath != null && player.photoPath!.isNotEmpty
                ? CircleAvatar(backgroundImage: FileImage(File(player.photoPath!)))
                : const CircleAvatar(child: Icon(Icons.person)),
            title: Text(player.name),
            subtitle: Row(
              children: [
                if (player.jerseyNumber != null)
                  Text('#${player.jerseyNumber}'),
                if (player.role != null) ...[
                  const SizedBox(width: 8),
                  Text(player.role!),
                ],
              ],
            ),
            trailing: IconButton(
              icon: const Icon(Icons.delete, color: Colors.redAccent),
              onPressed: () async {
                await ref.read(playerListProvider(teamId).notifier).deletePlayer(player.id!);
              },
            ),
            onTap: () async {
              await _showPlayerDialog(context, ref, existingPlayer: player);
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          await _showPlayerDialog(context, ref);
        },
        label: const Text('Add Player'),
        icon: const Icon(Icons.add),
        backgroundColor: const Color(0xFFFBC02D),
      ),
    );
  }

  Future<void> _showPlayerDialog(BuildContext context, WidgetRef ref, {Player? existingPlayer}) async {
    final _formKey = GlobalKey<FormState>();
    final nameController = TextEditingController(text: existingPlayer?.name ?? '');
    final jerseyController = TextEditingController(text: existingPlayer?.jerseyNumber?.toString() ?? '');
    final roleController = TextEditingController(text: existingPlayer?.role ?? '');
    String? photoPath = existingPlayer?.photoPath;

    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(existingPlayer == null ? 'Create Player' : 'Edit Player'),
        content: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: nameController,
                  decoration: const InputDecoration(labelText: 'Player Name'),
                  validator: (v) => v == null || v.isEmpty ? 'Enter name' : null,
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: jerseyController,
                  decoration: const InputDecoration(labelText: 'Jersey Number'),
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: roleController,
                  decoration: const InputDecoration(labelText: 'Role'),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    ElevatedButton.icon(
                      onPressed: () async {
                        final picker = ImagePicker();
                        final XFile? image = await picker.pickImage(source: ImageSource.gallery);
                        if (image != null) {
                          photoPath = image.path;
                        }
                      },
                      icon: const Icon(Icons.image),
                      label: const Text('Photo'),
                    ),
                    const SizedBox(width: 8),
                    if (photoPath != null && photoPath!.isNotEmpty)
                      CircleAvatar(backgroundImage: FileImage(File(photoPath!)), radius: 16),
                  ],
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              if (_formKey.currentState!.validate()) {
                final player = Player(
                  id: existingPlayer?.id,
                  teamId: teamId,
                  name: nameController.text.trim(),
                  jerseyNumber: jerseyController.text.trim().isEmpty ? null : int.parse(jerseyController.text.trim()),
                  role: roleController.text.trim().isEmpty ? null : roleController.text.trim(),
                  photoPath: photoPath,
                );
                if (existingPlayer == null) {
                  await ref.read(playerListProvider(teamId).notifier).addPlayer(player);
                } else {
                  await ref.read(playerListProvider(teamId).notifier).updatePlayer(player);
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
}
