import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/utils/colors.dart';
import '../provider/match_state_provider.dart';
import '../provider/current_players_provider.dart';

class PlayerStatsCard extends ConsumerWidget {
  final int matchId;
  const PlayerStatsCard({super.key, required this.matchId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final matchStateAsync = ref.watch(matchStateProvider(matchId));

    return matchStateAsync.when(
      data: (state) {
        final players = ref.watch(currentPlayersProvider);
        final b1 = players.batsman1;
        final b2 = players.batsman2;

        final emptyBat = {'runs': 0, 'balls': 0, 'fours': 0, 'sixes': 0};
        final emptyBowl = {'overs': 0, 'ballsInOver': 0, 'maidens': 0, 'runs': 0, 'wickets': 0};
        final b1Stats = (b1.id != null ? state.batsmanStats[b1.id] : null) ?? emptyBat;
        final b2Stats = (b2.id != null ? state.batsmanStats[b2.id] : null) ?? emptyBat;
        final bowlerStats = (state.currentBowler.id != null ? state.bowlerStats[state.currentBowler.id] : null) ?? emptyBowl;

        double b1Sr = b1Stats['balls'] > 0 ? (b1Stats['runs'] / b1Stats['balls']) * 100 : 0.0;
        double b2Sr = b2Stats['balls'] > 0 ? (b2Stats['runs'] / b2Stats['balls']) * 100 : 0.0;

        double oversF = bowlerStats['overs'] + (bowlerStats['ballsInOver'] / 6);
        double eco = oversF > 0 ? bowlerStats['runs'] / oversF : 0.0;

        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Batsman Header
              _buildSectionHeader(Icons.edit, 'Batsman'),
              const SizedBox(height: 12),
              
              // Batsman Cards
              Row(
                children: [
                  Expanded(
                    child: _buildBatsmanCard(
                      b1.name,
                      b1Stats['runs'].toString(),
                      b1Stats['balls'].toString(),
                      b1Sr.toStringAsFixed(1),
                      b1Stats['fours'].toString(),
                      b1Stats['sixes'].toString(),
                      players.isStriker1,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildBatsmanCard(
                      b2.name,
                      b2Stats['runs'].toString(),
                      b2Stats['balls'].toString(),
                      b2Sr.toStringAsFixed(1),
                      b2Stats['fours'].toString(),
                      b2Stats['sixes'].toString(),
                      !players.isStriker1,
                    ),
                  ),
                ],
              ),
              
              const SizedBox(height: 8),

              // Partnership bar
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.04),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.people_alt_outlined, size: 13, color: Colors.white24),
                    const SizedBox(width: 6),
                    Text(
                      'Partnership  ${state.currentPartnership['runs']}',
                      style: const TextStyle(
                        color: Colors.white54,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      '  (${state.currentPartnership['balls']} balls)',
                      style: const TextStyle(color: Colors.white30, fontSize: 12),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // Bowler Header
              _buildSectionHeader(Icons.sports_baseball, 'Bowler'),
              const SizedBox(height: 12),
              
              // Bowler Bar
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.cardBackground,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 20,
                      backgroundColor: Colors.brown.shade400,
                      child: Text(
                        state.currentBowler.name[0].toUpperCase(),
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            state.currentBowler.name,
                            style: TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 14,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${bowlerStats['overs']}.${bowlerStats['ballsInOver']} - ${bowlerStats['maidens']} - ${bowlerStats['runs']} - ${bowlerStats['wickets']}',
                            style: TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white10,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        'ECO ${eco.toStringAsFixed(1)}',
                        style: const TextStyle(
                          color: Colors.white60,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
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

  Widget _buildSectionHeader(IconData icon, String title) {
    return Row(
      children: [
        Icon(icon, size: 18, color: Colors.white70),
        const SizedBox(width: 8),
        Text(
          title,
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  Widget _buildBatsmanCard(String name, String runs, String balls, String sr, String fours, String sixes, bool isStriker) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(16),
        border: isStriker ? Border.all(color: Colors.green.withValues(alpha: 0.5), width: 2) : null,
        boxShadow: isStriker ? [
          BoxShadow(
            color: Colors.green.withValues(alpha: 0.1),
            blurRadius: 8,
            spreadRadius: 1,
          )
        ] : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 14,
                backgroundColor: isStriker ? Colors.green.shade800 : Colors.blue.shade800,
                child: Text(
                  name[0].toUpperCase(),
                  style: const TextStyle(fontSize: 10, color: Colors.white, fontWeight: FontWeight.bold),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: RichText(
                  overflow: TextOverflow.ellipsis,
                  text: TextSpan(
                    text: name,
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                    children: [
                      if (isStriker)
                        const TextSpan(
                          text: ' *',
                          style: TextStyle(
                            color: Colors.green,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                    ],
                  ),
                ),
              )
            ],
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                runs,
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(width: 4),
              Text(
                '($balls)',
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 14,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 4,
            runSpacing: 4,
            children: [
              _buildStatChip('SR $sr'),
              _buildStatChip('$fours × 4'),
              _buildStatChip('$sixes × 6'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatChip(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: Colors.white38,
          fontSize: 10,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}
