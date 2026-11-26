import '../../domain/repositories/tournament_repository.dart';
import '../datasources/tournament_local_datasource.dart';
import '../datasources/tournament_remote_datasource.dart';
import '../models/tournament_model.dart';

class TournamentRepositoryImpl implements TournamentRepository {
  final TournamentLocalDataSource localDataSource;
  final TournamentRemoteDataSource remoteDataSource;

  TournamentRepositoryImpl({
    required this.localDataSource,
    required this.remoteDataSource,
  });

  @override
  Future<int> createTournament(Tournament tournament) async {
    return await localDataSource.createTournament(tournament);
  }

  @override
  Future<int> updateTournament(Tournament tournament) async {
    return await localDataSource.updateTournament(tournament);
  }

  @override
  Future<int> deleteTournament(int id) async {
    return await localDataSource.deleteTournament(id);
  }

  @override
  Future<int> archiveTournament(int id) async {
    final t = await localDataSource.getTournamentById(id);
    if (t == null) return 0;
    final updated = t.copyWith(
      status: t.status == 'Archived' ? 'Active' : 'Archived',
    );
    return await localDataSource.updateTournament(updated);
  }

  @override
  Future<int> duplicateTournament(int id) async {
    final t = await localDataSource.getTournamentById(id);
    if (t == null) return 0;
    final duplicate = t.copyWith(
      id: null,
      name: '${t.name} (Copy)',
      status: 'Active',
      teamsCount: 0,
      matchesCount: 0,
      createdAt: DateTime.now().toIso8601String(),
      updatedAt: DateTime.now().toIso8601String(),
    );
    return await localDataSource.createTournament(duplicate);
  }

  @override
  Future<Tournament?> getTournament(int id) async {
    return await localDataSource.getTournamentById(id);
  }

  @override
  Future<List<Tournament>> getTournaments({
    String? query,
    String? statusFilter,
    String? sortBy,
  }) async {
    List<Tournament> list;
    if (query != null && query.trim().isNotEmpty) {
      list = await localDataSource.searchTournaments(query);
    } else {
      list = await localDataSource.getAllTournaments();
    }

    if (statusFilter != null && statusFilter.isNotEmpty && statusFilter != 'All') {
      list = list.where((t) => t.status == statusFilter).toList();
    }

    if (sortBy != null) {
      switch (sortBy) {
        case 'Name':
          list.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
          break;
        case 'Matches':
          list.sort((a, b) => b.matchesCount.compareTo(a.matchesCount));
          break;
        case 'Newest':
        default:
          list.sort((a, b) => (b.id ?? 0).compareTo(a.id ?? 0));
          break;
      }
    }

    return list;
  }
}
