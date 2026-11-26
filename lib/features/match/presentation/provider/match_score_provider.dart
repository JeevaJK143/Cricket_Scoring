import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/database/db_balls.dart';
import '../../domain/repositories/ball_event_repository.dart';
import '../../data/repositories/ball_event_repository_impl.dart';
import '../provider/match_score_notifier.dart';
import '../provider/match_score_state.dart';

/// Provider for the [BallEventRepository] implementation.
final ballEventRepositoryProvider = Provider<BallEventRepository>((ref) {
  return BallEventRepositoryImpl(DBBalls.instance);
});

/// Family provider for a [MatchScoreNotifier] tied to a specific match ID.
final matchScoreNotifierProvider = StateNotifierProvider.family<MatchScoreNotifier, MatchScoreState, int>((ref, matchId) {
  final repo = ref.watch(ballEventRepositoryProvider);
  return MatchScoreNotifier(repo, matchId);
});
