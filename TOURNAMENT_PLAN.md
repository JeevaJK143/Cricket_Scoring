# Tournament Management System — Phase Plan

Source spec: `Tournament Page Prompt.txt`. Phases follow the app flow order
(Tournament → Team → Player → Fixture → Match → Points Table → Statistics →
Awards → Reports → Settings/Search). Develop module by module; don't start a
phase until the previous one is solid. Phase numbers match the "coming in
Phase N" placeholders already left in `tournament_dashboard_page.dart`.

---~~~~

## Phase 1 — Tournament Module
**Status: done**

Tournament List (search / filter / sort / archive / duplicate / delete),
Create/Edit Tournament form, Tournament Dashboard shell, `tournaments` table
(v9), repository/datasource/provider stack.

## Phase 2 — Team Module
**Status: done (was broken, fixed 2026-07-28)**
~~~~
Team CRUD, logo + colors, `teams` table (v8/v10).

Fixed in this session:
- `TeamListPage` and `teamListProvider` were **not scoped to a tournament** —
  `/teams` listed every team in the database regardless of which tournament's
  dashboard you opened from, and new teams saved `tournamentId: null`.
  Converted `teamListProvider` to a `.family<..., int?>` keyed by
  `tournamentId`, added `getTeamsByTournament` through the
  datasource/repository, and wired `tournamentId` through the dialog, the
  `/teams` route (`extra: tournamentId`), and the dashboard's team count tile.
- `teams.name` had a **global `UNIQUE` constraint**, which would have made it
  impossible for two different tournaments to both have a team with the same
  name. Added DB v12 migration to drop it (recreates the table without the
  constraint).

## Phase 3 — Player Module
**Status: done**

Player CRUD scoped correctly by `teamId` (this one was wired right from the
start), photo, jersey number, role. `players` table sync columns (v10).

Not yet covered from the spec: batting/bowling style, DOB, phone, email,
address, career/tournament statistics, match history, awards — these belong
to the Player Profile / Statistics work in later phases, not a Phase 3 gap.

## Phase 4 — Fixture Module
**Status: done (2026-07-28)**

Full spec scope: DB v13 (`fixtures` table + `matches.fixture_id`), pure
generator logic (`fixture_generator.dart`) for Round Robin (with optional
home & away), single-elimination Knockout (with byes + standard seeding so
top seeds don't meet early + "Winner of Match N" placeholders for
not-yet-decided rounds), and League + Knockout (round robin phase +
placeholder knockout bracket among "Group Rank N" — real qualifying teams
get backfilled once Phase 5's standings exist). Custom is manual-only by
design (no generator).

Files added:
- `data/models/fixture_model.dart`
- `data/datasources/fixture_local_datasource.dart`,
  `domain/repositories/fixture_repository.dart`,
  `data/repositories/fixture_repository_impl.dart`
- `domain/services/fixture_generator.dart` (pure, no DB — safe to unit test)
- `presentation/providers/fixture_list_provider.dart` (`.family<int>`)
- `presentation/screens/fixture_list_page.dart` (list grouped by round,
  Generate Fixtures dialog, manual Add/Edit Fixture dialog with
  team-or-placeholder picker)
- `presentation/widgets/fixture_card.dart`

Match integration: `MatchSetupPage` now accepts optional `tournamentId` /
`presetFixture` / preset team names. When launched from a fixture's "Start
Match", team name fields are pre-filled and locked (no duplicate
`getOrAddTeam` row), the created match stores `tournament_id` +
`fixture_id`, and the fixture flips to `Live` with its `matchId` set so
"Continue Match" on the fixture card reopens the same match. Dashboard
"Fixtures" tile and Fixtures quick-stat now route to the real page instead
of a placeholder snackbar.

Deliberately deferred to Phase 5/6: no automatic points-table/stat updates
on match completion yet (there's no points table or stats module to update),
and knockout/league-knockout "winner advances" is not auto-wired — advancing
a real team into a placeholder slot once its feeder match finishes is a
Phase 5 concern (needs match-completion detection, which the app currently
infers client-side rather than storing a "completed" flag).

## Phase 5 — Points Table
**Status: done (2026-07-28)**

Standings (Played/Won/Lost/Tied/No Result/Points/NRR), sorted Points → NRR →
Wins, per the spec. Deliberately computed on the fly from ball-by-ball data
rather than a persisted result — a match is "complete" using the exact same
overs/wickets/target rules `match_page.dart` uses for its match-over dialog,
so it's always correct even for matches finished before this module existed.

Files added:
- `domain/services/match_result_calculator.dart` — pure: given a match's
  balls + config + player→team map, produces innings totals and whether/who
  won, including the ICC "bowled out counts as full overs" NRR rule.
- `domain/services/points_table_calculator.dart` — pure: aggregates
  `MatchResultSummary`s into `PointsTableRow`s (Win=2/Tie=1/NoResult=1/Loss=0
  — not yet tournament-configurable).
- `presentation/providers/points_table_provider.dart` — `FutureProvider`
  that loads a tournament's teams + fixtures, pulls each linked match's
  balls, and runs the calculators.
- `presentation/screens/points_table_page.dart` — standings table, wired
  from the dashboard's "Points Table" tile (was a placeholder snackbar).

Also: `FixtureListNotifier.loadFixtures()` now self-heals — any fixture
still marked `Live` gets checked against its match's actual state and
flipped to `Completed` if the match has finished. `match_page.dart` was
deliberately left untouched (no risk to the working scoring flow); the
tournament module reaches out to match data instead of the other way round.

Deliberately deferred: knockout/league-knockout placeholder slots
("Winner of Match N", "Group Rank N") are still not auto-backfilled with the
real advancing team — that needs to watch completions and rewrite a later
fixture's `team_a_id`/`team_b_id`, which is more naturally Phase 6/7 scope
once Statistics needs the same completion-watching machinery. Points are
hardcoded (2/1/1/0), not read from tournament settings.

## Phase 6 — Statistics Module
**Status: done (2026-07-28)**

Tournament Records (Highest/Lowest Team Score, Highest Chase, Lowest
Defended, Most Sixes/Fours/Extras/Dot Balls — all on a team-innings basis),
Player Batting (Runs/Avg/SR/4s/6s/50s/100s/HS), Player Bowling
(O/R/W/Econ/Avg/SR/Best Bowling/Maidens), Player Fielding
(Catches/Run-outs/Stumpings), and Team Stats (M/W/L/Win%/Avg Score/Avg
Chase/HS/LS/Boundaries/Extras Conceded) — all on the Statistics page's 5
tabs, wired from the dashboard tile.

Files added:
- `domain/services/match_stats_extractor.dart` — pure, single ball-by-ball
  pass per match producing team-innings totals (incl. fours/sixes/extras/dot
  balls) and per-player batting/bowling/fielding lines. Reuses
  `MatchResultSummary` from Phase 5 for completion/winner so the two modules
  can never disagree on "is this match done and who won."
- `domain/services/tournament_statistics_calculator.dart` — pure, aggregates
  many matches' breakdowns into records + sorted player/team leaderboards.
- `presentation/providers/statistics_provider.dart`, `presentation/screens/statistics_page.dart`.

Fielding attribution is best-effort: `Ball.fielderName` is free-text typed
by the scorer during live scoring, not a player ID. It's matched
case-insensitively against the bowling team's roster and only counted when
exactly one player on that team has that name — ambiguous or misspelled
names are silently skipped rather than risk crediting the wrong player.
Fixing this properly means changing `RecordWicketBottomSheet` to make the
scorer pick a real player instead of typing a name — out of scope here since
it touches the live scoring UI.

Also fixed a real pre-existing bug found while checking the `Player` model:
`players.jersey_number` and `players.photo_path` were sent by `Player.toMap()`
on every insert but the column never existed in any migration — "Add Player"
would throw as soon as anyone set a jersey number or photo. Added DB v14 to
add both columns.

Deliberately deferred: points are still hardcoded (2/1/1/0); "Average Chase"
counts every 2nd-innings score regardless of win/loss (literal chase-runs
average, not "average successful chase"); no export/report generation yet
(that's Phase 7+, Reports module).

## Phase 7+ — Awards, Reports, Settings, Global Search
**Status: done (2026-07-29)**

Full spec scope, chosen explicitly over a lighter option (in-app-only
Reports, or PDF-only export).

### Awards (`domain/services/awards_calculator.dart`, `awards_page.dart`)
Derived from the same `TournamentStatisticsData` Phase 6 already computes —
no new data collection needed. Orange Cap (most runs) and Purple Cap (most
wickets) are direct top-of-leaderboard reads. Best Batter/Bowler use a
minimum-innings/wickets qualifier so one big innings or a single-match spell
can't win it outright, falling back to the unqualified leader if nobody
qualifies. MVP / Player of the Tournament / Best All Rounder use a
documented, transparent heuristic (`runs + wickets*20 + fielding*10`) since
the spec doesn't define one — Best All Rounder additionally requires the
player to have both batted and bowled at least once. **Emerging Player**
and **Fair Play Team** are explicitly shown as "not available" rather than
faked — the app tracks no player age/debut data or per-match conduct
records, so there's nothing honest to compute them from.

### Global Search (`domain/services/global_search_service.dart`, `global_search_page.dart`)
Searches Tournaments/Teams/Players/Fixtures/Matches by simple case-insensitive
substring match, done in Dart over data pulled once per keystroke rather than
per-table SQL `LIKE` joins — simpler and fast enough at this app's scale.
Entry point is a new search icon on the Home page (there was no existing
global nav for it). Tapping a result deep-links: Tournament → its dashboard,
Team/Player → that team's roster, Fixture → the tournament's fixture list,
Match → the match page directly.

### Settings (`settings_page.dart`, `core/providers/theme_provider.dart`, `core/services/database_backup_service.dart`)
- **Theme**: persisted via `shared_preferences` (explicitly allowed by the
  spec for "application settings"). `AppColors.isDark` was previously a
  hardcoded static bool with no persistence or reactivity — now driven by a
  `themeModeProvider` the root `MyApp` watches.
- **Backup/Export/Restore/Import Database**: "Backup" and "Export" are the
  literal same operation (copy the live sqlite file to a user-picked
  location via `file_picker`'s save dialog); same for "Restore"/"Import".
  Restore closes and resets the `DBBalls` connection, overwrites the file,
  and tells the user to restart the app (simplest correct option — safer
  than trying to live-invalidate every provider in the app).
- **Reset Tournament**: new `DBBalls.resetTournament()` wipes a tournament's
  teams/players/fixtures/matches/balls in one transaction but keeps the
  tournament row and its settings — distinct from deleting the tournament.

**Light Mode retrofit**: shipping a real theme switch surfaced that the
entire Tournament module (all 11 files from Phases 1-7) hardcoded
`Colors.white`/`white54`/`white38` for text — flipping to light mode would
have made most of it unreadable. Went through all 11 files and replaced
every text/icon color that sits on a theme-aware background
(`AppColors.scaffoldBackground`/`cardBackground`) with
`AppColors.textPrimary`/`textSecondary`/`textTertiary`, while deliberately
leaving colors that sit on fixed-brand-color surfaces alone (the navy
`0xFF2E4172` AppBars, the gold `0xFFFBC02D` buttons, the dark
`0xFF1B222E` input boxes in Create Tournament) — those stay legible
regardless of theme by design, not by accident. Pre-existing Match/Home
screens were **not** touched (out of scope, stay dark-only) — this was a
deliberate scope line, not an oversight.

### Reports (`domain/services/report_builder.dart`, `report_exporter.dart`, `reports_page.dart`, `report_viewer_page.dart`)
All 7 report types (Tournament, Match, Scorecard, Batting, Bowling, Points
Table, Awards) reduce to one shared shape — `ReportDocument` = title +
named `ReportSection`s (headers + rows) — so there's exactly one in-app
viewer and one exporter per format instead of 7×4 bespoke implementations.
Tournament-wide reports (Points Table/Batting/Bowling/Awards/Tournament)
reuse the Phase 4-6 providers directly. Match Report and Scorecard share a
match-picker (any fixture with a linked match) and the same builder, which
correctly splits batting/bowling into each team's own table (grouping a
bowler's figures by the bowler's own team, since a bowler only ever bowls in
the innings the other team is batting).

Export formats, added as new dependencies: `pdf` (PDF), `excel` (.xlsx),
`csv`. All three funnel through `FilePicker.platform.saveFile` so the user
picks the destination.

### A dependency landmine (and how it was resolved)
Added `path_provider` for the backup feature, then never actually used it
(ended up using `sqflite`'s `getDatabasesPath()` + `file_picker` instead).
Left in `pubspec.yaml`, it broke the Android build: `path_provider_android`
2.3.x pulls in `jni`/`jni_flutter`, and `path_provider_foundation` pulls in
`objective_c` — both use Dart's native-assets/`hooks` build system, whose
Windows invocation of `flutter.bat` doesn't quote the SDK path. This
machine's Flutter SDK lives under `D:\Flutter\flutter sdk\...` (a directory
name with a space), so the hook command truncated at the space and failed
with `'D:\Flutter\flutter' is not recognized...`. Removing the unused
`path_provider` dependency removed `jni`/`objective_c` entirely and fixed
the build — worth remembering if any future dependency pulls those back in
on this machine.

Deliberately deferred: report exports are one-shot generated files (no
"regenerate all reports" batch action); Excel/CSV output is flat data
(no styling/formulas); knockout/league-knockout placeholder-slot
auto-backfill is still not implemented (noted back in Phase 4/5 — needs
match-completion-watching machinery this app doesn't have yet).

---

## Bugs fixed outside the phase work (2026-07-28)

- `lib/main.dart` had **lost the `/setup` and `/match` GoRouter routes**
  during the Phase 2 edit (they were replaced by `/teams`/`/players` instead
  of added alongside them). This broke the entire match-scoring flow — the
  "Start Match" button and every match-history card led nowhere. Restored
  both routes.

## `flutter analyze` errors fixed (2026-07-28)

The `ball_event_repository.dart` / `ball_event_repository_impl.dart` /
`match_score_*` files were never actually broken beyond repair — the
`BallEvent` model and `DBBalls.insertBallEvent`/`getBallEvents` all existed
and were correct. The errors were just import mistakes:
- `ball_event_repository.dart` used `BallEvent` without importing
  `../models/ball_event.dart`.
- `ball_event_repository_impl.dart` imported `db_balls.dart` with one `../`
  too few (`../../../core/...` instead of `../../../../core/...`).
- `match_score_state.dart` used `BallEvent` with no import at all.
- `match_score_provider.dart` used `DBBalls.instance` with no import.

Fixed all four; `flutter analyze` now reports 0 errors (only pre-existing
lint-level infos/warnings unrelated to this work remain). This module
(`MatchScoreNotifier`/`MatchScoreState`/`ballEventRepositoryProvider`) is
still unreferenced from `main.dart` — it compiles now but isn't wired into
any screen.

---

## Execution Log

| Phase | Status | Notes |
|-------|--------|-------|
| 1 | done | Tournament CRUD, dashboard shell |
| 2 | done | Team CRUD; fixed tournament-scoping bug + UNIQUE constraint bug this session |
| 3 | done | Player CRUD, correctly scoped by team |
| 4 | done | Round Robin/Knockout/League+Knockout generators, manual fixtures, fixture↔match linking |
| 5 | done | Standings computed from ball data (win/tie/NRR), self-healing fixture status |
| 6 | done | Tournament records, batting/bowling/fielding leaderboards, team stats; fixed players jersey_number/photo_path DB bug |
| 7+ | done | Awards, Global Search, Settings (theme/backup/reset), Reports w/ PDF+Excel+CSV export; Light Mode retrofit; removed broken path_provider dep |
