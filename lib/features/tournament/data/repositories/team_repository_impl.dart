import '../../domain/repositories/team_repository.dart';
import '../../data/models/team_model.dart';
import '../../data/datasources/team_local_datasource.dart';

class TeamRepositoryImpl implements TeamRepository {
  final TeamLocalDataSource localDataSource;

  TeamRepositoryImpl({required this.localDataSource});

  @override
  Future<List<Team>> getAllTeams() async => await localDataSource.getAllTeams();

  @override
  Future<List<Team>> getTeamsByTournament(int tournamentId) async =>
      await localDataSource.getTeamsByTournament(tournamentId);

  @override
  Future<int> createTeam(Team team) async => await localDataSource.insertTeam(team);

  @override
  Future<int> updateTeam(Team team) async => await localDataSource.updateTeam(team);

  @override
  Future<int> deleteTeam(int id) async => await localDataSource.deleteTeam(id);
}
