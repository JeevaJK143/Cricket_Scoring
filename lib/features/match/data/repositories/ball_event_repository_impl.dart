import '../../domain/models/ball_event.dart';
import '../../domain/repositories/ball_event_repository.dart';
import '../../../../core/database/db_balls.dart';

class BallEventRepositoryImpl implements BallEventRepository {
  final DBBalls _dbBalls;

  BallEventRepositoryImpl(this._dbBalls);

  @override
  Future<int> insertBallEvent(BallEvent event) async {
    return await _dbBalls.insertBallEvent(event);
  }

  @override
  Future<List<BallEvent>> getBallEvents(int matchId) async {
    return await _dbBalls.getBallEvents(matchId);
  }
}
