import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/services/awards_calculator.dart';
import 'statistics_provider.dart';

final awardsProvider = FutureProvider.family<TournamentAwards, int>((ref, tournamentId) async {
  final stats = await ref.watch(statisticsProvider(tournamentId).future);
  return AwardsCalculator.compute(stats);
});
