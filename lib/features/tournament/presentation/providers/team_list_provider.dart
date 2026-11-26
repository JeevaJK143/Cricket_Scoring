import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/repositories/team_repository.dart';
import '../../data/models/team_model.dart';
import '../../data/repositories/team_repository_impl.dart';
import '../../data/datasources/team_local_datasource.dart';

// Provider for the repository (using the local datasource)
final teamRepositoryProvider = Provider<TeamRepository>((ref) {
  return TeamRepositoryImpl(
    localDataSource: TeamLocalDataSourceImpl(),
  );
});

// StateNotifier for list of teams, scoped to a tournament (null = all teams)
class TeamListNotifier extends StateNotifier<List<Team>> {
  final TeamRepository _repository;
  final int? _tournamentId;

  TeamListNotifier(this._repository, this._tournamentId) : super([]) {
    loadTeams();
  }

  Future<void> loadTeams() async {
    final teams = _tournamentId != null
        ? await _repository.getTeamsByTournament(_tournamentId)
        : await _repository.getAllTeams();
    state = teams;
  }

  Future<void> addTeam(Team team) async {
    await _repository.createTeam(team);
    await loadTeams();
  }

  Future<void> updateTeam(Team team) async {
    await _repository.updateTeam(team);
    await loadTeams();
  }

  Future<void> deleteTeam(int id) async {
    await _repository.deleteTeam(id);
    await loadTeams();
  }
}

final teamListProvider = StateNotifierProvider.family<TeamListNotifier, List<Team>, int?>((ref, tournamentId) {
  final repo = ref.watch(teamRepositoryProvider);
  return TeamListNotifier(repo, tournamentId);
});
