# Cricket Scoring App — Professional Upgrade Plan

Each phase targets < 40K output tokens. Execute phases in order; each builds on the previous.

---

## Phase 1 — Foundation Fixes + 2nd Innings Context (~25K tokens)
**Status: pending**

### What
| # | Change | File(s) |
|---|--------|---------|
| 1 | AppBar title: show real team names instead of hardcoded "A vs B" | `match_page.dart` |
| 2 | Header 2nd innings: show "1st Inn: X/Y (Z ov)" row + Required Run Rate | `match_header_card.dart` |
| 3 | Fix `outBatsmenIds`: use `ball.outBatsmanId` when present (run-out of non-striker was missed) | `match_state_provider.dart` |
| 4 | Null-safety guard in player stats card (`batsmanStats[id]` can be absent on first ball) | `player_stats_card.dart` |
| 5 | Fix `_setupSecondInnings` "Add New Player" using wrong `battingTeamId` | `match_page.dart` |

---

## Phase 2 — How-Out Data + Proper Batting Scorecard (~35K tokens)
**Status: pending**

### What
| # | Change | File(s) |
|---|--------|---------|
| 1 | DB v6: add `fielder_name TEXT` to balls table | `db_balls.dart` |
| 2 | `Ball` model: add `fielderName` field | `ball_model.dart` |
| 3 | Store `fielderName` from `wicketRes['fielderName']` at ball insertion | `match_page.dart` |
| 4 | `matchStateProvider`: build `batsmanHowOut` map `{id → {type, fielder, bowler, overWhenOut}}` | `match_state_provider.dart` |
| 5 | Scorecard tab — full batting scorecard: Name, How Out, R, B, 4s, 6s, SR columns | `match_page.dart` |
| 6 | Extras breakdown row in scorecard: Wides + No Balls + Byes + Leg Byes = Total Extras | `match_page.dart` + `match_state_provider.dart` |

---

## Phase 3 — Bowling Scorecard + Maiden Fix + Overs Tab (~28K tokens)
**Status: pending**

### What
| # | Change | File(s) |
|---|--------|---------|
| 1 | Fix maiden over detection (over is maiden if total over-runs = 0, excluding penalty extras) | `match_state_provider.dart` |
| 2 | Proper bowling scorecard: Name, O, M, R, W, ECO columns; replace bare ListTile | `match_page.dart` |
| 3 | Overs tab — per-over summary cards: over #, bowler name, ball sequence, over totals (R/W) | `match_page.dart` |
| 4 | `this_over_timeline.dart` header: show running total for current over (e.g., "This Over — 8 runs") | `this_over_timeline.dart` |

---

## Phase 4 — Partnership + Fall of Wickets (~30K tokens)
**Status: pending**

### What
| # | Change | File(s) |
|---|--------|---------|
| 1 | `matchStateProvider`: compute `currentPartnership {runs, balls}` and `fallOfWickets [{n, score, player, over}]` | `match_state_provider.dart` |
| 2 | `player_stats_card.dart`: add partnership row below batsmen | `player_stats_card.dart` |
| 3 | Scorecard tab: add "Fall of Wickets" section (1-X/score at over) | `match_page.dart` |
| 4 | `match_header_card.dart`: show last wicket info ("Last: Player 23 (4.2 ov)") | `match_header_card.dart` |

---

## Phase 5 — Match Result + 1st Innings Summary + Home Polish (~22K tokens)
**Status: pending**

### What
| # | Change | File(s) |
|---|--------|---------|
| 1 | Proper match result strings: "Team A won by X runs" / "Team B won by Y wickets" | `match_page.dart` |
| 2 | Innings break dialog: show full 1st innings summary (score, top scorer, top wicket-taker) | `match_page.dart` |
| 3 | Home page match cards: show result string + better formatting | `home_page.dart` |
| 4 | Match page AppBar subtitle: show match config (e.g., "20 Overs | 11 a side") | `match_page.dart` |

---

## Execution Log

| Phase | Status | Notes |
|-------|--------|-------|
| 1 | ✅ done | Team names in AppBar, 2nd inn header with 1st inn score + RRR, outBatsmenIds fix, player stats null-safety, _setupSecondInnings teamId fix |
| 2 | ✅ done | DB v6 fielder_name, Ball.fielderName, per-innings stats maps, batsmanHowOut, extras breakdown, full batting+bowling scorecard |
| 3 | ✅ done | this_over_timeline with over# + run total, Overs tab per-over cards with bowler/runs/wickets/maiden badge, timeline dividers show over run total |
| 4 | ✅ done | currentPartnership in provider, partnership bar in PlayerStatsCard, FoW per innings with chips in scorecard, last wicket row in header |
| 5 | ✅ done | Proper result strings (won by X runs/wickets), innings break dialog with inn1 summary+top scorer+target, match over dialog with final scores, AppBar subtitle with config, home cards with result chip + LIVE badge |
