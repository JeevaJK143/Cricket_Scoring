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
        final int overC = state.totalBalls ~/ 6;
        final int ballC = state.totalBalls % 6;
        final String overStr = '$overC.$ballC overs';

        final double crr = state.totalBalls > 0
            ? (state.totalRuns / state.totalBalls) * 6
            : 0.0;

        final bool isInnings2 = state.currentInnings == 2 && state.target != null;
        final int oversLimit = state.matchConfig['overs'] as int? ?? 20;

        // 2nd innings data
        int runsNeeded = 0;
        int ballsRemaining = 0;
        double rrr = 0.0;

        if (isInnings2) {
          runsNeeded = state.target! - state.totalRuns;
          if (runsNeeded < 0) runsNeeded = 0;
          ballsRemaining = (oversLimit * 6) - state.totalBalls;
          if (ballsRemaining < 0) ballsRemaining = 0;
          if (ballsRemaining > 0) rrr = (runsNeeded / ballsRemaining) * 6;
        }

        // 1st innings summary strings
        final int inn1Overs = state.firstInningsBalls ~/ 6;
        final int inn1Balls = state.firstInningsBalls % 6;
        final String inn1OversStr = '$inn1Overs.$inn1Balls';

        return Container(
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.cardBackground,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1st innings summary bar (2nd innings only)
              if (isInnings2) ...[
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.06),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.info_outline, size: 13, color: Colors.white38),
                      const SizedBox(width: 6),
                      Text(
                        '1st Inn: ${state.firstInningsRuns}/${state.firstInningsWickets}'
                        '  ($inn1OversStr ov)  •  Target: ${state.target}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.white54,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
              ],

              // Main score row
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              '${state.totalRuns}/${state.totalWickets}',
                              style: TextStyle(
                                fontSize: 36,
                                fontWeight: FontWeight.bold,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Padding(
                              padding: const EdgeInsets.only(bottom: 5),
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: Colors.white10,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  overStr,
                                  style: const TextStyle(fontSize: 13, color: Colors.white60),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        if (isInnings2)
                          RichText(
                            text: TextSpan(
                              style: const TextStyle(fontSize: 14, color: Colors.orangeAccent),
                              children: [
                                TextSpan(
                                  text: 'Need $runsNeeded runs',
                                  style: const TextStyle(fontWeight: FontWeight.bold),
                                ),
                                TextSpan(
                                  text: '  in $ballsRemaining balls',
                                  style: const TextStyle(color: Colors.white54, fontWeight: FontWeight.normal),
                                ),
                              ],
                            ),
                          )
                        else
                          Text(
                            '${state.matchConfig['host_team'] ?? 'Host'} vs ${state.matchConfig['visitor_team'] ?? 'Visitor'}  •  1st Innings',
                            style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
                          ),
                      ],
                    ),
                  ),

                  // Rate panel
                  Column(
                    children: [
                      _rateBox('CRR', crr.toStringAsFixed(2), Colors.white70),
                      if (isInnings2) ...[
                        const SizedBox(height: 8),
                        _rateBox(
                          'RRR',
                          rrr.toStringAsFixed(2),
                          rrr > crr + 2 ? Colors.redAccent : Colors.greenAccent,
                        ),
                      ],
                    ],
                  ),
                ],
              ),

              // Last wicket row
              if (state.lastWicket != null) ...[
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Icon(Icons.sports_cricket, size: 12, color: Colors.white24),
                    const SizedBox(width: 5),
                    Text(
                      'Last wkt: ',
                      style: const TextStyle(color: Colors.white30, fontSize: 11),
                    ),
                    Expanded(
                      child: Text(
                        '${state.lastWicket!['player']}  ${state.lastWicket!['playerRuns']}  '
                        '(${state.lastWicket!['over']} ov)  •  '
                        '${state.lastWicket!['score']}/${state.lastWicket!['n']}',
                        style: const TextStyle(color: Colors.white54, fontSize: 11),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        );
      },
      loading: () => const SizedBox(height: 100, child: Center(child: CircularProgressIndicator())),
      error: (err, stack) => Center(child: Text('Error: $err')),
    );
  }

  Widget _rateBox(String label, String value, Color valueColor) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.white12),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        children: [
          Text(label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.white38)),
          const SizedBox(height: 2),
          Text(value, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: valueColor)),
        ],
      ),
    );
  }
}
