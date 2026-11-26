import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/utils/colors.dart';
import '../../domain/services/awards_calculator.dart';
import '../providers/awards_provider.dart';

class AwardsPage extends ConsumerWidget {
  final int tournamentId;
  const AwardsPage({required this.tournamentId, super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final awardsAsync = ref.watch(awardsProvider(tournamentId));

    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      appBar: AppBar(
        title: const Text('Awards'),
        backgroundColor: const Color(0xFF2E4172),
        foregroundColor: Colors.white,
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: () => ref.invalidate(awardsProvider(tournamentId))),
        ],
      ),
      body: awardsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(child: Text('Error: $err', style: const TextStyle(color: Colors.redAccent))),
        data: (awards) {
          final cards = <Widget>[
            _awardCard('🟠', 'Orange Cap', 'Most runs in the tournament', awards.orangeCap),
            _awardCard('🟣', 'Purple Cap', 'Most wickets in the tournament', awards.purpleCap),
            _awardCard('🏏', 'Best Batter', 'Best batting average (min $minInningsNote innings)', awards.bestBatter),
            _awardCard('🎯', 'Best Bowler', 'Best bowling average (min $minWicketsNote wickets)', awards.bestBowler),
            _awardCard('🧤', 'Best Fielder', 'Most catches, run-outs & stumpings', awards.bestFielder),
            _awardCard('⭐', 'Best All Rounder', 'Best combined bat+ball contribution', awards.bestAllRounder),
            _awardCard('🏆', 'Most Valuable Player', 'Best overall contribution', awards.mostValuablePlayer),
            _awardCard('👑', 'Player of the Tournament', 'Best overall contribution', awards.playerOfTheTournament),
            _unavailableCard('🌱', 'Emerging Player', awards.emergingPlayerUnavailableReason),
            _unavailableCard('🤝', 'Fair Play Team', awards.fairPlayTeamUnavailableReason),
          ];
          return ListView(padding: const EdgeInsets.all(16), children: cards);
        },
      ),
    );
  }

  static const minInningsNote = AwardsCalculator.minInningsForBestBatter;
  static const minWicketsNote = AwardsCalculator.minWicketsForBestBowler;

  Widget _awardCard(String emoji, String title, String subtitle, AwardWinner? winner) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      color: AppColors.cardBackground,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: Colors.white.withValues(alpha: 0.08))),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Text(emoji, style: const TextStyle(fontSize: 28)),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: TextStyle(color: AppColors.textSecondary, fontSize: 11, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 2),
                  Text(subtitle, style: TextStyle(color: AppColors.textTertiary, fontSize: 10)),
                  const SizedBox(height: 6),
                  winner == null
                      ? Text('No qualifying data yet', style: TextStyle(color: AppColors.textTertiary, fontSize: 13))
                      : Text('${winner.playerName} (${winner.teamName})', style: TextStyle(color: AppColors.textPrimary, fontSize: 15, fontWeight: FontWeight.bold)),
                  if (winner != null) Text(winner.detail, style: const TextStyle(color: Color(0xFFFBC02D), fontSize: 12)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _unavailableCard(String emoji, String title, String? reason) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      color: AppColors.cardBackground.withValues(alpha: 0.5),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: Colors.white.withValues(alpha: 0.05))),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Opacity(opacity: 0.4, child: Text(emoji, style: const TextStyle(fontSize: 28))),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: TextStyle(color: AppColors.textTertiary, fontSize: 11, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Text(reason ?? 'Not available', style: TextStyle(color: AppColors.textTertiary, fontSize: 12)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
