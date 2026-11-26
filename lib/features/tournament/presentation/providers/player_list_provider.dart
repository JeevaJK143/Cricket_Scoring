import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/repositories/player_repository.dart';
import '../../data/models/player_model.dart';
import '../../data/repositories/player_repository_impl.dart';


// Provider for the repository (using the local datasource)
final playerRepositoryProvider = Provider<PlayerRepository>((ref) {
  return PlayerRepositoryImpl();
});

// StateNotifier for list of players per team
class PlayerListNotifier extends StateNotifier<List<Player>> {
  final PlayerRepository _repository;
  final int teamId;

  PlayerListNotifier(this._repository, this.teamId) : super([]) {
    loadPlayers();
  }

  Future<void> loadPlayers() async {
    final players = await _repository.getPlayersByTeam(teamId);
    state = players;
  }

  Future<void> addPlayer(Player player) async {
    await _repository.addPlayer(player);
    await loadPlayers();
  }

  Future<void> updatePlayer(Player player) async {
    await _repository.updatePlayer(player);
    await loadPlayers();
  }

  Future<void> deletePlayer(int id) async {
    await _repository.deletePlayer(id);
    await loadPlayers();
  }
}

final playerListProvider = StateNotifierProvider.family<PlayerListNotifier, List<Player>, int>((ref, teamId) {
  final repo = ref.watch(playerRepositoryProvider);
  return PlayerListNotifier(repo, teamId);
});
