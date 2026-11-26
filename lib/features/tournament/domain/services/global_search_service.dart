enum SearchResultType { tournament, team, player, fixture, match }

class SearchResult {
  final SearchResultType type;
  final String title;
  final String subtitle;
  final int id; // tournamentId / teamId / teamId (for player) / tournamentId (for fixture) / matchId
  final int? secondaryId; // tournamentId, when id above is a teamId

  const SearchResult({
    required this.type,
    required this.title,
    required this.subtitle,
    required this.id,
    this.secondaryId,
  });
}

class GlobalSearchService {
  static List<SearchResult> search({
    required String query,
    required List<Map<String, dynamic>> tournaments,
    required List<Map<String, dynamic>> teams,
    required List<Map<String, dynamic>> players,
    required List<Map<String, dynamic>> fixtures,
    required List<Map<String, dynamic>> matches,
  }) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return [];

    final teamNameById = {for (final t in teams) t['id'] as int: t['name'] as String};
    final tournamentNameById = {for (final t in tournaments) t['id'] as int: t['name'] as String};
    final tournamentIdByTeamId = {for (final t in teams) t['id'] as int: t['tournament_id'] as int?};

    bool matches_(String? s) => s != null && s.toLowerCase().contains(q);

    final results = <SearchResult>[];

    for (final t in tournaments) {
      if (matches_(t['name'] as String?)) {
        results.add(SearchResult(
          type: SearchResultType.tournament,
          title: t['name'] as String,
          subtitle: (t['location'] as String?) ?? (t['season'] as String?) ?? 'Tournament',
          id: t['id'] as int,
        ));
      }
    }

    for (final t in teams) {
      if (matches_(t['name'] as String?)) {
        final tournamentId = t['tournament_id'] as int?;
        results.add(SearchResult(
          type: SearchResultType.team,
          title: t['name'] as String,
          subtitle: tournamentId != null ? (tournamentNameById[tournamentId] ?? 'Team') : 'Team',
          id: t['id'] as int,
          secondaryId: tournamentId,
        ));
      }
    }

    for (final p in players) {
      if (matches_(p['name'] as String?)) {
        final teamId = p['team_id'] as int;
        final tournamentId = tournamentIdByTeamId[teamId];
        results.add(SearchResult(
          type: SearchResultType.player,
          title: p['name'] as String,
          subtitle: teamNameById[teamId] ?? 'Player',
          id: teamId,
          secondaryId: tournamentId,
        ));
      }
    }

    for (final f in fixtures) {
      final teamAId = f['team_a_id'] as int?;
      final teamBId = f['team_b_id'] as int?;
      final teamAName = teamAId != null ? teamNameById[teamAId] : (f['team_a_placeholder'] as String?);
      final teamBName = teamBId != null ? teamNameById[teamBId] : (f['team_b_placeholder'] as String?);
      final venue = f['venue'] as String?;
      final round = f['round'] as String?;
      if (matches_(teamAName) || matches_(teamBName) || matches_(venue) || matches_(round)) {
        results.add(SearchResult(
          type: SearchResultType.fixture,
          title: '${teamAName ?? 'TBD'} vs ${teamBName ?? 'TBD'}',
          subtitle: round ?? (venue ?? 'Fixture'),
          id: f['tournament_id'] as int,
        ));
      }
    }

    for (final m in matches) {
      final host = m['host_team'] as String?;
      final visitor = m['visitor_team'] as String?;
      if (matches_(host) || matches_(visitor)) {
        results.add(SearchResult(
          type: SearchResultType.match,
          title: '${host ?? 'Team A'} vs ${visitor ?? 'Team B'}',
          subtitle: 'Match',
          id: m['id'] as int,
        ));
      }
    }

    return results;
  }
}
