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
  
  final Map<int, Map<String, dynamic>> batsmanStats;
  final Map<int, Map<String, dynamic>> bowlerStats;
  final Set<int> outBatsmenIds;
  
  final int totalRuns;
  final int totalWickets;
  final int totalBalls;

  final Map<String, dynamic> matchConfig;
  
  // Innings tracking
  final int currentInnings;
  final int firstInningsRuns;
  final int firstInningsWickets;
  final int firstInningsBalls;
  final int secondInningsRuns;
  final int secondInningsWickets;
  final int secondInningsBalls;
  final int? target;

  MatchStateData({
    required this.striker,
    required this.nonStriker,
    required this.currentBowler,
    required this.batsmanStats,
    required this.bowlerStats,
    required this.totalRuns,
    required this.totalWickets,
    required this.totalBalls,
    required this.outBatsmenIds,
    required this.matchConfig,
    this.currentInnings = 1,
    this.firstInningsRuns = 0,
    this.firstInningsWickets = 0,
    this.firstInningsBalls = 0,
    this.secondInningsRuns = 0,
    this.secondInningsWickets = 0,
    this.secondInningsBalls = 0,
    this.target,
  });
}

// Helper to fetch players
final matchPlayersProvider = FutureProvider.family<List<Map<String, dynamic>>, int>((ref, matchId) async {
    final db = await DBBalls.instance.database;
    return await db.query('players'); // Normally we filter by match_id but we don't have it on players table natively, assume Global or Team-based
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

  // Build a quick map for player ID to team ID
  final Map<int, int> playerTeamMap = {};
  for (var p in allPlayersList) {
    playerTeamMap[p['id'] as int] = p['team_id'] as int;
  }

  int currentInnings = 1;

  int i1Runs = 0;
  int i1Wickets = 0;
  int i1Balls = 0;

  int i2Runs = 0;
  int i2Wickets = 0;
  int i2Balls = 0;

  int? target;
  int? firstBattingTeamId;

  Map<int, Map<String, dynamic>> bStats = {};
  Map<int, Map<String, dynamic>> bwStats = {};
  Set<int> outBatsmenIds = {};

  if (currentPlayers.striker.id != null) {
    bStats.putIfAbsent(currentPlayers.striker.id!, () => {'runs': 0, 'balls': 0, 'fours': 0, 'sixes': 0});
  }
  if (currentPlayers.nonStriker.id != null) {
    bStats.putIfAbsent(currentPlayers.nonStriker.id!, () => {'runs': 0, 'balls': 0, 'fours': 0, 'sixes': 0});
  }
  if (currentPlayers.bowler.id != null) {
    bwStats.putIfAbsent(currentPlayers.bowler.id!, () => {'overs': 0, 'ballsInOver': 0, 'maidens': 0, 'runs': 0, 'wickets': 0});
  }

  for (var ball in balls) {
    final batId = ball.batsmanId;
    final bowlId = ball.bowlerId;
    if (batId == null || bowlId == null) continue;

    // Detect Innings
    int? ballTeamId = playerTeamMap[batId] ?? currentPlayers.striker.teamId;
    if (firstBattingTeamId == null) {
      firstBattingTeamId = ballTeamId;
    }
    
    bool isFirstInnings = (ballTeamId == firstBattingTeamId);
    if (!isFirstInnings && currentInnings == 1) {
      currentInnings = 2; // Transitioned to 2nd innings
      target = i1Runs + 1; // Basic target
    }

    int ballRuns = ball.runs;
    if (ball.isWide) ballRuns += (config['wide_run'] as int? ?? 1);
    if (ball.isNoBall) ballRuns += (config['no_ball_run'] as int? ?? 1);

    if (isFirstInnings) {
      i1Runs += ballRuns;
      if (ball.isWicket) i1Wickets++;
      if (!ball.isWide && !ball.isNoBall) i1Balls++;
    } else {
      i2Runs += ballRuns;
      if (ball.isWicket) i2Wickets++;
      if (!ball.isWide && !ball.isNoBall) i2Balls++;
    }

    if (ball.isWicket) {
      outBatsmenIds.add(batId);
    }

    bStats.putIfAbsent(batId, () => {'runs': 0, 'balls': 0, 'fours': 0, 'sixes': 0});
    bwStats.putIfAbsent(bowlId, () => {'overs': 0, 'ballsInOver': 0, 'maidens': 0, 'runs': 0, 'wickets': 0});

    if (!ball.isWide) {
      bStats[batId]!['balls'] = (bStats[batId]!['balls'] as int) + 1;
      bStats[batId]!['runs'] = (bStats[batId]!['runs'] as int) + ball.runs;
      if (ball.runs == 4) bStats[batId]!['fours'] = (bStats[batId]!['fours'] as int) + 1;
      if (ball.runs == 6) bStats[batId]!['sixes'] = (bStats[batId]!['sixes'] as int) + 1;
    }

    bwStats[bowlId]!['runs'] = (bwStats[bowlId]!['runs'] as int) + ballRuns;
    if (ball.isWicket && !ball.isBye && !ball.isLegBye && !ball.isNoBall && !['Run out', 'Retired Hurt', 'Retired Out'].contains(ball.wicketType)) { 
       bwStats[bowlId]!['wickets'] = (bwStats[bowlId]!['wickets'] as int) + 1;
    }

    if (!ball.isWide && !ball.isNoBall) {
      bwStats[bowlId]!['ballsInOver'] = (bwStats[bowlId]!['ballsInOver'] as int) + 1;
      if (bwStats[bowlId]!['ballsInOver'] == 6) {
         bwStats[bowlId]!['overs'] = (bwStats[bowlId]!['overs'] as int) + 1;
         bwStats[bowlId]!['ballsInOver'] = 0;
      }
    }
  }

  // Update current innings if we just transitioned based on current players
  if (firstBattingTeamId != null && currentPlayers.striker.teamId != firstBattingTeamId) {
     currentInnings = 2;
     target = i1Runs + 1;
  }

  return AsyncValue.data(MatchStateData(
    striker: currentPlayers.striker,
    nonStriker: currentPlayers.nonStriker,
    currentBowler: currentPlayers.bowler,
    batsmanStats: bStats,
    bowlerStats: bwStats,
    totalRuns: currentInnings == 1 ? i1Runs : i2Runs,
    totalWickets: currentInnings == 1 ? i1Wickets : i2Wickets,
    totalBalls: currentInnings == 1 ? i1Balls : i2Balls,
    outBatsmenIds: outBatsmenIds,
    matchConfig: config,
    currentInnings: currentInnings,
    firstInningsRuns: i1Runs,
    firstInningsWickets: i1Wickets,
    firstInningsBalls: i1Balls,
    secondInningsRuns: i2Runs,
    secondInningsWickets: i2Wickets,
    secondInningsBalls: i2Balls,
    target: target,
  ));
});
