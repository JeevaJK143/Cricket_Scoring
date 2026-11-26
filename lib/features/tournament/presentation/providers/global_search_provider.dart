import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/database/db_balls.dart';
import '../../domain/services/global_search_service.dart';

final globalSearchProvider = FutureProvider.family<List<SearchResult>, String>((ref, query) async {
  if (query.trim().isEmpty) return [];

  final db = await DBBalls.instance.database;
  final tournaments = await db.query('tournaments', where: 'is_deleted = 0');
  final teams = await db.query('teams', where: 'is_deleted = 0');
  final players = await db.query('players', where: 'is_deleted = 0');
  final fixtures = await db.query('fixtures', where: 'is_deleted = 0');
  final matches = await db.query('matches');

  return GlobalSearchService.search(
    query: query,
    tournaments: tournaments,
    teams: teams,
    players: players,
    fixtures: fixtures,
    matches: matches,
  );
});
