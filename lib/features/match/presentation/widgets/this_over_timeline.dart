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
    final configAsync = ref.watch(matchConfigProvider(matchId));

    return ballsAsync.when(
      data: (balls) {
        final config = configAsync.value ?? {};
        final wideRun = config['wide_run'] as int? ?? 1;
        final noBallRun = config['no_ball_run'] as int? ?? 1;

        final latestOver = balls.isNotEmpty ? balls.last.overNumber : 0;
        final thisOverBalls =
            balls.where((b) => b.overNumber == latestOver).toList();

        int overRuns = 0;
        int overWickets = 0;
        for (final b in thisOverBalls) {
          int r = b.runs;
          if (b.isWide) r += wideRun;
          if (b.isNoBall) r += noBallRun;
          overRuns += r;
          if (b.isWicket) overWickets++;
        }

        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Over ${latestOver + 1}',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  if (thisOverBalls.isNotEmpty)
                    RichText(
                      text: TextSpan(
                        style: const TextStyle(fontSize: 12),
                        children: [
                          TextSpan(
                            text: '$overRuns',
                            style: const TextStyle(
                              color: Colors.white70,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const TextSpan(
                            text: ' runs',
                            style: TextStyle(color: Colors.white38),
                          ),
                          if (overWickets > 0)
                            TextSpan(
                              text:
                                  '  •  $overWickets wkt${overWickets > 1 ? "s" : ""}',
                              style: const TextStyle(
                                color: Colors.redAccent,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                        ],
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: thisOverBalls.isEmpty
                      ? [
                          Text(
                            '–  No balls yet',
                            style: TextStyle(color: Colors.white24, fontSize: 13),
                          )
                        ]
                      : thisOverBalls
                          .map((b) => BallWidget(ball: b))
                          .toList(),
                ),
              ),
            ],
          ),
        );
      },
      loading: () => const SizedBox.shrink(),
      error: (_, __) => const SizedBox.shrink(),
    );
  }
}
