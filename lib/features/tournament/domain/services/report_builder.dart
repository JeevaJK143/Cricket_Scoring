import '../../data/models/tournament_model.dart';
import '../../data/models/team_model.dart';
import '../../data/models/fixture_model.dart';
import 'points_table_calculator.dart';
import 'tournament_statistics_calculator.dart';
import 'awards_calculator.dart';
import 'match_stats_extractor.dart';

/// A single named table within a report — every report type (however
/// different its content) reduces to one or more of these, which keeps the
/// in-app viewer and every exporter (PDF/Excel/CSV) generic instead of
/// needing bespoke code per report type.
class ReportSection {
  final String title;
  final List<String> headers;
  final List<List<String>> rows;
  const ReportSection({required this.title, required this.headers, required this.rows});
}

class ReportDocument {
  final String title;
  final String? subtitle;
  final List<ReportSection> sections;
  const ReportDocument({required this.title, this.subtitle, required this.sections});
}

class ReportBuilder {
  static ReportDocument pointsTableReport(Tournament tournament, List<PointsTableRow> rows) {
    return ReportDocument(
      title: '${tournament.name} — Points Table',
      subtitle: tournament.season,
      sections: [
        ReportSection(
          title: 'Standings',
          headers: const ['#', 'Team', 'P', 'W', 'L', 'T', 'NR', 'Pts', 'NRR'],
          rows: [
            for (int i = 0; i < rows.length; i++)
              [
                '${i + 1}',
                rows[i].teamName,
                '${rows[i].played}',
                '${rows[i].won}',
                '${rows[i].lost}',
                '${rows[i].tied}',
                '${rows[i].noResult}',
                '${rows[i].points}',
                rows[i].netRunRate.toStringAsFixed(3),
              ],
          ],
        ),
      ],
    );
  }

  static ReportDocument battingReport(Tournament tournament, List<PlayerBattingRow> rows) {
    return ReportDocument(
      title: '${tournament.name} — Batting Report',
      subtitle: tournament.season,
      sections: [
        ReportSection(
          title: 'Batting',
          headers: const ['Player', 'Team', 'Inn', 'NO', 'R', 'HS', 'Avg', 'SR', '4s', '6s', '50', '100'],
          rows: rows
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
        ),
      ],
    );
  }

  static ReportDocument bowlingReport(Tournament tournament, List<PlayerBowlingRow> rows) {
    return ReportDocument(
      title: '${tournament.name} — Bowling Report',
      subtitle: tournament.season,
      sections: [
        ReportSection(
          title: 'Bowling',
          headers: const ['Player', 'Team', 'O', 'R', 'W', 'Econ', 'Avg', 'SR', 'Best', 'Mdns'],
          rows: rows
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
        ),
      ],
    );
  }

  static ReportDocument awardsReport(Tournament tournament, TournamentAwards awards) {
    List<String> row(String award, AwardWinner? w) => [award, w == null ? '-' : '${w.playerName} (${w.teamName})', w?.detail ?? '-'];
    return ReportDocument(
      title: '${tournament.name} — Awards',
      subtitle: tournament.season,
      sections: [
        ReportSection(
          title: 'Awards',
          headers: const ['Award', 'Winner', 'Detail'],
          rows: [
            row('Orange Cap', awards.orangeCap),
            row('Purple Cap', awards.purpleCap),
            row('Best Batter', awards.bestBatter),
            row('Best Bowler', awards.bestBowler),
            row('Best Fielder', awards.bestFielder),
            row('Best All Rounder', awards.bestAllRounder),
            row('Most Valuable Player', awards.mostValuablePlayer),
            row('Player of the Tournament', awards.playerOfTheTournament),
            ['Emerging Player', 'Not available', awards.emergingPlayerUnavailableReason ?? ''],
            ['Fair Play Team', 'Not available', awards.fairPlayTeamUnavailableReason ?? ''],
          ],
        ),
      ],
    );
  }

  static ReportDocument tournamentReport({
    required Tournament tournament,
    required List<Team> teams,
    required List<Fixture> fixtures,
    required TournamentStatisticsData stats,
    required List<PointsTableRow> pointsTable,
  }) {
    final completedFixtures = fixtures.where((f) => f.status == 'Completed').length;
    final topScorer = stats.batting.isNotEmpty ? stats.batting.first : null;
    final topWicketTaker = stats.bowling.isNotEmpty ? stats.bowling.first : null;
    final leader = pointsTable.isNotEmpty ? pointsTable.first : null;

    return ReportDocument(
      title: '${tournament.name} — Tournament Report',
      subtitle: tournament.season,
      sections: [
        ReportSection(
          title: 'Overview',
          headers: const ['Metric', 'Value'],
          rows: [
            ['Location', tournament.location ?? '-'],
            ['Format', '${tournament.overs} overs, ${tournament.playersPerSide} a side'],
            ['Status', tournament.status],
            ['Teams', '${teams.length}'],
            ['Fixtures', '${fixtures.length} ($completedFixtures completed)'],
            ['Points Table Leader', leader == null ? '-' : '${leader.teamName} (${leader.points} pts)'],
            ['Top Run Scorer', topScorer == null ? '-' : '${topScorer.playerName} (${topScorer.runs} runs)'],
            ['Top Wicket Taker', topWicketTaker == null ? '-' : '${topWicketTaker.playerName} (${topWicketTaker.wickets} wickets)'],
          ],
        ),
        pointsTableReport(tournament, pointsTable).sections.first,
      ],
    );
  }

  static ReportDocument matchReport({
    required Fixture fixture,
    required MatchStatsBreakdown breakdown,
    required Map<int, String> teamNames,
    required Map<int, String> playerNames,
    required Map<int, int> playerTeamMap,
  }) {
    final team1Id = breakdown.inn1.teamId;
    final inn1Name = teamNames[team1Id] ?? 'Team A';
    final inn2 = breakdown.inn2;
    final team2Id = inn2?.teamId;
    final inn2Name = team2Id != null ? (teamNames[team2Id] ?? 'Team B') : null;

    String resultLine() {
      if (!breakdown.result.isComplete) return 'In progress / incomplete';
      if (breakdown.result.isTie) return 'Match Tied';
      final winnerId = breakdown.result.winnerTeamId;
      final winnerName = winnerId == team1Id ? inn1Name : inn2Name;
      return '$winnerName won';
    }

    List<List<String>> battingRowsFor(int teamId) => breakdown.batting.entries
        .where((e) => e.value.balls > 0 && playerTeamMap[e.key] == teamId)
        .map((e) => [
              playerNames[e.key] ?? 'Player',
              '${e.value.runs}${e.value.isOut ? '' : '*'}',
              '${e.value.balls}',
              '${e.value.fours}',
              '${e.value.sixes}',
              e.value.balls == 0 ? '-' : (e.value.runs / e.value.balls * 100).toStringAsFixed(1),
            ])
        .toList();

    // A bowler's own team id tells you which innings they bowled (the other
    // team's), so grouping by the bowler's team correctly separates the two
    // bowling attacks without needing per-innings bowler tracking.
    List<List<String>> bowlingRowsFor(int teamId) => breakdown.bowling.entries
        .where((e) => e.value.legalBalls > 0 && playerTeamMap[e.key] == teamId)
        .map((e) => [
              playerNames[e.key] ?? 'Player',
              '${e.value.legalBalls ~/ 6}.${e.value.legalBalls % 6}',
              '${e.value.runsConceded}',
              '${e.value.wickets}',
              e.value.legalBalls == 0 ? '-' : (e.value.runsConceded / (e.value.legalBalls / 6)).toStringAsFixed(2),
              '${e.value.maidens}',
            ])
        .toList();

    const battingHeaders = ['Player', 'Runs', 'Balls', '4s', '6s', 'SR'];
    const bowlingHeaders = ['Player', 'Overs', 'Runs', 'Wickets', 'Econ', 'Maidens'];

    return ReportDocument(
      title: '$inn1Name vs ${inn2Name ?? 'TBD'}',
      subtitle: fixture.round,
      sections: [
        ReportSection(
          title: 'Result',
          headers: const ['Team', 'Score'],
          rows: [
            [inn1Name, '${breakdown.inn1.runs}/${breakdown.inn1.wickets} (${breakdown.inn1.legalBalls ~/ 6}.${breakdown.inn1.legalBalls % 6} ov)'],
            if (inn2 != null) [inn2Name!, '${inn2.runs}/${inn2.wickets} (${inn2.legalBalls ~/ 6}.${inn2.legalBalls % 6} ov)'],
            ['Result', resultLine()],
          ],
        ),
        ReportSection(title: '$inn1Name Batting', headers: battingHeaders, rows: battingRowsFor(team1Id)),
        if (team2Id != null) ReportSection(title: '$inn2Name Batting', headers: battingHeaders, rows: battingRowsFor(team2Id)),
        ReportSection(title: '$inn1Name Bowling', headers: bowlingHeaders, rows: bowlingRowsFor(team1Id)),
        if (team2Id != null) ReportSection(title: '$inn2Name Bowling', headers: bowlingHeaders, rows: bowlingRowsFor(team2Id)),
      ],
    );
  }
}
