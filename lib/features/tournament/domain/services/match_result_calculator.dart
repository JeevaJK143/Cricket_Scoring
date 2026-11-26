import '../../../match/data/models/ball_model.dart';

class InningsTotals {
  final int runs;
  final int wickets;
  final int legalBalls; // legal (non wide/no-ball) deliveries actually bowled

  const InningsTotals({this.runs = 0, this.wickets = 0, this.legalBalls = 0});
}

/// Final-state summary of a match, derived purely from its ball-by-ball
/// history — no live scoring/UI state involved. Mirrors the completion
/// rules used live in `match_page.dart`'s `_checkInningsTransition`, so a
/// match reads as "finished" here exactly when the scorer would see the
/// match-over dialog.
class MatchResultSummary {
  final int inn1TeamId;
  final int? inn2TeamId; // null if the 2nd innings hasn't started yet
  final InningsTotals inn1;
  final InningsTotals inn2;
  final int oversLimit;
  final int wicketLimit;

  const MatchResultSummary({
    required this.inn1TeamId,
    required this.inn2TeamId,
    required this.inn1,
    required this.inn2,
    required this.oversLimit,
    required this.wicketLimit,
  });

  bool get _inn1Done => inn1.wickets >= wicketLimit || inn1.legalBalls >= oversLimit * 6;

  bool get isComplete {
    if (!_inn1Done || inn2TeamId == null) return false;
    if (inn2.runs > inn1.runs) return true; // chase completed
    return inn2.wickets >= wicketLimit || inn2.legalBalls >= oversLimit * 6;
  }

  bool get isTie => isComplete && inn2.runs == inn1.runs;

  /// null if not complete, or if complete-and-tied.
  int? get winnerTeamId {
    if (!isComplete || isTie) return null;
    return inn2.runs > inn1.runs ? inn2TeamId : inn1TeamId;
  }

  int? get loserTeamId {
    if (!isComplete || isTie) return null;
    return inn2.runs > inn1.runs ? inn1TeamId : inn2TeamId;
  }

  /// Overs faced/bowled for Net Run Rate purposes — the ICC rule counts a
  /// bowled-out (or fully-out) innings as having used its FULL allotted
  /// overs, so being dismissed cheaply doesn't inflate NRR.
  int inn1BallsForNrr() => inn1.wickets >= wicketLimit ? oversLimit * 6 : inn1.legalBalls;
  int inn2BallsForNrr() => inn2.wickets >= wicketLimit ? oversLimit * 6 : inn2.legalBalls;
}

class MatchResultCalculator {
  /// Returns null if there isn't enough ball data to even determine who
  /// batted first (i.e. the match hasn't started).
  static MatchResultSummary? compute({
    required List<Ball> balls,
    required Map<int, int> playerTeamMap,
    required int oversLimit,
    required int wicketLimit,
    int wideRun = 1,
    int noBallRun = 1,
  }) {
    int? firstTeamId;
    int? secondTeamId;
    int i1Runs = 0, i1Wkts = 0, i1Balls = 0;
    int i2Runs = 0, i2Wkts = 0, i2Balls = 0;

    for (final ball in balls) {
      final batId = ball.batsmanId;
      if (batId == null) continue;
      final teamId = playerTeamMap[batId];
      if (teamId == null) continue;

      firstTeamId ??= teamId;
      final isFirstInnings = teamId == firstTeamId;
      if (!isFirstInnings) secondTeamId ??= teamId;

      int runs = ball.runs;
      if (ball.isWide) runs += wideRun;
      if (ball.isNoBall) runs += noBallRun;

      if (isFirstInnings) {
        i1Runs += runs;
        if (ball.isWicket) i1Wkts++;
        if (!ball.isWide && !ball.isNoBall) i1Balls++;
      } else {
        i2Runs += runs;
        if (ball.isWicket) i2Wkts++;
        if (!ball.isWide && !ball.isNoBall) i2Balls++;
      }
    }

    if (firstTeamId == null) return null;

    return MatchResultSummary(
      inn1TeamId: firstTeamId,
      inn2TeamId: secondTeamId,
      inn1: InningsTotals(runs: i1Runs, wickets: i1Wkts, legalBalls: i1Balls),
      inn2: InningsTotals(runs: i2Runs, wickets: i2Wkts, legalBalls: i2Balls),
      oversLimit: oversLimit,
      wicketLimit: wicketLimit,
    );
  }
}
