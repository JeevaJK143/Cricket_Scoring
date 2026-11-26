import '../../domain/models/ball_event.dart';

class MatchScoreState {
  final int totalRuns;
  final int totalWickets;
  final int currentOver;
  final int ballInOver;
  final List<BallEvent> events;

  const MatchScoreState({
    this.totalRuns = 0,
    this.totalWickets = 0,
    this.currentOver = 0,
    this.ballInOver = 0,
    this.events = const [],
  });

  MatchScoreState copyWith({
    int? totalRuns,
    int? totalWickets,
    int? currentOver,
    int? ballInOver,
    List<BallEvent>? events,
  }) {
    return MatchScoreState(
      totalRuns: totalRuns ?? this.totalRuns,
      totalWickets: totalWickets ?? this.totalWickets,
      currentOver: currentOver ?? this.currentOver,
      ballInOver: ballInOver ?? this.ballInOver,
      events: events ?? this.events,
    );
  }
}
