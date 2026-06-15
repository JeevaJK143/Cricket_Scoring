import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/utils/colors.dart';
import '../provider/match_state_provider.dart';

class MatchHeaderCard extends ConsumerWidget {
  final int matchId;

  const MatchHeaderCard({super.key, required this.matchId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final matchStateAsync = ref.watch(matchStateProvider(matchId));

    return matchStateAsync.when(
      data: (state) {
        int overC = state.totalBalls ~/ 6;
        int ballC = state.totalBalls % 6;
        String overStr = "$overC.$ballC overs";

        double crr = 0.0;
        if (state.totalBalls > 0) {
          crr = (state.totalRuns / state.totalBalls) * 6;
        }

        String host = state.matchConfig['host_team'] ?? "A";
        String visitor = state.matchConfig['visitor_team'] ?? "B";
        String detailsTxt = '$host vs $visitor • ${state.currentInnings == 1 ? "1st" : "2nd"} Inning';
        
        if (state.currentInnings == 2 && state.target != null) {
           int runsNeeded = state.target! - state.totalRuns;
           int ballsRemaining = (state.matchConfig['overs'] * 6) - state.totalBalls;
           if (runsNeeded < 0) runsNeeded = 0;
           detailsTxt = "Need $runsNeeded runs in $ballsRemaining balls";
        }

        return Container(
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppColors.cardBackground,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          '${state.totalRuns}/${state.totalWickets}',
                          style: TextStyle(
                            fontSize: 36,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.white10,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            overStr,
                            style: const TextStyle(
                              fontSize: 14,
                              color: Colors.white60,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      detailsTxt,
                      style: TextStyle(
                        fontSize: 14,
                        color: state.currentInnings == 2 ? Colors.orangeAccent : AppColors.textSecondary,
                        fontWeight: state.currentInnings == 2 ? FontWeight.bold : FontWeight.normal,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.white24),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  children: [
                    const Text(
                      'CRR',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Colors.white38,
                      ),
                    ),
                    Text(
                      crr.toStringAsFixed(1),
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.orangeAccent.withValues(alpha: 0.8),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, stack) => Center(child: Text('Error: $err')),
    );
  }
}
