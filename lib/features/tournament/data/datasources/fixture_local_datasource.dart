import '../../../../core/database/db_balls.dart';
import '../models/fixture_model.dart';

abstract class FixtureLocalDataSource {
  Future<List<Fixture>> getFixturesByTournament(int tournamentId);
  Future<int> insertFixture(Fixture fixture);
  Future<void> insertFixtures(List<Fixture> fixtures);
  Future<int> updateFixture(Fixture fixture);
  Future<int> deleteFixture(int id);
  Future<int> deleteFixturesByTournament(int tournamentId);
}

class FixtureLocalDataSourceImpl implements FixtureLocalDataSource {
  @override
  Future<List<Fixture>> getFixturesByTournament(int tournamentId) async {
    final results = await DBBalls.instance.getFixturesByTournament(tournamentId);
    return results.map((e) => Fixture.fromMap(e)).toList();
  }

  @override
  Future<int> insertFixture(Fixture fixture) async {
    return await DBBalls.instance.insertFixture(fixture.toMap());
  }

  @override
  Future<void> insertFixtures(List<Fixture> fixtures) async {
    for (final fixture in fixtures) {
      await DBBalls.instance.insertFixture(fixture.toMap());
    }
  }

  @override
  Future<int> updateFixture(Fixture fixture) async {
    return await DBBalls.instance.updateFixture(fixture.id!, fixture.toMap());
  }

  @override
  Future<int> deleteFixture(int id) async {
    return await DBBalls.instance.deleteFixture(id);
  }

  @override
  Future<int> deleteFixturesByTournament(int tournamentId) async {
    return await DBBalls.instance.deleteFixturesByTournament(tournamentId);
  }
}
