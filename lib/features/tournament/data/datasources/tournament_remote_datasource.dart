import '../models/tournament_model.dart';

abstract class TournamentRemoteDataSource {
  Future<List<Tournament>> fetchRemoteTournaments();
  Future<Tournament?> pushTournament(Tournament tournament);
  Future<bool> deleteRemoteTournament(int id);
}

/// Stub implementation ready for future Spring Boot REST API integration
class TournamentRemoteDataSourceImpl implements TournamentRemoteDataSource {
  @override
  Future<List<Tournament>> fetchRemoteTournaments() async {
    // Unimplemented: Ready for REST API integration
    return [];
  }

  @override
  Future<Tournament?> pushTournament(Tournament tournament) async {
    // Unimplemented: Ready for REST API integration
    return null;
  }

  @override
  Future<bool> deleteRemoteTournament(int id) async {
    // Unimplemented: Ready for REST API integration
    return false;
  }
}
