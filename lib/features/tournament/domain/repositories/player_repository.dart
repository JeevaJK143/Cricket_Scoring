// Repository Interface for Player
import '../../../tournament/data/models/player_model.dart';

abstract class PlayerRepository {
  Future<int> addPlayer(Player player);
  Future<int> updatePlayer(Player player);
  Future<int> deletePlayer(int id);
  Future<List<Player>> getPlayersByTeam(int teamId);
}
