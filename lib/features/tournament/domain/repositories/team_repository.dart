import '../../data/models/team_model.dart';

abstract class TeamRepository {
  Future<List<Team>> getAllTeams();
  Future<List<Team>> getTeamsByTournament(int tournamentId);
  Future<int> createTeam(Team team);
  Future<int> updateTeam(Team team);
  Future<int> deleteTeam(int id);
}
