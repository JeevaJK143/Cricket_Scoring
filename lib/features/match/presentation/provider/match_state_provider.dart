import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/models/player_model.dart';
import '../../../../core/database/db_balls.dart';
import 'ball_provider.dart';
import 'current_players_provider.dart';

final matchConfigProvider = FutureProvider.family<Map<String, dynamic>?, int>((ref, matchId) async {
  return await DBBalls.instance.getMatch(matchId);
});

class MatchStateData {
  final Player striker;
  final Player nonStriker;
  final Player currentBowler;

  // Per-innings batting stats: {playerId: {runs, balls, fours, sixes}}
  final Map<int, Map<String, dynamic>> inn1BatsmanStats;
  final Map<int, Map<String, dynamic>> inn2BatsmanStats;

  // Per-innings bowling stats: {playerId: {overs, ballsInOver, maidens, runs, wickets}}
  final Map<int, Map<String, dynamic>> inn1BowlerStats;
  final Map<int, Map<String, dynamic>> inn2BowlerStats;

  // How-out info: {playerId: {type, fielder, bowler, over, score}}
  final Map<int, Map<String, dynamic>> batsmanHowOut;

  // Extras per innings: {wides, noBalls, byes, legByes}
  final Map<String, int> inn1Extras;
  final Map<String, int> inn2Extras;

  // Fall of wickets per innings: [{n, player, playerRuns, score, over}, ...]
  final List<Map<String, dynamic>> inn1FallOfWickets;
  final List<Map<String, dynamic>> inn2FallOfWickets;

  // Last wicket per innings: {player, playerRuns, score, over}
  final Map<String, dynamic>? inn1LastWicket;
  final Map<String, dynamic>? inn2LastWicket;

  // Current partnership: {runs, balls}
  final Map<String, int> currentPartnership;

  final Set<int> outBatsmenIds;

  final int totalRuns;
  final int totalWickets;
  final int totalBalls;
  final Map<String, dynamic> matchConfig;

  final int currentInnings;
  final int firstInningsRuns;
  final int firstInningsWickets;
  final int firstInningsBalls;
  final int secondInningsRuns;
  final int secondInningsWickets;
  final int secondInningsBalls;
  final int? target;
  final int? inn1BatTeamId;

  MatchStateData({
    required this.striker,
    required this.nonStriker,
    required this.currentBowler,
    required this.inn1BatsmanStats,
    required this.inn2BatsmanStats,
    required this.inn1BowlerStats,
    required this.inn2BowlerStats,
    required this.batsmanHowOut,
    required this.inn1Extras,
    required this.inn2Extras,
    required this.inn1FallOfWickets,
    required this.inn2FallOfWickets,
    required this.currentPartnership,
    required this.outBatsmenIds,
    required this.totalRuns,
    required this.totalWickets,
    required this.totalBalls,
    required this.matchConfig,
    this.inn1LastWicket,
    this.inn2LastWicket,
    this.currentInnings = 1,
    this.firstInningsRuns = 0,
    this.firstInningsWickets = 0,
    this.firstInningsBalls = 0,
    this.secondInningsRuns = 0,
    this.secondInningsWickets = 0,
    this.secondInningsBalls = 0,
    this.target,
    this.inn1BatTeamId,
  });

  // ── Convenience getters ──────────────────────────────────────────────────

  Map<int, Map<String, dynamic>> get batsmanStats =>
      currentInnings == 1 ? inn1BatsmanStats : inn2BatsmanStats;

  Map<int, Map<String, dynamic>> get bowlerStats =>
      currentInnings == 1 ? inn1BowlerStats : inn2BowlerStats;

  Map<String, int> get currentExtras =>
      currentInnings == 1 ? inn1Extras : inn2Extras;

  List<Map<String, dynamic>> get currentFallOfWickets =>
      currentInnings == 1 ? inn1FallOfWickets : inn2FallOfWickets;

  /// Last wicket in the CURRENT innings (null if no wickets yet).
  Map<String, dynamic>? get lastWicket =>
      currentInnings == 1 ? inn1LastWicket : inn2LastWicket;
}

final matchPlayersProvider = FutureProvider.family<List<Map<String, dynamic>>, int>((ref, matchId) async {
  final db = await DBBalls.instance.database;
  return await db.query('players');
});

final matchStateProvider = Provider.family<AsyncValue<MatchStateData>, int>((ref, matchId) {
  final ballsAsync = ref.watch(ballsProvider(matchId));
  final configAsync = ref.watch(matchConfigProvider(matchId));
  final playersAsync = ref.watch(matchPlayersProvider(matchId));
  final currentPlayers = ref.watch(currentPlayersProvider);

  if (ballsAsync.isLoading || configAsync.isLoading || playersAsync.isLoading) {
    return const AsyncLoading();
  }
  if (ballsAsync.hasError) return AsyncError(ballsAsync.error!, ballsAsync.stackTrace!);
  if (configAsync.hasError) return AsyncError(configAsync.error!, configAsync.stackTrace!);

  final balls = ballsAsync.value ?? [];
  final config = configAsync.value ?? {};
  final allPlayersList = playersAsync.value ?? [];

  final Map<int, int> playerTeamMap = {};
  final Map<int, String> playerNameMap = {};
  for (var p in allPlayersList) {
    final id = p['id'] as int;
    playerTeamMap[id] = p['team_id'] as int;
    playerNameMap[id] = p['name'] as String;
  }

  final wideRun = config['wide_run'] as int? ?? 1;
  final noBallRun = config['no_ball_run'] as int? ?? 1;

  int currentInnings = 1;
  int i1Runs = 0, i1Wickets = 0, i1Balls = 0;
  int i2Runs = 0, i2Wickets = 0, i2Balls = 0;
  int? target;
  int? firstBattingTeamId;

  // Per-innings stats maps
  final Map<int, Map<String, dynamic>> i1bStats = {};
  final Map<int, Map<String, dynamic>> i2bStats = {};
  final Map<int, Map<String, dynamic>> i1bwStats = {};
  final Map<int, Map<String, dynamic>> i2bwStats = {};
  final Map<int, Map<String, dynamic>> bHowOut = {};
  final Set<int> outBatsmenIds = {};

  // Extras per innings
  final Map<String, int> i1Extras = {'wides': 0, 'noBalls': 0, 'byes': 0, 'legByes': 0};
  final Map<String, int> i2Extras = {'wides': 0, 'noBalls': 0, 'byes': 0, 'legByes': 0};

  // Fall of wickets
  final List<Map<String, dynamic>> i1FoW = [];
  final List<Map<String, dynamic>> i2FoW = [];
  Map<String, dynamic>? inn1LastWicket;
  Map<String, dynamic>? inn2LastWicket;

  // Partnership tracking (score and legal balls at start of current partnership)
  int partnershipStartScoreI1 = 0;
  int partnershipStartBallsI1 = 0;
  int partnershipStartScoreI2 = 0;
  int partnershipStartBallsI2 = 0;

  // Seed current players into stats so they appear before first ball
  if (currentPlayers.striker.id != null) {
    i1bStats.putIfAbsent(currentPlayers.striker.id!, () => {'runs': 0, 'balls': 0, 'fours': 0, 'sixes': 0});
    i2bStats.putIfAbsent(currentPlayers.striker.id!, () => {'runs': 0, 'balls': 0, 'fours': 0, 'sixes': 0});
  }
  if (currentPlayers.nonStriker.id != null) {
    i1bStats.putIfAbsent(currentPlayers.nonStriker.id!, () => {'runs': 0, 'balls': 0, 'fours': 0, 'sixes': 0});
    i2bStats.putIfAbsent(currentPlayers.nonStriker.id!, () => {'runs': 0, 'balls': 0, 'fours': 0, 'sixes': 0});
  }
  if (currentPlayers.bowler.id != null) {
    i1bwStats.putIfAbsent(currentPlayers.bowler.id!, () => {'overs': 0, 'ballsInOver': 0, 'maidens': 0, 'runs': 0, 'wickets': 0, '_overRuns': 0});
    i2bwStats.putIfAbsent(currentPlayers.bowler.id!, () => {'overs': 0, 'ballsInOver': 0, 'maidens': 0, 'runs': 0, 'wickets': 0, '_overRuns': 0});
  }

  for (var ball in balls) {
    final batId = ball.batsmanId;
    final bowlId = ball.bowlerId;
    if (batId == null || bowlId == null) continue;

    // Detect innings transition
    final ballTeamId = playerTeamMap[batId] ?? currentPlayers.striker.teamId;
    if (firstBattingTeamId == null) firstBattingTeamId = ballTeamId;

    final isFirstInnings = (ballTeamId == firstBattingTeamId);
    if (!isFirstInnings && currentInnings == 1) {
      currentInnings = 2;
      target = i1Runs + 1;
    }

    final bStats = isFirstInnings ? i1bStats : i2bStats;
    final bwStats = isFirstInnings ? i1bwStats : i2bwStats;
    final extras = isFirstInnings ? i1Extras : i2Extras;

    int ballRuns = ball.runs;
    if (ball.isWide) ballRuns += wideRun;
    if (ball.isNoBall) ballRuns += noBallRun;

    // Innings totals
    if (isFirstInnings) {
      i1Runs += ballRuns;
      if (ball.isWicket) i1Wickets++;
      if (!ball.isWide && !ball.isNoBall) i1Balls++;
    } else {
      i2Runs += ballRuns;
      if (ball.isWicket) i2Wickets++;
      if (!ball.isWide && !ball.isNoBall) i2Balls++;
    }

    // Wicket handling
    if (ball.isWicket) {
      final outId = ball.outBatsmanId ?? batId;
      outBatsmenIds.add(outId);

      final bowlerName = playerNameMap[bowlId] ?? '';
      final fieldName = (ball.fielderName?.isNotEmpty == true) ? ball.fielderName! : '';
      final scoreAtWicket = isFirstInnings ? i1Runs : i2Runs;
      final wicketNum = isFirstInnings ? i1Wickets : i2Wickets;
      final overStr = '${ball.overNumber}.${ball.ballNumber}';
      final outPlayerRuns = bStats[outId]?['runs'] as int? ?? 0;

      bHowOut[outId] = {
        'type': ball.wicketType ?? 'out',
        'fielder': fieldName,
        'bowler': bowlerName,
        'over': overStr,
        'score': scoreAtWicket,
      };

      final fowEntry = {
        'n': wicketNum,
        'player': playerNameMap[outId] ?? 'Player',
        'playerRuns': outPlayerRuns,
        'score': scoreAtWicket,
        'over': overStr,
      };

      if (isFirstInnings) {
        i1FoW.add(fowEntry);
        inn1LastWicket = fowEntry;
        partnershipStartScoreI1 = i1Runs;
        partnershipStartBallsI1 = i1Balls;
      } else {
        i2FoW.add(fowEntry);
        inn2LastWicket = fowEntry;
        partnershipStartScoreI2 = i2Runs;
        partnershipStartBallsI2 = i2Balls;
      }
    }

    // Extras
    if (ball.isWide) extras['wides'] = extras['wides']! + wideRun + ball.runs;
    if (ball.isNoBall) extras['noBalls'] = extras['noBalls']! + noBallRun;
    if (ball.isBye) extras['byes'] = extras['byes']! + ball.runs;
    if (ball.isLegBye) extras['legByes'] = extras['legByes']! + ball.runs;

    // Batting stats
    bStats.putIfAbsent(batId, () => {'runs': 0, 'balls': 0, 'fours': 0, 'sixes': 0});
    if (!ball.isWide) {
      bStats[batId]!['balls'] = (bStats[batId]!['balls'] as int) + 1;
      if (!ball.isBye && !ball.isLegBye) {
        bStats[batId]!['runs'] = (bStats[batId]!['runs'] as int) + ball.runs;
        if (ball.runs == 4) bStats[batId]!['fours'] = (bStats[batId]!['fours'] as int) + 1;
        if (ball.runs == 6) bStats[batId]!['sixes'] = (bStats[batId]!['sixes'] as int) + 1;
      }
    }

    // Bowling stats
    bwStats.putIfAbsent(bowlId, () => {'overs': 0, 'ballsInOver': 0, 'maidens': 0, 'runs': 0, 'wickets': 0, '_overRuns': 0});
    bwStats[bowlId]!['runs'] = (bwStats[bowlId]!['runs'] as int) + ballRuns;
    bwStats[bowlId]!['_overRuns'] = (bwStats[bowlId]!['_overRuns'] as int) + ballRuns;

    if (ball.isWicket && !ball.isBye && !ball.isLegBye && !ball.isNoBall &&
        !['Run out', 'Retired Hurt', 'Retired Out'].contains(ball.wicketType)) {
      bwStats[bowlId]!['wickets'] = (bwStats[bowlId]!['wickets'] as int) + 1;
    }

    if (!ball.isWide && !ball.isNoBall) {
      bwStats[bowlId]!['ballsInOver'] = (bwStats[bowlId]!['ballsInOver'] as int) + 1;
      if (bwStats[bowlId]!['ballsInOver'] == 6) {
        bwStats[bowlId]!['overs'] = (bwStats[bowlId]!['overs'] as int) + 1;
        bwStats[bowlId]!['ballsInOver'] = 0;
        if ((bwStats[bowlId]!['_overRuns'] as int) == 0) {
          bwStats[bowlId]!['maidens'] = (bwStats[bowlId]!['maidens'] as int) + 1;
        }
        bwStats[bowlId]!['_overRuns'] = 0;
      }
    }
  }

  // Innings 2 transition from current player team
  if (firstBattingTeamId != null && currentPlayers.striker.teamId != firstBattingTeamId) {
    currentInnings = 2;
    target ??= i1Runs + 1;
  }

  // Compute current partnership
  final int partRuns;
  final int partBalls;
  if (currentInnings == 1) {
    partRuns = i1Runs - partnershipStartScoreI1;
    partBalls = i1Balls - partnershipStartBallsI1;
  } else {
    partRuns = i2Runs - partnershipStartScoreI2;
    partBalls = i2Balls - partnershipStartBallsI2;
  }

  return AsyncValue.data(MatchStateData(
    striker: currentPlayers.striker,
    nonStriker: currentPlayers.nonStriker,
    currentBowler: currentPlayers.bowler,
    inn1BatsmanStats: i1bStats,
    inn2BatsmanStats: i2bStats,
    inn1BowlerStats: i1bwStats,
    inn2BowlerStats: i2bwStats,
    batsmanHowOut: bHowOut,
    inn1Extras: i1Extras,
    inn2Extras: i2Extras,
    inn1FallOfWickets: i1FoW,
    inn2FallOfWickets: i2FoW,
    inn1LastWicket: inn1LastWicket,
    inn2LastWicket: inn2LastWicket,
    currentPartnership: {'runs': partRuns, 'balls': partBalls},
    outBatsmenIds: outBatsmenIds,
    totalRuns: currentInnings == 1 ? i1Runs : i2Runs,
    totalWickets: currentInnings == 1 ? i1Wickets : i2Wickets,
    totalBalls: currentInnings == 1 ? i1Balls : i2Balls,
    matchConfig: config,
    currentInnings: currentInnings,
    firstInningsRuns: i1Runs,
    firstInningsWickets: i1Wickets,
    firstInningsBalls: i1Balls,
    secondInningsRuns: i2Runs,
    secondInningsWickets: i2Wickets,
    secondInningsBalls: i2Balls,
    target: target,
    inn1BatTeamId: firstBattingTeamId,
  ));
});
