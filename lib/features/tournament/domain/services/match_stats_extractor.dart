import '../../../match/data/models/ball_model.dart';
import '../../data/models/team_model.dart';
import '../../data/models/player_model.dart';
import 'match_result_calculator.dart';

const List<String> _fieldedWicketTypes = ['Caught', 'Stumped', 'Run out'];
const List<String> _bowlerCreditWicketTypes = [
  'Bowled',
  'Caught',
  'Lbw',
  'LBW',
  'Stumped',
  'Hit Wicket',
];

class TeamInningsBreakdown {
  final int teamId;
  int runs = 0;
  int wickets = 0;
  int legalBalls = 0;
  int fours = 0;
  int sixes = 0;
  int extras = 0;
  int dotBalls = 0;

  TeamInningsBreakdown(this.teamId);
}

class BattingLine {
  final int playerId;
  int runs = 0;
  int balls = 0;
  int fours = 0;
  int sixes = 0;
  bool isOut = false;

  BattingLine(this.playerId);
}

class BowlingLine {
  final int playerId;
  int legalBalls = 0;
  int runsConceded = 0;
  int wickets = 0;
  int maidens = 0;
  int dotBalls = 0;

  int _ballsInOver = 0;
  int _runsInOver = 0;

  BowlingLine(this.playerId);
}

class FieldingLine {
  final int playerId;
  int catches = 0;
  int runOuts = 0;
  int stumpings = 0;

  FieldingLine(this.playerId);
}

/// Rich, single-pass breakdown of one match's ball-by-ball data — team
/// innings totals, and per-player batting/bowling/fielding lines. Reuses
/// [MatchResultSummary] (built from the same innings totals) so
/// "is this match complete / who won" logic never disagrees between the
/// points table and the statistics module.
class MatchStatsBreakdown {
  final MatchResultSummary result;
  final TeamInningsBreakdown inn1;
  final TeamInningsBreakdown? inn2;
  final Map<int, BattingLine> batting;
  final Map<int, BowlingLine> bowling;
  final Map<int, FieldingLine> fielding;

  const MatchStatsBreakdown({
    required this.result,
    required this.inn1,
    required this.inn2,
    required this.batting,
    required this.bowling,
    required this.fielding,
  });
}

class MatchStatsExtractor {
  static MatchStatsBreakdown? extract({
    required List<Ball> balls,
    required Map<int, int> playerTeamMap,
    required List<Team> teams,
    required List<Player> players,
    required int oversLimit,
    required int wicketLimit,
    int wideRun = 1,
    int noBallRun = 1,
  }) {
    if (balls.isEmpty) return null;

    // Roster lookup for resolving free-text `fielderName` to a player id —
    // scoped per team since the same name could exist on both sides.
    final Map<int, Map<String, List<int>>> rosterByTeam = {};
    for (final p in players) {
      if (p.id == null) continue;
      final teamRoster = rosterByTeam.putIfAbsent(p.teamId, () => {});
      teamRoster.putIfAbsent(p.name.trim().toLowerCase(), () => []).add(p.id!);
    }

    int? firstTeamId;
    int? secondTeamId;
    TeamInningsBreakdown? inn1;
    TeamInningsBreakdown? inn2;
    final batting = <int, BattingLine>{};
    final bowling = <int, BowlingLine>{};
    final fielding = <int, FieldingLine>{};

    for (final ball in balls) {
      final batId = ball.batsmanId;
      final bowlId = ball.bowlerId;
      if (batId == null || bowlId == null) continue;
      final battingTeamId = playerTeamMap[batId];
      if (battingTeamId == null) continue;

      firstTeamId ??= battingTeamId;
      final isFirstInnings = battingTeamId == firstTeamId;
      if (!isFirstInnings) secondTeamId ??= battingTeamId;

      inn1 ??= TeamInningsBreakdown(firstTeamId);
      if (!isFirstInnings) inn2 ??= TeamInningsBreakdown(secondTeamId!);
      final inn = isFirstInnings ? inn1 : inn2!;

      int ballRuns = ball.runs;
      if (ball.isWide) ballRuns += wideRun;
      if (ball.isNoBall) ballRuns += noBallRun;

      inn.runs += ballRuns;
      if (ball.isWicket) inn.wickets++;
      if (!ball.isWide && !ball.isNoBall) inn.legalBalls++;
      if (!ball.isWide && ball.runs == 4) inn.fours++;
      if (!ball.isWide && ball.runs == 6) inn.sixes++;

      int extrasThisBall = 0;
      if (ball.isWide) extrasThisBall += wideRun + ball.runs;
      if (ball.isNoBall) extrasThisBall += noBallRun;
      if (ball.isBye) extrasThisBall += ball.runs;
      if (ball.isLegBye) extrasThisBall += ball.runs;
      inn.extras += extrasThisBall;

      if (!ball.isWide && !ball.isNoBall && ballRuns == 0) inn.dotBalls++;

      // Batting line
      final bLine = batting.putIfAbsent(batId, () => BattingLine(batId));
      if (!ball.isWide) {
        bLine.balls++;
        if (!ball.isBye && !ball.isLegBye) {
          bLine.runs += ball.runs;
          if (ball.runs == 4) bLine.fours++;
          if (ball.runs == 6) bLine.sixes++;
        }
      }

      // Bowling line
      final wLine = bowling.putIfAbsent(bowlId, () => BowlingLine(bowlId));
      wLine.runsConceded += ballRuns;
      wLine._runsInOver += ballRuns;
      if (!ball.isWide && !ball.isNoBall) {
        wLine.legalBalls++;
        wLine._ballsInOver++;
        if (ballRuns == 0) wLine.dotBalls++;
        if (wLine._ballsInOver == 6) {
          if (wLine._runsInOver == 0) wLine.maidens++;
          wLine._ballsInOver = 0;
          wLine._runsInOver = 0;
        }
      }
      if (ball.isWicket && _bowlerCreditWicketTypes.contains(ball.wicketType)) {
        wLine.wickets++;
      }

      // Wicket + fielding attribution
      if (ball.isWicket) {
        final outId = ball.outBatsmanId ?? batId;
        batting.putIfAbsent(outId, () => BattingLine(outId)).isOut = true;

        final fielderName = ball.fielderName?.trim();
        if (fielderName != null && fielderName.isNotEmpty && _fieldedWicketTypes.contains(ball.wicketType)) {
          final bowlingTeamId = playerTeamMap[bowlId];
          final teamRoster = bowlingTeamId != null ? rosterByTeam[bowlingTeamId] : null;
          final candidates = teamRoster?[fielderName.toLowerCase()];
          if (candidates != null && candidates.length == 1) {
            final fLine = fielding.putIfAbsent(candidates.first, () => FieldingLine(candidates.first));
            switch (ball.wicketType) {
              case 'Caught':
                fLine.catches++;
                break;
              case 'Run out':
                fLine.runOuts++;
                break;
              case 'Stumped':
                fLine.stumpings++;
                break;
            }
          }
        }
      }
    }

    if (inn1 == null) return null;

    final result = MatchResultSummary(
      inn1TeamId: inn1.teamId,
      inn2TeamId: inn2?.teamId,
      inn1: InningsTotals(runs: inn1.runs, wickets: inn1.wickets, legalBalls: inn1.legalBalls),
      inn2: InningsTotals(runs: inn2?.runs ?? 0, wickets: inn2?.wickets ?? 0, legalBalls: inn2?.legalBalls ?? 0),
      oversLimit: oversLimit,
      wicketLimit: wicketLimit,
    );

    return MatchStatsBreakdown(
      result: result,
      inn1: inn1,
      inn2: inn2,
      batting: batting,
      bowling: bowling,
      fielding: fielding,
    );
  }
}
