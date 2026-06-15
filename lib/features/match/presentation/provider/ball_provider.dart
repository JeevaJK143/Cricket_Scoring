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

      for (int i = 0; i < balls.length; i++) {
        final ball = balls[i];

        widgets.add(BallWidget(ball: ball));

        /// valid ball count
        if (!ball.isWide && !ball.isNoBall) {
          validBallCount++;
        }

        /// over divider
        if (validBallCount == 6 && i != balls.length - 1) {
          over++;

          widgets.add(
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 6),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    height: 36,
                    alignment: Alignment.center,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          "$over",
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Container(color: Colors.grey, width: 1.5, height: 20),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );

          validBallCount = 0;
        }
      }

      return widgets;
    },

    loading:
        () => [const SizedBox(width: 40, child: CircularProgressIndicator())],

    error: (e, _) => [Text("Error: $e")],
  );
});

