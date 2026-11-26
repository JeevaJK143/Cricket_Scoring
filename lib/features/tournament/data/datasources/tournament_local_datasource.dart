import '../../../../core/database/db_balls.dart';
import '../models/tournament_model.dart';

abstract class TournamentLocalDataSource {
  Future<int> createTournament(Tournament tournament);
  Future<int> updateTournament(Tournament tournament);
  Future<int> deleteTournament(int id);
  Future<Tournament?> getTournamentById(int id);
  Future<List<Tournament>> getAllTournaments();
  Future<List<Tournament>> searchTournaments(String query);
}

class TournamentLocalDataSourceImpl implements TournamentLocalDataSource {
  final DBBalls dbInstance;

  TournamentLocalDataSourceImpl({DBBalls? db})
      : dbInstance = db ?? DBBalls.instance;

  @override
  Future<int> createTournament(Tournament tournament) async {
    final db = await dbInstance.database;
    return await db.insert('tournaments', tournament.toMap());
  }

  @override
  Future<int> updateTournament(Tournament tournament) async {
    final db = await dbInstance.database;
    if (tournament.id == null) return 0;
    final updatedData = {
      ...tournament.toMap(),
      'updated_at': DateTime.now().toIso8601String(),
    };
    return await db.update(
      'tournaments',
      updatedData,
      where: 'id = ?',
      whereArgs: [tournament.id],
    );
  }

  @override
  Future<int> deleteTournament(int id) async {
    final db = await dbInstance.database;
    // Soft delete for offline sync compatibility
    return await db.update(
      'tournaments',
      {'is_deleted': 1, 'updated_at': DateTime.now().toIso8601String()},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  @override
  Future<Tournament?> getTournamentById(int id) async {
    final db = await dbInstance.database;
    final maps = await db.query(
      'tournaments',
      where: 'id = ? AND is_deleted = 0',
      whereArgs: [id],
    );
    if (maps.isNotEmpty) {
      return Tournament.fromMap(maps.first);
    }
    return null;
  }

  @override
  Future<List<Tournament>> getAllTournaments() async {
    final db = await dbInstance.database;
    final maps = await db.query(
      'tournaments',
      where: 'is_deleted = 0',
      orderBy: 'id DESC',
    );
    return maps.map((e) => Tournament.fromMap(e)).toList();
  }

  @override
  Future<List<Tournament>> searchTournaments(String query) async {
    final db = await dbInstance.database;
    final maps = await db.query(
      'tournaments',
      where: 'LOWER(name) LIKE ? AND is_deleted = 0',
      whereArgs: ['%${query.toLowerCase().trim()}%'],
      orderBy: 'id DESC',
    );
    return maps.map((e) => Tournament.fromMap(e)).toList();
  }
}
