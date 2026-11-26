import '../../data/models/team_model.dart';
import 'match_result_calculator.dart';

class PointsTableRow {
  final int teamId;
  final String teamName;
  int played = 0;
  int won = 0;
  int lost = 0;
  int tied = 0;
  int noResult = 0;

  int _ballsFor = 0;
  int _ballsAgainst = 0;
  double _runsFor = 0;
  double _runsAgainst = 0;

  PointsTableRow({required this.teamId, required this.teamName});

  int get points => won * PointsTableCalculator.pointsForWin + tied * PointsTableCalculator.pointsForTie + noResult * PointsTableCalculator.pointsForNoResult;

  /// Net Run Rate = (runs scored / overs faced) - (runs conceded / overs bowled).
  double get netRunRate {
    if (_ballsFor == 0 || _ballsAgainst == 0) return 0;
    final oversFor = _ballsFor / 6.0;
    final oversAgainst = _ballsAgainst / 6.0;
    return (_runsFor / oversFor) - (_runsAgainst / oversAgainst);
  }
}

class PointsTableCalculator {
  static const int pointsForWin = 2;
  static const int pointsForTie = 1;
  static const int pointsForNoResult = 1;
  static const int pointsForLoss = 0;

  /// Builds standings from a set of completed match results. Each entry in
  /// [results] must be [MatchResultSummary.isComplete].
  static List<PointsTableRow> compute({
    required List<Team> teams,
    required List<MatchResultSummary> results,
  }) {
    final rows = <int, PointsTableRow>{
      for (final t in teams)
        if (t.id != null) t.id!: PointsTableRow(teamId: t.id!, teamName: t.name),
    };

    for (final r in results) {
      if (!r.isComplete || r.inn2TeamId == null) continue;

      final a = rows[r.inn1TeamId];
      final b = rows[r.inn2TeamId!];
      if (a == null || b == null) continue;

      a.played++;
      b.played++;

      a._runsFor += r.inn1.runs;
      a._ballsFor += r.inn1BallsForNrr();
      a._runsAgainst += r.inn2.runs;
      a._ballsAgainst += r.inn2BallsForNrr();

      b._runsFor += r.inn2.runs;
      b._ballsFor += r.inn2BallsForNrr();
      b._runsAgainst += r.inn1.runs;
      b._ballsAgainst += r.inn1BallsForNrr();

      if (r.isTie) {
        a.tied++;
        b.tied++;
      } else if (r.winnerTeamId == a.teamId) {
        a.won++;
        b.lost++;
      } else {
        b.won++;
        a.lost++;
      }
    }

    final list = rows.values.toList();
    list.sort((x, y) {
      final byPoints = y.points.compareTo(x.points);
      if (byPoints != 0) return byPoints;
      final byNrr = y.netRunRate.compareTo(x.netRunRate);
      if (byNrr != 0) return byNrr;
      return y.won.compareTo(x.won);
    });
    return list;
  }
}
