import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/models/player_model.dart';
import '../../data/models/ball_model.dart';

class CurrentMatchPlayers {
  final Player batsman1;
  final Player batsman2;
  final bool isStriker1;
  final Player bowler;

  CurrentMatchPlayers({
    required this.batsman1,
    required this.batsman2,
    required this.isStriker1,
    required this.bowler,
  });

  Player get striker => isStriker1 ? batsman1 : batsman2;
  Player get nonStriker => isStriker1 ? batsman2 : batsman1;

  CurrentMatchPlayers copyWith({
    Player? batsman1,
    Player? batsman2,
    bool? isStriker1,
    Player? bowler,
  }) {
    return CurrentMatchPlayers(
      batsman1: batsman1 ?? this.batsman1,
      batsman2: batsman2 ?? this.batsman2,
      isStriker1: isStriker1 ?? this.isStriker1,
      bowler: bowler ?? this.bowler,
    );
  }
}

class CurrentPlayersNotifier extends StateNotifier<CurrentMatchPlayers> {
  CurrentPlayersNotifier()
      : super(CurrentMatchPlayers(
          batsman1: const Player(name: 'Striker'),
          batsman2: const Player(name: 'Non-Striker'),
          isStriker1: true,
          bowler: const Player(name: 'Bowler'),
        ));

  void setStriker(Player player) {
    if (state.isStriker1) {
      state = state.copyWith(batsman1: player);
    } else {
      state = state.copyWith(batsman2: player);
    }
  }

  void setNonStriker(Player player) {
    if (state.isStriker1) {
      state = state.copyWith(batsman2: player);
    } else {
      state = state.copyWith(batsman1: player);
    }
  }

  void replaceBatsmanById(int oldId, Player newPlayer) {
    if (state.batsman1.id == oldId) {
      state = state.copyWith(batsman1: newPlayer);
    } else if (state.batsman2.id == oldId) {
      state = state.copyWith(batsman2: newPlayer);
    }
  }

  void setBowler(Player player) {
    state = state.copyWith(bowler: player);
  }

  void rotateStrike() {
    state = state.copyWith(isStriker1: !state.isStriker1);
  }

  void recomputeState({
    required List<Ball> balls,
    required List<Player> team1Players,
    required List<Player> team2Players,
    int? inn1StrikerId,
    int? inn1NonStrikerId,
    int? inn1BowlerId,
    int? inn2StrikerId,
    int? inn2NonStrikerId,
    int? inn2BowlerId,
  }) {
    final allPlayers = [...team1Players, ...team2Players];

    int? t1Id = team1Players.isNotEmpty ? team1Players.first.teamId : null;
    int? t2Id = team2Players.isNotEmpty ? team2Players.first.teamId : null;

    int getOpponentTeamId(int teamId) {
      if (teamId == t1Id && t2Id != null) return t2Id;
      if (teamId == t2Id && t1Id != null) return t1Id;
      for (var p in allPlayers) {
        if (p.teamId != null && p.teamId != teamId) return p.teamId!;
      }
      return teamId == 1 ? 2 : 1;
    }

    Player findPlayer(int? id, String defaultName, int defaultTeamId) {
      if (id == null) return Player(name: defaultName, teamId: defaultTeamId);
      return allPlayers.firstWhere(
        (p) => p.id == id,
        orElse: () => Player(id: id, name: defaultName, teamId: defaultTeamId),
      );
    }

    Player b1 = findPlayer(inn1StrikerId, 'Striker', t1Id ?? 1);
    Player b2 = findPlayer(inn1NonStrikerId, 'Non-Striker', t1Id ?? 1);
    Player bowler = findPlayer(inn1BowlerId, 'Bowler', t2Id ?? 2);
    bool isStriker1 = true;

    final int inn1BatTeamId = b1.teamId ?? (t1Id ?? 1);
    final int inn2BatTeamId = getOpponentTeamId(inn1BatTeamId);
    int currentInnings = 1;
    int ballsInOver = 0;

    for (var ball in balls) {
      final ballBat = allPlayers.firstWhere(
        (p) => p.id == ball.batsmanId,
        orElse: () => Player(id: ball.batsmanId, name: 'Unknown', teamId: currentInnings == 1 ? inn1BatTeamId : inn2BatTeamId),
      );

      if (currentInnings == 1 && ballBat.teamId != inn1BatTeamId) {
        currentInnings = 2;
        b1 = findPlayer(inn2StrikerId, 'Striker', inn2BatTeamId);
        b2 = findPlayer(inn2NonStrikerId, 'Non-Striker', inn2BatTeamId);
        bowler = findPlayer(inn2BowlerId, 'Bowler', inn1BatTeamId);
        isStriker1 = true;
        ballsInOver = 0;
      }

      Player currentBat = allPlayers.firstWhere(
        (p) => p.id == ball.batsmanId,
        orElse: () => isStriker1 ? b1 : b2,
      );
      Player currentBowl = allPlayers.firstWhere(
        (p) => p.id == ball.bowlerId,
        orElse: () => bowler,
      );

      bowler = currentBowl;

      if (ball.isWicket && ball.outBatsmanId != null) {
        // Direct replacement using stored wicket data (new balls)
        if (ball.newBatsmanId != null) {
          final newBat = allPlayers.firstWhere(
            (p) => p.id == ball.newBatsmanId,
            orElse: () => Player(
              id: ball.newBatsmanId,
              name: 'Unknown',
              teamId: currentInnings == 1 ? inn1BatTeamId : inn2BatTeamId,
            ),
          );
          if (b1.id == ball.outBatsmanId) {
            b1 = newBat;
            if (ball.newBatsmanIsStriker != null) {
              bool newBatIsStriker = isStriker1;
              if (newBatIsStriker != ball.newBatsmanIsStriker!) {
                isStriker1 = !isStriker1;
              }
            }
          } else if (b2.id == ball.outBatsmanId) {
            b2 = newBat;
            if (ball.newBatsmanIsStriker != null) {
              bool newBatIsStriker = !isStriker1;
              if (newBatIsStriker != ball.newBatsmanIsStriker!) {
                isStriker1 = !isStriker1;
              }
            }
          }
        }
      } else if (!ball.isWicket) {
        // Backward compat: infer new batsman from unknown batsmanId (old balls)
        if (currentBat.id != b1.id && currentBat.id != b2.id) {
          if (isStriker1) {
            b1 = currentBat;
          } else {
            b2 = currentBat;
          }
        }
      }

      if (!ball.isWide && !ball.isNoBall) {
        ballsInOver++;
        if (ballsInOver == 6) {
          ballsInOver = 0;
        }
      }

      if (!ball.isWide && ball.runs % 2 != 0) {
        isStriker1 = !isStriker1;
      }

      if (ballsInOver == 0 && (!ball.isWide && !ball.isNoBall)) {
        isStriker1 = !isStriker1;
      }
    }

    // Inn2 was configured but no inn2 balls have been bowled yet.
    // The loop never triggered the transition, so apply the inn2 seed now.
    if (currentInnings == 1 && inn2StrikerId != null) {
      b1 = findPlayer(inn2StrikerId, 'Striker', inn2BatTeamId);
      b2 = findPlayer(inn2NonStrikerId, 'Non-Striker', inn2BatTeamId);
      bowler = findPlayer(inn2BowlerId, 'Bowler', inn1BatTeamId);
      isStriker1 = true;
    }

    state = CurrentMatchPlayers(
      batsman1: b1,
      batsman2: b2,
      isStriker1: isStriker1,
      bowler: bowler,
    );
  }

  void setInitialPlayers(Player s, Player ns, Player b) {
    state = CurrentMatchPlayers(
      batsman1: s,
      batsman2: ns,
      isStriker1: true,
      bowler: b,
    );
  }
}

final currentPlayersProvider =
    StateNotifierProvider<CurrentPlayersNotifier, CurrentMatchPlayers>((ref) {
  return CurrentPlayersNotifier();
});
