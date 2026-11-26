import '../../../../core/database/db_balls.dart';
import '../../../match/data/models/player_model.dart';

class PlayerLocalDataSource {
  final DBBalls _dbBalls = DBBalls.instance;

  Future<int> createPlayer(Player player) async {
    final db = await _dbBalls.database;
    return await db.insert('players', player.toMap());
  }

  Future<List<Player>> getPlayersByTeam(int teamId) async {
    final db = await _dbBalls.database;
    final maps = await db.query('players', where: 'team_id = ?', whereArgs: [teamId]);
    return maps.map((e) => Player.fromMap(e)).toList();
  }

  Future<int> updatePlayer(Player player) async {
    final db = await _dbBalls.database;
    return await db.update('players', player.toMap(), where: 'id = ?', whereArgs: [player.id]);
  }

  Future<int> deletePlayer(int id) async {
    final db = await _dbBalls.database;
    return await db.delete('players', where: 'id = ?', whereArgs: [id]);
  }
}
