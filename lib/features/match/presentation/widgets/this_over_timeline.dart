import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/utils/colors.dart';
import '../provider/ball_provider.dart';
import '../provider/match_state_provider.dart';
import 'ball_widget.dart';

class ThisOverTimeline extends ConsumerWidget {
  final int matchId;
  const ThisOverTimeline({super.key, required this.matchId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ballsAsync = ref.watch(ballsProvider(matchId));
    final matchStateAsync = ref.watch(matchStateProvider(matchId));

    return matchStateAsync.when(
      data: (state) {
        return ballsAsync.when(
          data: (balls) {
            // Simplified: show balls from the latest over in the match.
            final latestOver = balls.isNotEmpty ? balls.last.overNumber : 0;
            final thisOverBalls = balls.where((b) => b.overNumber == latestOver).toList();

            return Container(
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: const BoxDecoration(
                color: Colors.transparent,
              ),
              child: Row(
                children: [
                  Text(
                    'This Over',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: thisOverBalls.map((ball) => BallWidget(ball: ball)).toList(),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
          loading: () => const SizedBox.shrink(),
          error: (_, __) => const SizedBox.shrink(),
        );
      },
      loading: () => const SizedBox.shrink(),
      error: (_, __) => const SizedBox.shrink(),
    );
  }

}
