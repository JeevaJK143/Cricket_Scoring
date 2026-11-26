import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/datasources/tournament_local_datasource.dart';
import '../../data/datasources/tournament_remote_datasource.dart';
import '../../data/models/tournament_model.dart';
import '../../data/repositories/tournament_repository_impl.dart';
import '../../domain/repositories/tournament_repository.dart';

final tournamentRepositoryProvider = Provider<TournamentRepository>((ref) {
  return TournamentRepositoryImpl(
    localDataSource: TournamentLocalDataSourceImpl(),
    remoteDataSource: TournamentRemoteDataSourceImpl(),
  );
});

class TournamentState {
  final List<Tournament> tournaments;
  final String searchQuery;
  final String statusFilter;
  final String sortBy;
  final bool isLoading;
  final String? errorMessage;

  const TournamentState({
    this.tournaments = const [],
    this.searchQuery = '',
    this.statusFilter = 'All',
    this.sortBy = 'Newest',
    this.isLoading = false,
    this.errorMessage,
  });

  TournamentState copyWith({
    List<Tournament>? tournaments,
    String? searchQuery,
    String? statusFilter,
    String? sortBy,
    bool? isLoading,
    String? errorMessage,
  }) {
    return TournamentState(
      tournaments: tournaments ?? this.tournaments,
      searchQuery: searchQuery ?? this.searchQuery,
      statusFilter: statusFilter ?? this.statusFilter,
      sortBy: sortBy ?? this.sortBy,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage,
    );
  }
}

class TournamentNotifier extends StateNotifier<TournamentState> {
  final TournamentRepository _repository;

  TournamentNotifier(this._repository) : super(const TournamentState()) {
    loadTournaments();
  }

  Future<void> loadTournaments() async {
    state = state.copyWith(isLoading: true);
    try {
      final list = await _repository.getTournaments(
        query: state.searchQuery,
        statusFilter: state.statusFilter,
        sortBy: state.sortBy,
      );
      state = state.copyWith(tournaments: list, isLoading: false);
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
    }
  }

  void setSearchQuery(String query) {
    state = state.copyWith(searchQuery: query);
    loadTournaments();
  }

  void setStatusFilter(String filter) {
    state = state.copyWith(statusFilter: filter);
    loadTournaments();
  }

  void setSortBy(String sortBy) {
    state = state.copyWith(sortBy: sortBy);
    loadTournaments();
  }

  Future<bool> createTournament(Tournament tournament) async {
    try {
      final id = await _repository.createTournament(tournament);
      await loadTournaments();
      return id > 0;
    } catch (e) {
      state = state.copyWith(errorMessage: e.toString());
      return false;
    }
  }

  Future<bool> updateTournament(Tournament tournament) async {
    try {
      final count = await _repository.updateTournament(tournament);
      await loadTournaments();
      return count > 0;
    } catch (e) {
      state = state.copyWith(errorMessage: e.toString());
      return false;
    }
  }

  Future<bool> deleteTournament(int id) async {
    try {
      final count = await _repository.deleteTournament(id);
      await loadTournaments();
      return count > 0;
    } catch (e) {
      state = state.copyWith(errorMessage: e.toString());
      return false;
    }
  }

  Future<bool> archiveTournament(int id) async {
    try {
      final count = await _repository.archiveTournament(id);
      await loadTournaments();
      return count > 0;
    } catch (e) {
      state = state.copyWith(errorMessage: e.toString());
      return false;
    }
  }

  Future<bool> duplicateTournament(int id) async {
    try {
      final count = await _repository.duplicateTournament(id);
      await loadTournaments();
      return count > 0;
    } catch (e) {
      state = state.copyWith(errorMessage: e.toString());
      return false;
    }
  }
}

final tournamentListProvider =
    StateNotifierProvider<TournamentNotifier, TournamentState>((ref) {
  final repo = ref.watch(tournamentRepositoryProvider);
  return TournamentNotifier(repo);
});

final tournamentDetailProvider =
    FutureProvider.family<Tournament?, int>((ref, id) async {
  final repo = ref.watch(tournamentRepositoryProvider);
  return await repo.getTournament(id);
});
