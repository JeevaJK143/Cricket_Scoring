import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/models/ball_event.dart';
import '../../domain/repositories/ball_event_repository.dart';
import 'match_score_state.dart';

class MatchScoreNotifier extends StateNotifier<MatchScoreState> {
  final BallEventRepository _repository;
  final int matchId;

  MatchScoreNotifier(this._repository, this.matchId) : super(const MatchScoreState()) {
    _loadExistingEvents();
  }

  Future<void> _loadExistingEvents() async {
    final events = await _repository.getBallEvents(matchId);
    int runs = 0, wickets = 0, over = 0, ballInOver = 0;
    for (var e in events) {
      runs += e.runs;
      if (e.isWicket) wickets++;
      over = e.over;
      ballInOver = e.ballInOver;
    }
    state = state.copyWith(
      totalRuns: runs,
      totalWickets: wickets,
      currentOver: over,
      ballInOver: ballInOver,
      events: events,
    );
  }

  Future<void> addRun(int runs) async {
    final next = _nextBallPosition();
    final event = BallEvent(
      matchId: matchId,
      over: next['over'] as int,
      ballInOver: next['ball'] as int,
      runs: runs,
      isWicket: false,
    );
    await _repository.insertBallEvent(event);
    state = state.copyWith(
      totalRuns: state.totalRuns + runs,
      currentOver: event.over,
      ballInOver: event.ballInOver,
      events: [...state.events, event],
    );
  }

  Future<void> recordWicket() async {
    final next = _nextBallPosition();
    final event = BallEvent(
      matchId: matchId,
      over: next['over'] as int,
      ballInOver: next['ball'] as int,
      runs: 0,
      isWicket: true,
    );
    await _repository.insertBallEvent(event);
    state = state.copyWith(
      totalWickets: state.totalWickets + 1,
      currentOver: event.over,
      ballInOver: event.ballInOver,
      events: [...state.events, event],
    );
  }

  Map<String, int> _nextBallPosition() {
    int over = state.currentOver;
    int ball = state.ballInOver;
    if (ball >= 6) {
      over += 1;
      ball = 1;
    } else {
      ball += 1;
    }
    return {'over': over, 'ball': ball};
  }

  void resetMatch() {
    state = const MatchScoreState();
  }
}
