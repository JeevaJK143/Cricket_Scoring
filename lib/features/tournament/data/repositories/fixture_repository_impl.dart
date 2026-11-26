import '../../domain/repositories/fixture_repository.dart';
import '../models/fixture_model.dart';
import '../datasources/fixture_local_datasource.dart';

class FixtureRepositoryImpl implements FixtureRepository {
  final FixtureLocalDataSource localDataSource;

  FixtureRepositoryImpl({required this.localDataSource});

  @override
  Future<List<Fixture>> getFixturesByTournament(int tournamentId) async =>
      await localDataSource.getFixturesByTournament(tournamentId);

  @override
  Future<int> createFixture(Fixture fixture) async => await localDataSource.insertFixture(fixture);

  @override
  Future<void> createFixtures(List<Fixture> fixtures) async =>
      await localDataSource.insertFixtures(fixtures);

  @override
  Future<int> updateFixture(Fixture fixture) async => await localDataSource.updateFixture(fixture);

  @override
  Future<int> deleteFixture(int id) async => await localDataSource.deleteFixture(id);

  @override
  Future<int> deleteFixturesByTournament(int tournamentId) async =>
      await localDataSource.deleteFixturesByTournament(tournamentId);
}
