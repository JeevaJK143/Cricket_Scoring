import 'package:cricket_scoring/core/database/db_balls.dart';
import '../models/team_model.dart';

abstract class TeamLocalDataSource {
  Future<List<Team>> getAllTeams();
  Future<List<Team>> getTeamsByTournament(int tournamentId);
  Future<int> insertTeam(Team team);
  Future<int> updateTeam(Team team);
  Future<int> deleteTeam(int id);
}

class TeamLocalDataSourceImpl implements TeamLocalDataSource {
  @override
  Future<List<Team>> getAllTeams() async {
    final results = await DBBalls.instance.getAllTeams();
    return results.map((e) => Team.fromMap(e)).toList();
  }

  @override
  Future<List<Team>> getTeamsByTournament(int tournamentId) async {
    final results = await DBBalls.instance.getTeamsByTournament(tournamentId);
    return results.map((e) => Team.fromMap(e)).toList();
  }

  @override
  Future<int> insertTeam(Team team) async => await DBBalls.instance.insertTeam(team);

  @override
  Future<int> updateTeam(Team team) async {
    // Simple update using raw query; DBBalls does not have generic update, so use db directly
    final db = await DBBalls.instance.database;
    return await db.update('teams', team.toMap(), where: 'id = ?', whereArgs: [team.id]);
  }

  @override
  Future<int> deleteTeam(int id) async {
    final db = await DBBalls.instance.database;
    return await db.delete('teams', where: 'id = ?', whereArgs: [id]);
  }
}
