import '../../data/models/team_model.dart';
import '../../data/models/player_model.dart';
import 'match_stats_extractor.dart';

class RecordEntry {
  final String teamName;
  final String opponentName;
  final int value;
  const RecordEntry({required this.teamName, required this.opponentName, required this.value});
}

class TournamentRecords {
  RecordEntry? highestTeamScore;
  RecordEntry? lowestTeamScore;
  RecordEntry? highestChase;
  RecordEntry? lowestDefended;
  RecordEntry? mostSixes;
  RecordEntry? mostFours;
  RecordEntry? mostExtras;
  RecordEntry? mostDotBalls;
}

class PlayerBattingRow {
  final int playerId;
  final String playerName;
  final String teamName;
  int innings = 0;
  int notOuts = 0;
  int runs = 0;
  int balls = 0;
  int fours = 0;
  int sixes = 0;
  int fifties = 0;
  int hundreds = 0;
  int highestScore = 0;

  PlayerBattingRow({required this.playerId, required this.playerName, required this.teamName});

  double get average {
    final dismissals = innings - notOuts;
    return dismissals <= 0 ? runs.toDouble() : runs / dismissals;
  }

  double get strikeRate => balls == 0 ? 0 : runs / balls * 100;
}

class PlayerBowlingRow {
  final int playerId;
  final String playerName;
  final String teamName;
  int innings = 0;
  int legalBalls = 0;
  int runsConceded = 0;
  int wickets = 0;
  int maidens = 0;
  int dotBalls = 0;
  int _bestWickets = -1;
  int _bestRuns = 0;

  PlayerBowlingRow({required this.playerId, required this.playerName, required this.teamName});

  void considerBestBowling(int matchWickets, int matchRuns) {
    if (matchWickets > _bestWickets || (matchWickets == _bestWickets && matchRuns < _bestRuns)) {
      _bestWickets = matchWickets;
      _bestRuns = matchRuns;
    }
  }

  String get bestBowling => _bestWickets < 0 ? '-' : '$_bestWickets/$_bestRuns';
  String get oversDisplay => '${legalBalls ~/ 6}.${legalBalls % 6}';
  double get economy => legalBalls == 0 ? 0 : runsConceded / (legalBalls / 6);
  double get average => wickets == 0 ? 0 : runsConceded / wickets;
  double get strikeRate => wickets == 0 ? 0 : legalBalls / wickets;
}

class PlayerFieldingRow {
  final int playerId;
  final String playerName;
  final String teamName;
  int catches = 0;
  int runOuts = 0;
  int stumpings = 0;

  PlayerFieldingRow({required this.playerId, required this.playerName, required this.teamName});

  int get dismissals => catches + runOuts + stumpings;
}

class TeamStatsRow {
  final int teamId;
  final String teamName;
  int matches = 0;
  int wins = 0;
  int losses = 0;
  int inningsBatted = 0;
  int totalRunsScored = 0;
  int chasesFaced = 0;
  int totalChaseRuns = 0;
  int? highestScore;
  int? lowestScore;
  int boundaryCount = 0;
  int extrasConceded = 0;

  TeamStatsRow({required this.teamId, required this.teamName});

  double get winPercentage => matches == 0 ? 0 : wins / matches * 100;
  double get averageScore => inningsBatted == 0 ? 0 : totalRunsScored / inningsBatted;
  double get averageChase => chasesFaced == 0 ? 0 : totalChaseRuns / chasesFaced;
}

class TournamentStatisticsData {
  final TournamentRecords records;
  final List<PlayerBattingRow> batting;
  final List<PlayerBowlingRow> bowling;
  final List<PlayerFieldingRow> fielding;
  final List<TeamStatsRow> teams;

  const TournamentStatisticsData({
    required this.records,
    required this.batting,
    required this.bowling,
    required this.fielding,
    required this.teams,
  });
}

class TournamentStatisticsCalculator {
  static TournamentStatisticsData compute({
    required List<Team> teams,
    required List<Player> players,
    required List<MatchStatsBreakdown> breakdowns,
  }) {
    final teamNames = {for (final t in teams) if (t.id != null) t.id!: t.name};
    final playerNames = {for (final p in players) if (p.id != null) p.id!: p.name};
    final playerTeamNames = {for (final p in players) if (p.id != null) p.id!: (teamNames[p.teamId] ?? 'Unknown')};

    final records = TournamentRecords();
    final battingRows = <int, PlayerBattingRow>{};
    final bowlingRows = <int, PlayerBowlingRow>{};
    final fieldingRows = <int, PlayerFieldingRow>{};
    final teamRows = {for (final t in teams) if (t.id != null) t.id!: TeamStatsRow(teamId: t.id!, teamName: t.name)};

    void considerRecord(void Function(RecordEntry) setIfBetter, RecordEntry candidate, bool Function(int a, int b) better, RecordEntry? current) {
      if (current == null || better(candidate.value, current.value)) setIfBetter(candidate);
    }

    for (final b in breakdowns) {
      if (!b.result.isComplete) continue;

      final inn1Name = teamNames[b.inn1.teamId] ?? 'Team A';
      final inn2 = b.inn2!;
      final inn2Name = teamNames[inn2.teamId] ?? 'Team B';

      // ── Tournament records (team-innings basis) ──────────────────────
      considerRecord((r) => records.highestTeamScore = r, RecordEntry(teamName: inn1Name, opponentName: inn2Name, value: b.inn1.runs), (a, c) => a > c, records.highestTeamScore);
      considerRecord((r) => records.highestTeamScore = r, RecordEntry(teamName: inn2Name, opponentName: inn1Name, value: inn2.runs), (a, c) => a > c, records.highestTeamScore);
      considerRecord((r) => records.lowestTeamScore = r, RecordEntry(teamName: inn1Name, opponentName: inn2Name, value: b.inn1.runs), (a, c) => a < c, records.lowestTeamScore);
      considerRecord((r) => records.lowestTeamScore = r, RecordEntry(teamName: inn2Name, opponentName: inn1Name, value: inn2.runs), (a, c) => a < c, records.lowestTeamScore);

      considerRecord((r) => records.mostSixes = r, RecordEntry(teamName: inn1Name, opponentName: inn2Name, value: b.inn1.sixes), (a, c) => a > c, records.mostSixes);
      considerRecord((r) => records.mostSixes = r, RecordEntry(teamName: inn2Name, opponentName: inn1Name, value: inn2.sixes), (a, c) => a > c, records.mostSixes);
      considerRecord((r) => records.mostFours = r, RecordEntry(teamName: inn1Name, opponentName: inn2Name, value: b.inn1.fours), (a, c) => a > c, records.mostFours);
      considerRecord((r) => records.mostFours = r, RecordEntry(teamName: inn2Name, opponentName: inn1Name, value: inn2.fours), (a, c) => a > c, records.mostFours);
      considerRecord((r) => records.mostExtras = r, RecordEntry(teamName: inn1Name, opponentName: inn2Name, value: b.inn1.extras), (a, c) => a > c, records.mostExtras);
      considerRecord((r) => records.mostExtras = r, RecordEntry(teamName: inn2Name, opponentName: inn1Name, value: inn2.extras), (a, c) => a > c, records.mostExtras);
      considerRecord((r) => records.mostDotBalls = r, RecordEntry(teamName: inn1Name, opponentName: inn2Name, value: b.inn1.dotBalls), (a, c) => a > c, records.mostDotBalls);
      considerRecord((r) => records.mostDotBalls = r, RecordEntry(teamName: inn2Name, opponentName: inn1Name, value: inn2.dotBalls), (a, c) => a > c, records.mostDotBalls);

      if (!b.result.isTie) {
        final chasedSuccessfully = b.result.winnerTeamId == inn2.teamId;
        if (chasedSuccessfully) {
          considerRecord((r) => records.highestChase = r, RecordEntry(teamName: inn2Name, opponentName: inn1Name, value: inn2.runs), (a, c) => a > c, records.highestChase);
        } else {
          considerRecord((r) => records.lowestDefended = r, RecordEntry(teamName: inn1Name, opponentName: inn2Name, value: b.inn1.runs), (a, c) => a < c, records.lowestDefended);
        }
      }

      // ── Team stats ─────────────────────────────────────────────────
      final row1 = teamRows[b.inn1.teamId];
      final row2 = teamRows[inn2.teamId];
      if (row1 != null && row2 != null) {
        row1.matches++;
        row2.matches++;
        row1.inningsBatted++;
        row2.inningsBatted++;
        row1.totalRunsScored += b.inn1.runs;
        row2.totalRunsScored += inn2.runs;
        row1.boundaryCount += b.inn1.fours + b.inn1.sixes;
        row2.boundaryCount += inn2.fours + inn2.sixes;
        row1.extrasConceded += inn2.extras; // team 1 bowled the 2nd innings
        row2.extrasConceded += b.inn1.extras; // team 2 bowled the 1st innings
        row1.highestScore = row1.highestScore == null ? b.inn1.runs : (b.inn1.runs > row1.highestScore! ? b.inn1.runs : row1.highestScore);
        row1.lowestScore = row1.lowestScore == null ? b.inn1.runs : (b.inn1.runs < row1.lowestScore! ? b.inn1.runs : row1.lowestScore);
        row2.highestScore = row2.highestScore == null ? inn2.runs : (inn2.runs > row2.highestScore! ? inn2.runs : row2.highestScore);
        row2.lowestScore = row2.lowestScore == null ? inn2.runs : (inn2.runs < row2.lowestScore! ? inn2.runs : row2.lowestScore);
        // Team 2 always bats second here — that's the "chase" leg for row2.
        row2.chasesFaced++;
        row2.totalChaseRuns += inn2.runs;

        if (b.result.isTie) {
          // no win/loss change
        } else if (b.result.winnerTeamId == row1.teamId) {
          row1.wins++;
          row2.losses++;
        } else {
          row2.wins++;
          row1.losses++;
        }
      }

      // ── Player batting/bowling/fielding ───────────────────────────
      b.batting.forEach((playerId, line) {
        if (line.balls == 0 && line.runs == 0 && !line.isOut) return;
        final row = battingRows.putIfAbsent(
          playerId,
          () => PlayerBattingRow(playerId: playerId, playerName: playerNames[playerId] ?? 'Player', teamName: playerTeamNames[playerId] ?? ''),
        );
        row.innings++;
        if (!line.isOut) row.notOuts++;
        row.runs += line.runs;
        row.balls += line.balls;
        row.fours += line.fours;
        row.sixes += line.sixes;
        if (line.runs > row.highestScore) row.highestScore = line.runs;
        if (line.runs >= 100) {
          row.hundreds++;
        } else if (line.runs >= 50) {
          row.fifties++;
        }
      });

      b.bowling.forEach((playerId, line) {
        if (line.legalBalls == 0) return;
        final row = bowlingRows.putIfAbsent(
          playerId,
          () => PlayerBowlingRow(playerId: playerId, playerName: playerNames[playerId] ?? 'Player', teamName: playerTeamNames[playerId] ?? ''),
        );
        row.innings++;
        row.legalBalls += line.legalBalls;
        row.runsConceded += line.runsConceded;
        row.wickets += line.wickets;
        row.maidens += line.maidens;
        row.dotBalls += line.dotBalls;
        row.considerBestBowling(line.wickets, line.runsConceded);
      });

      b.fielding.forEach((playerId, line) {
        final row = fieldingRows.putIfAbsent(
          playerId,
          () => PlayerFieldingRow(playerId: playerId, playerName: playerNames[playerId] ?? 'Player', teamName: playerTeamNames[playerId] ?? ''),
        );
        row.catches += line.catches;
        row.runOuts += line.runOuts;
        row.stumpings += line.stumpings;
      });
    }

    final battingList = battingRows.values.toList()..sort((a, b) => b.runs.compareTo(a.runs));
    final bowlingList = bowlingRows.values.toList()..sort((a, b) => b.wickets.compareTo(a.wickets));
    final fieldingList = fieldingRows.values.toList()..sort((a, b) => b.dismissals.compareTo(a.dismissals));
    final teamList = teamRows.values.toList()..sort((a, b) => b.winPercentage.compareTo(a.winPercentage));

    return TournamentStatisticsData(
      records: records,
      batting: battingList,
      bowling: bowlingList,
      fielding: fieldingList,
      teams: teamList,
    );
  }
}
