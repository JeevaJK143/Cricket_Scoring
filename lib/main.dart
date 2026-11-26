import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'features/home/presentation/screens/home_page.dart';
import 'features/match/presentation/screens/match_setup_page.dart';
import 'features/match/presentation/screens/match_page.dart';
import 'features/tournament/presentation/screens/team_list_page.dart';
import 'features/tournament/presentation/screens/player_list_page.dart';
import 'features/tournament/data/models/fixture_model.dart';
import 'core/providers/theme_provider.dart';
import 'core/utils/colors.dart';

final _router = GoRouter(
  initialLocation: "/",
  routes: [
    GoRoute(path: "/", builder: (context, state) => const HomePage()),
    GoRoute(
      path: "/setup",
      builder: (context, state) {
        final extra = state.extra;
        if (extra is Map) {
          return MatchSetupPage(
            tournamentId: extra['tournamentId'] as int?,
            presetFixture: extra['fixture'] as Fixture?,
            presetTeamAName: extra['teamAName'] as String?,
            presetTeamBName: extra['teamBName'] as String?,
          );
        }
        return const MatchSetupPage();
      },
    ),
    GoRoute(
      path: "/match",
      builder: (context, state) {
        final matchId = state.extra as int? ?? 1;
        return MatchPage(matchId: matchId);
      },
    ),
    GoRoute(
      path: "/teams",
      builder: (context, state) {
        final int? tournamentId = state.extra as int?;
        return TeamListPage(tournamentId: tournamentId);
      },
    ),
    GoRoute(
      path: "/players",
      builder: (context, state) {
        final int teamId = state.extra as int;
        return PlayerListPage(teamId: teamId);
      },
    ),
  ]
);

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final isDark = await loadInitialDarkMode();
  runApp(
    ProviderScope(
      overrides: [themeModeProvider.overrideWith((ref) => isDark)],
      child: const MyApp(),
    ),
  );
  }

class MyApp extends ConsumerWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = ref.watch(themeModeProvider);
    AppColors.isDark = isDark;

    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
    ]);
    return MaterialApp.router(
      title: 'Cricket Scorer',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: isDark ? Brightness.dark : Brightness.light,
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple, brightness: isDark ? Brightness.dark : Brightness.light),
      ),
      routerConfig: _router,
    );
  }
}
