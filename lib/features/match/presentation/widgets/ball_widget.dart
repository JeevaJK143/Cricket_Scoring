import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/utils/colors.dart';
import '../../data/models/ball_model.dart';
import '../provider/match_state_provider.dart';

class BallWidget extends ConsumerWidget {
  final Ball ball;

  const BallWidget({super.key, required this.ball});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final configAsync = ref.watch(matchConfigProvider(ball.matchId));
    final config = configAsync.value ?? {};
    
    String text = ball.runs.toString();
    List<Color> gradient = AppColors.ball123;
    String? subscript;

    if (ball.isWicket) {
      text = 'W';
      gradient = AppColors.ballWicket;
      if (ball.wicketType == "run_out" && ball.runs > 0) {
        subscript = '${ball.runs}';
      }
    } else if (ball.isWide || ball.isNoBall) {
      text = ball.isWide ? 'WD' : 'NB';
      gradient = AppColors.ballExtra;
      
      int baseRun = 1;
      if (ball.isWide) baseRun = config['wide_run'] as int? ?? 1;
      if (ball.isNoBall) baseRun = config['no_ball_run'] as int? ?? 1;
      
      int totalExtras = ball.runs + baseRun;
      if (totalExtras > 1) subscript = '$totalExtras';
    } else if (ball.isBye || ball.isLegBye) {
      text = ball.isBye ? 'B' : 'LB';
      gradient = AppColors.ballBye;
      if (ball.runs > 0) subscript = '${ball.runs}';
    } else if (ball.runs == 4) {
      gradient = AppColors.ball4;
    } else if (ball.runs == 6) {
      gradient = AppColors.ball6;
    } else if (ball.runs == 0) {
      gradient = AppColors.ball0;
      text = '0';
    }

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 4),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: gradient,
              ),
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: gradient.last.withValues(alpha: 0.3),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Text(
              (subscript != null && subscript != "") ? "$text$subscript" : text,
              style: TextStyle(
                color: text == '0' ? Colors.white38 : Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: text.length > 2 ? 12 : 14,
              ),
            ),
          ),
         /* if (subscript != null)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                subscript,
                style: const TextStyle(
                  fontSize: 11,
                  color: Colors.white54,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),*/
        ],
      ),
    );
  }
}
