import '../../data/models/tournament_model.dart';

abstract class TournamentRepository {
  Future<int> createTournament(Tournament tournament);
  Future<int> updateTournament(Tournament tournament);
  Future<int> deleteTournament(int id);
  Future<int> archiveTournament(int id);
  Future<int> duplicateTournament(int id);
  Future<Tournament?> getTournament(int id);
  Future<List<Tournament>> getTournaments({
    String? query,
    String? statusFilter,
    String? sortBy,
  });
}
