import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/utils/colors.dart';
import '../../domain/services/points_table_calculator.dart';
import '../providers/points_table_provider.dart';

class PointsTablePage extends ConsumerWidget {
  final int tournamentId;
  const PointsTablePage({required this.tournamentId, super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tableAsync = ref.watch(pointsTableProvider(tournamentId));

    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      appBar: AppBar(
        title: const Text('Points Table'),
        backgroundColor: const Color(0xFF2E4172),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => ref.invalidate(pointsTableProvider(tournamentId)),
          ),
        ],
      ),
      body: tableAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(child: Text('Error: $err', style: const TextStyle(color: Colors.redAccent))),
        data: (rows) {
          if (rows.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.leaderboard, size: 64, color: AppColors.textTertiary),
                  const SizedBox(height: 12),
                  Text('No Teams Yet', style: TextStyle(color: AppColors.textSecondary, fontSize: 16, fontWeight: FontWeight.bold)),
                ],
              ),
            );
          }

          final anyPlayed = rows.any((r) => r.played > 0);

          return Column(
            children: [
              if (!anyPlayed)
                Container(
                  width: double.infinity,
                  color: const Color(0xFF2E4172),
                  padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
                  child: const Text(
                    'No completed matches yet — standings will update as fixtures are played.',
                    style: TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                ),
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: SingleChildScrollView(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: _buildTable(rows),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildTable(List<PointsTableRow> rows) {
    final headerStyle = TextStyle(color: AppColors.textSecondary, fontSize: 11, fontWeight: FontWeight.bold);
    final cellStyle = TextStyle(color: AppColors.textPrimary, fontSize: 13, fontWeight: FontWeight.w600);

    TableRow buildRow(List<Widget> cells, {Color? background}) {
      return TableRow(
        decoration: background != null ? BoxDecoration(color: background) : null,
        children: cells.map((c) => Padding(padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 10), child: c)).toList(),
      );
    }

    Widget cell(String text, {TextStyle? style, TextAlign align = TextAlign.center}) =>
        Text(text, style: style ?? cellStyle, textAlign: align);

    return Container(
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      child: Table(
        defaultColumnWidth: const IntrinsicColumnWidth(),
        border: TableBorder(
          horizontalInside: BorderSide(color: Colors.white.withValues(alpha: 0.06)),
        ),
        children: [
          buildRow([
            cell('#', style: headerStyle),
            cell('Team', style: headerStyle, align: TextAlign.left),
            cell('P', style: headerStyle),
            cell('W', style: headerStyle),
            cell('L', style: headerStyle),
            cell('T', style: headerStyle),
            cell('NR', style: headerStyle),
            cell('Pts', style: headerStyle),
            cell('NRR', style: headerStyle),
          ]),
          for (int i = 0; i < rows.length; i++)
            buildRow(
              [
                cell('${i + 1}'),
                cell(rows[i].teamName, align: TextAlign.left),
                cell('${rows[i].played}'),
                cell('${rows[i].won}'),
                cell('${rows[i].lost}'),
                cell('${rows[i].tied}'),
                cell('${rows[i].noResult}'),
                cell('${rows[i].points}', style: const TextStyle(color: Color(0xFFFBC02D), fontSize: 13, fontWeight: FontWeight.bold)),
                cell(rows[i].netRunRate.toStringAsFixed(3)),
              ],
              background: i < 4 ? Colors.greenAccent.withValues(alpha: 0.04) : null,
            ),
        ],
      ),
    );
  }
}
