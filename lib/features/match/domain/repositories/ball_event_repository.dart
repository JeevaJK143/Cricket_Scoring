import '../models/ball_event.dart';

abstract class BallEventRepository {
  Future<int> insertBallEvent(BallEvent event);
  Future<List<BallEvent>> getBallEvents(int matchId);
}
