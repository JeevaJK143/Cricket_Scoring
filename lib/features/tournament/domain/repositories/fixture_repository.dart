import '../../data/models/fixture_model.dart';

abstract class FixtureRepository {
  Future<List<Fixture>> getFixturesByTournament(int tournamentId);
  Future<int> createFixture(Fixture fixture);
  Future<void> createFixtures(List<Fixture> fixtures);
  Future<int> updateFixture(Fixture fixture);
  Future<int> deleteFixture(int id);
  Future<int> deleteFixturesByTournament(int tournamentId);
}
