import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/utils/colors.dart';
import '../../domain/services/tournament_statistics_calculator.dart';
import '../providers/statistics_provider.dart';

class StatisticsPage extends ConsumerWidget {
  final int tournamentId;
  const StatisticsPage({required this.tournamentId, super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statsAsync = ref.watch(statisticsProvider(tournamentId));

    return DefaultTabController(
      length: 5,
      child: Scaffold(
        backgroundColor: AppColors.scaffoldBackground,
        appBar: AppBar(
          title: const Text('Statistics'),
          backgroundColor: const Color(0xFF2E4172),
          foregroundColor: Colors.white,
          actions: [
            IconButton(
              icon: const Icon(Icons.refresh),
              onPressed: () => ref.invalidate(statisticsProvider(tournamentId)),
            ),
          ],
          bottom: const TabBar(
            isScrollable: true,
            indicatorColor: Color(0xFFFBC02D),
            labelColor: Color(0xFFFBC02D),
            unselectedLabelColor: Colors.white54,
            tabs: [
              Tab(text: 'Records'),
              Tab(text: 'Batting'),
              Tab(text: 'Bowling'),
              Tab(text: 'Fielding'),
              Tab(text: 'Teams'),
            ],
          ),
        ),
        body: statsAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (err, _) => Center(child: Text('Error: $err', style: const TextStyle(color: Colors.redAccent))),
          data: (data) => TabBarView(
            children: [
              _RecordsTab(records: data.records),
              _DataTableTab(
                headers: const ['Player', 'Team', 'Inn', 'NO', 'R', 'HS', 'Avg', 'SR', '4s', '6s', '50', '100'],
                rows: data.batting
                    .map((r) => [
                          r.playerName,
                          r.teamName,
                          '${r.innings}',
                          '${r.notOuts}',
                          '${r.runs}',
                          '${r.highestScore}',
                          r.average.toStringAsFixed(1),
                          r.strikeRate.toStringAsFixed(1),
                          '${r.fours}',
                          '${r.sixes}',
                          '${r.fifties}',
                          '${r.hundreds}',
                        ])
                    .toList(),
                emptyMessage: 'No batting data yet — stats appear once matches are completed.',
              ),
              _DataTableTab(
                headers: const ['Player', 'Team', 'O', 'R', 'W', 'Econ', 'Avg', 'SR', 'Best', 'Mdns'],
                rows: data.bowling
                    .map((r) => [
                          r.playerName,
                          r.teamName,
                          r.oversDisplay,
                          '${r.runsConceded}',
                          '${r.wickets}',
                          r.economy.toStringAsFixed(2),
                          r.average == 0 ? '-' : r.average.toStringAsFixed(1),
                          r.strikeRate == 0 ? '-' : r.strikeRate.toStringAsFixed(1),
                          r.bestBowling,
                          '${r.maidens}',
                        ])
                    .toList(),
                emptyMessage: 'No bowling data yet — stats appear once matches are completed.',
              ),
              _DataTableTab(
                headers: const ['Player', 'Team', 'Ct', 'RO', 'St', 'Total'],
                rows: data.fielding
                    .map((r) => [r.playerName, r.teamName, '${r.catches}', '${r.runOuts}', '${r.stumpings}', '${r.dismissals}'])
                    .toList(),
                emptyMessage: 'No fielding data yet — catches/run-outs/stumpings are attributed from the fielder name recorded when a wicket falls.',
              ),
              _DataTableTab(
                headers: const ['Team', 'M', 'W', 'L', 'Win%', 'Avg', 'Avg Chase', 'HS', 'LS', 'Boundaries', 'Extras'],
                rows: data.teams
                    .map((r) => [
                          r.teamName,
                          '${r.matches}',
                          '${r.wins}',
                          '${r.losses}',
                          r.winPercentage.toStringAsFixed(0),
                          r.averageScore.toStringAsFixed(1),
                          r.chasesFaced == 0 ? '-' : r.averageChase.toStringAsFixed(1),
                          '${r.highestScore ?? '-'}',
                          '${r.lowestScore ?? '-'}',
                          '${r.boundaryCount}',
                          '${r.extrasConceded}',
                        ])
                    .toList(),
                emptyMessage: 'No completed matches yet.',
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RecordsTab extends StatelessWidget {
  final TournamentRecords records;
  const _RecordsTab({required this.records});

  @override
  Widget build(BuildContext context) {
    final entries = <(String, RecordEntry?, String)>[
      ('Highest Team Score', records.highestTeamScore, 'vs'),
      ('Lowest Team Score', records.lowestTeamScore, 'vs'),
      ('Highest Successful Chase', records.highestChase, 'chasing'),
      ('Lowest Score Defended', records.lowestDefended, 'defending vs'),
      ('Most Sixes (single innings)', records.mostSixes, 'vs'),
      ('Most Fours (single innings)', records.mostFours, 'vs'),
      ('Most Extras (single innings)', records.mostExtras, 'vs'),
      ('Most Dot Balls (single innings)', records.mostDotBalls, 'vs'),
    ];

    if (entries.every((e) => e.$2 == null)) {
      return Center(
        child: Text('No completed matches yet.', style: TextStyle(color: AppColors.textSecondary)),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: entries.length,
      itemBuilder: (context, i) {
        final (label, entry, joiner) = entries[i];
        return Card(
          margin: const EdgeInsets.only(bottom: 10),
          color: AppColors.cardBackground,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: Colors.white.withValues(alpha: 0.08))),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(label, style: TextStyle(color: AppColors.textSecondary, fontSize: 11, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 4),
                      entry == null
                          ? Text('-', style: TextStyle(color: AppColors.textTertiary))
                          : Text('${entry.teamName} $joiner ${entry.opponentName}', style: TextStyle(color: AppColors.textPrimary, fontSize: 13)),
                    ],
                  ),
                ),
                Text(
                  entry == null ? '-' : '${entry.value}',
                  style: const TextStyle(color: Color(0xFFFBC02D), fontSize: 22, fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _DataTableTab extends StatelessWidget {
  final List<String> headers;
  final List<List<String>> rows;
  final String emptyMessage;
  const _DataTableTab({required this.headers, required this.rows, required this.emptyMessage});

  @override
  Widget build(BuildContext context) {
    if (rows.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(emptyMessage, style: TextStyle(color: AppColors.textSecondary), textAlign: TextAlign.center),
        ),
      );
    }

    final headerStyle = TextStyle(color: AppColors.textSecondary, fontSize: 11, fontWeight: FontWeight.bold);
    final cellStyle = TextStyle(color: AppColors.textPrimary, fontSize: 13);

    TableRow buildRow(List<String> cells, {bool isHeader = false}) {
      return TableRow(
        children: cells.asMap().entries.map((entry) {
          final isFirstCol = entry.key == 0;
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
            child: Text(
              entry.value,
              style: isHeader ? headerStyle : cellStyle,
              textAlign: isFirstCol ? TextAlign.left : TextAlign.center,
            ),
          );
        }).toList(),
      );
    }

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.all(12),
      child: SingleChildScrollView(
        child: Container(
          decoration: BoxDecoration(
            color: AppColors.cardBackground,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
          ),
          child: Table(
            defaultColumnWidth: const IntrinsicColumnWidth(),
            border: TableBorder(horizontalInside: BorderSide(color: Colors.white.withValues(alpha: 0.06))),
            children: [
              buildRow(headers, isHeader: true),
              for (final row in rows) buildRow(row),
            ],
          ),
        ),
      ),
    );
  }
}
