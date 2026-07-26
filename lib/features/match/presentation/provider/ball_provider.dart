import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/models/ball_model.dart';
import '../../../../core/database/db_balls.dart';
import '../widgets/ball_widget.dart';

/// 1. LOAD BALLS
final ballsProvider = FutureProvider.family<List<Ball>, int>((
  ref,
  matchId,
) async {
  return await DBBalls.instance.getBallsByMatch(matchId);
});

/// 2. TIMELINE PROVIDER (BALL + DIVIDER)
final ballTimelineProvider = Provider.family<List<Widget>, int>((ref, matchId) {
  final ballsAsync = ref.watch(ballsProvider(matchId));

  return ballsAsync.when(
    data: (balls) {
      List<Widget> widgets = [];
      int validBallCount = 0;
      int over = 0;
      int overRunTotal = 0;

      for (int i = 0; i < balls.length; i++) {
        final ball = balls[i];

        widgets.add(BallWidget(ball: ball));

        // Accumulate raw runs for over total (no config access here, so no extras penalty)
        overRunTotal += ball.runs;

        if (!ball.isWide && !ball.isNoBall) {
          validBallCount++;
        }

        if (validBallCount == 6 && i != balls.length - 1) {
          over++;
          final runLabel = overRunTotal;

          widgets.add(
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 4),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    height: 36,
                    alignment: Alignment.center,
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              '$over',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                                fontSize: 12,
                              ),
                            ),
                            Text(
                              '$runLabel',
                              style: const TextStyle(
                                color: Colors.white38,
                                fontSize: 10,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(width: 6),
                        Container(color: Colors.grey, width: 1.5, height: 20),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );

          validBallCount = 0;
          overRunTotal = 0;
        }
      }

      return widgets;
    },

    loading: () => [const SizedBox(width: 40, child: CircularProgressIndicator())],
    error: (e, _) => [Text("Error: $e")],
  );
});

