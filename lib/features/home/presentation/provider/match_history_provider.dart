import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/database/db_balls.dart';

final matchHistoryProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  return await DBBalls.instance.getAllMatches();
});
