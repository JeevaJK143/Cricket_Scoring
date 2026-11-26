import '../../../../core/database/db_balls.dart';
import '../../domain/repositories/player_repository.dart';
import '../models/player_model.dart';

class PlayerRepositoryImpl implements PlayerRepository {
  @override
  Future<int> addPlayer(Player player) async {
    return await DBBalls.instance.insertPlayer(player);
  }

  @override
  Future<int> updatePlayer(Player player) async {
    return await DBBalls.instance.updatePlayer(player);
  }

  @override
  Future<int> deletePlayer(int id) async {
    return await DBBalls.instance.deletePlayer(id);
  }

  @override
  Future<List<Player>> getPlayersByTeam(int teamId) async {
    return await DBBalls.instance.getPlayersByTeam(teamId);
  }
}
