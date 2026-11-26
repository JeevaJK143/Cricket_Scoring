# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Commands

```bash
# Run on a connected device / emulator
flutter run

# Analyze for lint errors
flutter analyze

# Build APK
flutter build apk

# Run tests (minimal — only the default widget smoke test exists)
flutter test
```

## Architecture

Flutter + Riverpod + sqflite. Portrait-only (`SystemChrome.setPreferredOrientations`). GoRouter with three routes: `/` (HomePage), `/setup` (MatchSetupPage), `/match?extra=matchId` (MatchPage).

### Data layer

Single SQLite database (`cricket.db`) accessed through the `DBBalls` singleton (`lib/core/database/db_balls.dart`). Current schema version: **5**. All migrations live in `_onUpgrade`; always bump the `version` constant and add a `if (oldVersion < N)` block there, and mirror the change in `_createDB`.

Teams are hardcoded as `team_id = 1` (host) and `team_id = 2` (visitor). There is no per-match player roster — all players in the `players` table are available to any match.

Key tables:
- **`balls`** — one row per delivery. `batsman_id` is always the striker. For wickets, `out_batsman_id` / `new_batsman_id` / `new_batsman_is_striker` store the replacement directly (added in v5).
- **`matches`** — match config + `inn1_*` / `inn2_*` columns that record the opening players for each innings (used as seeds for `recomputeState`).

### State management

All state is Riverpod. The key providers and their dependency chain:

```
ballsProvider(matchId)          FutureProvider.family  — raw Ball list from DB
matchConfigProvider(matchId)    FutureProvider.family  — match row from DB
matchPlayersProvider(matchId)   FutureProvider.family  — all players from DB

currentPlayersProvider          StateNotifierProvider  — live striker / non-striker / bowler

matchStateProvider(matchId)     Provider.family        — watches all four above;
                                                         computes runs, wickets, stats,
                                                         outBatsmenIds, innings, target
```

**`currentPlayersProvider` is the source of truth for who is currently batting/bowling.** It is updated two ways:

1. **`recomputeState(...)`** — full replay from the ball list. Called after every ball insertion, UNDO, and innings setup. It uses `outBatsmanId`/`newBatsmanId`/`newBatsmanIsStriker` on the ball for direct wicket replacement (v5 balls). For old balls without those fields it falls back to inferring the new batsman from an unknown `batsmanId` in the next delivery.

2. **Direct mutations** (`setBowler`, `setStriker`, `rotateStrike`, `setInitialPlayers`) — used during innings setup and the end-of-over new-bowler flow.

Because `recomputeState` re-derives everything from the DB on each ball, **any manual state change made before it will be overwritten on the next ball**. The fix is to store the information in the ball itself (as `outBatsmanId` etc.) so the replay is self-contained.

### Match page flow (`match_page.dart`)

`_onKeypadTap` is the main scoring entry point. Order of operations for a delivery:

1. Fetch current balls from `ballsProvider`.
2. If `balls.last.ballNumber == 6` → show `NextBowlerBottomSheet`, call `setBowler`.
3. If wicket → show `RecordWicketBottomSheet` → resolve `outBatsmanId`/`newBatsmanId` via `_getOrAddPlayer` **before** constructing the Ball.
4. Insert `Ball` (with all wicket replacement fields populated).
5. Call `_refreshTeamPlayers()` to reload in-memory player lists (ensures newly-added players are visible to the replay).
6. Call `recomputeState` with the refreshed lists.
7. Invalidate `ballsProvider` to trigger UI rebuild.
8. Call `_checkInningsTransition` to detect end-of-innings.

`_refreshTeamPlayers()` must be called before `recomputeState` whenever new players may have been added via `_getOrAddPlayer`.

### Innings transition

`_checkInningsTransition` detects when the over limit or wicket limit is reached. For innings 1 it shows a break dialog and calls `_setupSecondInnings`, which updates the `inn2_*` columns in `matches` and calls `recomputeState` with the new seed IDs.

`_loadPlayers` (called on `initState`) detects second-innings by checking whether any ball's batsman belongs to the bowling team. It then calls `recomputeState` or `setInitialPlayers` depending on whether balls exist.
