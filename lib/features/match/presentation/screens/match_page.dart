import 'dart:ui';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/db_balls.dart';
import '../../../../core/utils/colors.dart';
import '../../data/models/ball_model.dart';
import '../provider/ball_provider.dart';
import '../widgets/match_header_card.dart';
import '../widgets/player_stats_card.dart';
import '../widgets/this_over_timeline.dart';
import '../widgets/scoring_keypad.dart';
import '../widgets/ball_widget.dart';
import '../provider/current_players_provider.dart';
import '../provider/match_state_provider.dart';
import '../../data/models/player_model.dart';
import '../widgets/record_wicket_bottom_sheet.dart';
import '../widgets/next_bowler_bottom_sheet.dart';

class MatchPage extends ConsumerStatefulWidget {
  final int matchId;

  const MatchPage({super.key, required this.matchId});

  @override
  ConsumerState<MatchPage> createState() => _MatchPageState();
}

class _MatchPageState extends ConsumerState<MatchPage> {
  List<Player> team1Players = [];
  List<Player> team2Players = [];
  int battingTeamId = 1;
  int bowlingTeamId = 2;

  final ScrollController _scrollController = ScrollController();
  bool _isDialogOpen = false;

  @override
  void initState() {
    super.initState();
    _loadPlayers();
    WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToEnd());
  }

  Future<void> _loadPlayers() async {
    final match = await DBBalls.instance.getMatch(widget.matchId);
    if (match == null) return;

    final tossWinner = match['toss_winner'];
    final electedTo = match['elected_to'];
    bool hostBatting = (tossWinner == "Host" && electedTo == "Bat") ||
                       (tossWinner == "Visitor" && electedTo == "Bowl");
    int initialBatTeamId = hostBatting ? 1 : 2;
    int initialBowlTeamId = hostBatting ? 2 : 1;

    final t1 = await DBBalls.instance.getPlayersByTeam(1);
    final t2 = await DBBalls.instance.getPlayersByTeam(2);
    final list1 = t1.map((e) => Player.fromMap(e)).toList();
    final list2 = t2.map((e) => Player.fromMap(e)).toList();
    final allPlayers = [...list1, ...list2];

    final balls = await DBBalls.instance.getBallsByMatch(widget.matchId);

    bool isSecondInnings = false;
    for (var ball in balls) {
      final batsman = allPlayers.firstWhere((p) => p.id == ball.batsmanId, orElse: () => const Player(name: ''));
      if (batsman.teamId == initialBowlTeamId) {
        isSecondInnings = true;
        break;
      }
    }

    int currentBatTeamId = isSecondInnings ? initialBowlTeamId : initialBatTeamId;
    int currentBowlTeamId = isSecondInnings ? initialBatTeamId : initialBowlTeamId;

    if (mounted) {
      setState(() {
        battingTeamId = currentBatTeamId;
        bowlingTeamId = currentBowlTeamId;
        team1Players = list1;
        team2Players = list2;
      });

      final cur = ref.read(currentPlayersProvider);
      final isDummy = cur.batsman1.id == null || cur.batsman1.name == 'Striker' || cur.batsman1.name == 'Vj';

      if (balls.isNotEmpty) {
        ref.read(currentPlayersProvider.notifier).recomputeState(
          balls: balls,
          team1Players: list1,
          team2Players: list2,
          inn1StrikerId: match['inn1_striker_id'],
          inn1NonStrikerId: match['inn1_non_striker_id'],
          inn1BowlerId: match['inn1_bowler_id'],
          inn2StrikerId: match['inn2_striker_id'],
          inn2NonStrikerId: match['inn2_non_striker_id'],
          inn2BowlerId: match['inn2_bowler_id'],
        );
      } else if (isDummy) {
        Player findPlayer(int? id, String defaultName, int defaultTeamId) {
          if (id == null) return Player(name: defaultName, teamId: defaultTeamId);
          return allPlayers.firstWhere(
            (p) => p.id == id,
            orElse: () => Player(id: id, name: defaultName, teamId: defaultTeamId),
          );
        }
        ref.read(currentPlayersProvider.notifier).setInitialPlayers(
          findPlayer(match['inn1_striker_id'], 'Striker', battingTeamId),
          findPlayer(match['inn1_non_striker_id'], 'Non-Striker', battingTeamId),
          findPlayer(match['inn1_bowler_id'], 'Bowler', bowlingTeamId),
        );
      }
    }
  }

  Future<void> _showAddPlayerDialog(int teamId) async {
    final TextEditingController nameController = TextEditingController();
    return showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            backgroundColor: AppColors.cardBackground,
            title: Text(
              "Add New Player",
              style: TextStyle(color: AppColors.textPrimary),
            ),
            content: TextField(
              controller: nameController,
              autofocus: true,
              style: TextStyle(color: AppColors.textPrimary),
              decoration: InputDecoration(
                hintText: "Player Name",
                hintStyle: TextStyle(color: AppColors.textTertiary),
                enabledBorder: UnderlineInputBorder(
                  borderSide: BorderSide(color: AppColors.textTertiary),
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text("Cancel"),
              ),
              ElevatedButton(
                onPressed: () async {
                  final name = nameController.text.trim();
                  if (name.isEmpty) {
                    return;
                  }
                  if (await DBBalls.instance.isPlayerInTeam(name, teamId)) {
                    if (context.mounted)
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text("The player is already in this team!"),
                        ),
                      );
                    return;
                  }
                  await DBBalls.instance.insertPlayer(name, teamId);
                  await _loadPlayers();
                  if (context.mounted) Navigator.pop(context);
                },
                child: const Text("Add"),
              ),
            ],
          ),
    );
  }

  void _onKeypadTap(String value) async {
    final balls = await ref.read(ballsProvider(widget.matchId).future);
    final availableBatsmen = battingTeamId == 1 ? team1Players : team2Players;
    final availableBowlers = bowlingTeamId == 1 ? team1Players : team2Players;

    if (value == 'UNDO') {
      if (balls.isNotEmpty) {
        await DBBalls.instance.deleteLastBall(widget.matchId);
        final remaining = await DBBalls.instance.getBallsByMatch(
          widget.matchId,
        );
        final match = await DBBalls.instance.getMatch(widget.matchId);
        ref.read(currentPlayersProvider.notifier).recomputeState(
          balls: remaining,
          team1Players: team1Players,
          team2Players: team2Players,
          inn1StrikerId: match?['inn1_striker_id'],
          inn1NonStrikerId: match?['inn1_non_striker_id'],
          inn1BowlerId: match?['inn1_bowler_id'],
          inn2StrikerId: match?['inn2_striker_id'],
          inn2NonStrikerId: match?['inn2_non_striker_id'],
          inn2BowlerId: match?['inn2_bowler_id'],
        );
        ref.invalidate(ballsProvider(widget.matchId));
      }
      return;
    }

    if (value == "SWAP") {
      ref.read(currentPlayersProvider.notifier).rotateStrike();
      return;
    }

    if (value == "MORE") {
      _showMoreOptionsSheet();
      return;
    }


    int runs = 0;
    bool isWicket = false;
    bool isWide = false;
    bool isNoBall = false;
    bool isBye = false;
    bool isLegBye = false;
    String? wicketType;

    if (value == 'OTHER') {
      final res = await _showExtrasBottomSheet('OTHER');
      if (res == null) return;
      runs = res['runs'];
    } else if (['0', '1', '2', '3', '4', '6'].contains(value)) {
      runs = int.parse(value);
    } else if (value == 'OUT') {
      isWicket = true;
      wicketType = 'Caught';
    } else if (['WD', 'NB', 'BYE', 'LB'].contains(value)) {
      if (value == 'WD') isWide = true;
      if (value == 'NB') isNoBall = true;
      if (value == 'BYE') isBye = true;
      if (value == 'LB') isLegBye = true;
      final res = await _showExtrasBottomSheet(value);
      if (res == null) return;
      runs = res['runs'];
      if (value == 'NB') {
        if (res['extraType'] == 'Bye') isBye = true;
        if (res['extraType'] == 'Leg Bye') isLegBye = true;
      }
    } else if (value == "TRIGGER_WICKET_SELECTION") {
      isWicket = true;
    } else {
      return;
    }

    var cur = ref.read(currentPlayersProvider);
    // CurrentPlayers are non-nullable with default values, so null-checks are unnecessary here.
    // However, we still check if they are valid players (id > 0)
    if ((cur.batsman1.id ?? 0) <= 0 ||
        (cur.batsman2.id ?? 0) <= 0 ||
        (cur.bowler.id ?? 0) <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please select players first")),
      );
      return;
    }

    if (balls.isNotEmpty && balls.last.ballNumber == 6) {
      if (_isDialogOpen) return;
      _isDialogOpen = true;
      final newBowlerName = await showModalBottomSheet<String>(
         context: context,
         isScrollControlled: true,
         backgroundColor: Colors.transparent,
         builder: (context) => NextBowlerBottomSheet(
            currentState: cur,
            availablePlayers: availableBowlers,
         ),
      );
      _isDialogOpen = false;
      if (newBowlerName == null) return;

      int newBowlId = await _getOrAddPlayer(newBowlerName, bowlingTeamId);
      ref.read(currentPlayersProvider.notifier).setBowler(
         Player(id: newBowlId, name: newBowlerName, teamId: bowlingTeamId)
      );
      cur = ref.read(currentPlayersProvider);
    }

    int nextOver = 0, nextBall = 1;
    if (balls.isNotEmpty) {
      final last = balls.last;
      nextOver = last.overNumber;
      nextBall = last.ballNumber;
      if (!isWide && !isNoBall) {
        nextBall++;
        if (nextBall > 6) {
          nextOver++;
          nextBall = 1;
        }
      }
    }

    bool isEndOfOver = false;
    Map<String, dynamic>? wicketRes;

    if (isWicket) {
      if (_isDialogOpen) return;
      _isDialogOpen = true;
      final matchStateAsync = ref.read(matchStateProvider(widget.matchId));
      final matchState = matchStateAsync.value;
      if (matchState != null) {
          int playersLimit = matchState.matchConfig['players_per_side'] ?? 11;
          bool lastManStands = (matchState.matchConfig['last_man_stands'] ?? 0) == 1;
          int wicketLimit = lastManStands ? playersLimit : playersLimit - 1;
          int projectedWickets = matchState.totalWickets + 1;
          
          bool isLastWicket = projectedWickets >= wicketLimit;
          bool requiresRunnerOnly = lastManStands && projectedWickets == playersLimit - 1;

          wicketRes = await showModalBottomSheet<Map<String, dynamic>>(
            context: context,
            isScrollControlled: true,
            backgroundColor: Colors.transparent,
            builder: (context) => RecordWicketBottomSheet(
              isEndOfOver: isEndOfOver,
              currentState: cur,
              availableBatsmen: availableBatsmen.where((p) => !matchState.outBatsmenIds.contains(p.id)).toList(),
              availableBowlers: availableBowlers,
              isLastWicket: isLastWicket,
              requiresRunnerOnly: requiresRunnerOnly,
            ),
          );
      }
      _isDialogOpen = false;

      if (wicketRes == null) return;
      
      wicketType = wicketRes['wicketType'];
      if (wicketRes['runs'] != null) runs = wicketRes['runs'];
    }
      


    final newBall = Ball(
      matchId: widget.matchId,
      overNumber: nextOver,
      ballNumber: nextBall,
      runs: runs,
      isWicket: isWicket,
      isWide: isWide,
      isNoBall: isNoBall,
      isBye: isBye,
      isLegBye: isLegBye,
      wicketType: wicketType,
      batsmanId: cur.isStriker1 ? cur.batsman1.id : cur.batsman2.id,
      bowlerId: cur.bowler.id,
    );

    // Insert ball
    await DBBalls.instance.insertBall(newBall);

    final updated = await DBBalls.instance.getBallsByMatch(widget.matchId);
    if (context.mounted) {
      final match = await DBBalls.instance.getMatch(widget.matchId);
      ref.read(currentPlayersProvider.notifier).recomputeState(
        balls: updated,
        team1Players: team1Players,
        team2Players: team2Players,
        inn1StrikerId: match?['inn1_striker_id'],
        inn1NonStrikerId: match?['inn1_non_striker_id'],
        inn1BowlerId: match?['inn1_bowler_id'],
        inn2StrikerId: match?['inn2_striker_id'],
        inn2NonStrikerId: match?['inn2_non_striker_id'],
        inn2BowlerId: match?['inn2_bowler_id'],
      );

      // Handle Player updates from Bottom Sheets
      if (isWicket && wicketRes != null) {
         int outBatId = wicketRes['outPlayerId'];

         if (wicketRes['newBatsmanName'] != null && wicketRes['newBatsmanName'].toString().isNotEmpty && wicketRes['newBatsmanName'] != 'None') {
            int newBatId = await _getOrAddPlayer(wicketRes['newBatsmanName'], battingTeamId);
            Player newBatsman = Player(id: newBatId, name: wicketRes['newBatsmanName'], teamId: battingTeamId);

            ref.read(currentPlayersProvider.notifier).replaceBatsmanById(outBatId, newBatsman);

            bool isNowStriker = ref.read(currentPlayersProvider).striker.id == newBatId;
            bool wantsStriker = wicketRes['newPlayerPosition'] == 'Striker';
            if (isNowStriker != wantsStriker) {
               ref.read(currentPlayersProvider.notifier).rotateStrike();
            }
         }
      }



      ref.invalidate(ballsProvider(widget.matchId));

      _checkInningsTransition(updated);
    }


  }

  void _showMoreOptionsSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.cardBackground,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder:
          (context) => Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: Icon(Icons.outbox, color: AppColors.textPrimary),
                title: Text(
                  "Retired Out",
                  style: TextStyle(color: AppColors.textPrimary),
                ),
                onTap: () {
                  Navigator.pop(context);
                  _handleSpecialWicket("Retired Out");
                },
              ),
              ListTile(
                leading: Icon(
                  Icons.medical_services,
                  color: AppColors.textPrimary,
                ),
                title: Text(
                  "Retired Hurt",
                  style: TextStyle(color: AppColors.textPrimary),
                ),
                onTap: () {
                  Navigator.pop(context);
                  _handleSpecialWicket("Retired Hurt");
                },
              ),
              const Divider(color: Colors.white10),
              ListTile(
                leading: Icon(
                  Icons.person_remove,
                  color: AppColors.textPrimary,
                ),
                title: Text(
                  "Replace Batsman",
                  style: TextStyle(color: AppColors.textPrimary),
                ),
                onTap: () {
                  Navigator.pop(context);
                  _showReplacePlayerDialog(isBatsman: true);
                },
              ),
              ListTile(
                leading: Icon(
                  Icons.sports_cricket,
                  color: AppColors.textPrimary,
                ),
                title: Text(
                  "Replace Bowler",
                  style: TextStyle(color: AppColors.textPrimary),
                ),
                onTap: () {
                  Navigator.pop(context);
                  _showReplacePlayerDialog(isBatsman: false);
                },
              ),
            ],
          ),
    );
  }

  Future<void> _handleSpecialWicket(String type) async {
    final cur = ref.read(currentPlayersProvider);
    final strikerId = cur.isStriker1 ? cur.batsman1.id : cur.batsman2.id;
    if (strikerId == null) {
      return;
    }

    final balls = await ref.read(ballsProvider(widget.matchId).future);
    int over = 0, ball = 1;
    if (balls.isNotEmpty) {
      over = balls.last.overNumber;
      ball = balls.last.ballNumber;
    }

    final newBall = Ball(
      matchId: widget.matchId,
      overNumber: over,
      ballNumber: ball,
      runs: 0,
      isWicket: true,
      wicketType: type,
      batsmanId: strikerId,
      bowlerId: cur.bowler.id,
    );

    await DBBalls.instance.insertBall(newBall);
    final updated = await DBBalls.instance.getBallsByMatch(widget.matchId);
    final match = await DBBalls.instance.getMatch(widget.matchId);
    ref.read(currentPlayersProvider.notifier).recomputeState(
      balls: updated,
      team1Players: team1Players,
      team2Players: team2Players,
      inn1StrikerId: match?['inn1_striker_id'],
      inn1NonStrikerId: match?['inn1_non_striker_id'],
      inn1BowlerId: match?['inn1_bowler_id'],
      inn2StrikerId: match?['inn2_striker_id'],
      inn2NonStrikerId: match?['inn2_non_striker_id'],
      inn2BowlerId: match?['inn2_bowler_id'],
    );
    ref.invalidate(ballsProvider(widget.matchId));

    _onKeypadTap("TRIGGER_WICKET_SELECTION");
  }

  void _showReplacePlayerDialog({required bool isBatsman}) {
    final players =
        isBatsman
            ? (battingTeamId == 1 ? team1Players : team2Players)
            : (bowlingTeamId == 1 ? team1Players : team2Players);
    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            backgroundColor: AppColors.cardBackground,
            title: Text(
              isBatsman ? "Replace Batsman" : "Replace Bowler",
              style: TextStyle(color: AppColors.textPrimary),
            ),
            content: SizedBox(
              width: double.maxFinite,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: ListView.builder(
                      shrinkWrap: true,
                      itemCount: players.length,
                      itemBuilder: (context, index) {
                        final p = players[index];
                        return ListTile(
                          title: Text(
                            p.name,
                            style: TextStyle(color: AppColors.textPrimary),
                          ),
                          onTap: () {
                            if (isBatsman)
                              ref
                                  .read(currentPlayersProvider.notifier)
                                  .setStriker(p);
                            else
                              ref
                                  .read(currentPlayersProvider.notifier)
                                  .setBowler(p);
                            Navigator.pop(context);
                          },
                        );
                      },
                    ),
                  ),
                  const Divider(color: Colors.white10),
                  ListTile(
                    leading: const Icon(Icons.add, color: Colors.green),
                    title: const Text(
                      "Add New Player",
                      style: TextStyle(color: Colors.green),
                    ),
                    onTap: () {
                      Navigator.pop(context);
                      _showAddPlayerDialog(
                        isBatsman ? battingTeamId : bowlingTeamId,
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
    );
  }

  Future<Player?> _showNextBatsmanDialog(List<Player> players, {String title = "Select Next Batsman"}) async {
    return await showDialog<Player>(
      context: context,
      barrierDismissible: false,
      builder:
          (context) => PopScope(
            canPop: false,
            child: AlertDialog(
            backgroundColor: AppColors.cardBackground,
            title: Text(
              title,
              style: TextStyle(color: AppColors.textPrimary),
            ),
            content: SizedBox(
              width: double.maxFinite,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: ListView.builder(
                      shrinkWrap: true,
                      itemCount: players.length,
                      itemBuilder: (context, index) {
                        final p = players[index];
                        return ListTile(
                          title: Text(
                            p.name,
                            style: TextStyle(color: AppColors.textPrimary),
                          ),
                          onTap: () => Navigator.pop(context, p),
                        );
                      },
                    ),
                  ),
                  const Divider(color: Colors.white10),
                  ListTile(
                    leading: const Icon(Icons.add, color: Colors.green),
                    title: const Text(
                      "Add New Player",
                      style: TextStyle(color: Colors.green),
                    ),
                    onTap: () async {
                      await _showAddPlayerDialog(battingTeamId);
                      if (context.mounted) Navigator.pop(context);
                    },
                  ),
                ],
              ),
            ),
          ),
          ),
    );
  }

  Future<Player?> _showNextBowlerDialog(List<Player> players, {String title = "Select Next Bowler"}) async {
    return await showDialog<Player>(
      context: context,
      barrierDismissible: false,
      builder:
          (context) => PopScope(
            canPop: false,
            child: AlertDialog(
            backgroundColor: AppColors.cardBackground,
            title: Text(
              title,
              style: TextStyle(color: AppColors.textPrimary),
            ),
            content: SizedBox(
              width: double.maxFinite,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: ListView.builder(
                      shrinkWrap: true,
                      itemCount: players.length,
                      itemBuilder: (context, index) {
                        final p = players[index];
                        return ListTile(
                          title: Text(
                            p.name,
                            style: TextStyle(color: AppColors.textPrimary),
                          ),
                          onTap: () => Navigator.pop(context, p),
                        );
                      },
                    ),
                  ),
                  const Divider(color: Colors.white10),
                  ListTile(
                    leading: const Icon(Icons.add, color: Colors.green),
                    title: const Text(
                      "Add New Player",
                      style: TextStyle(color: Colors.green),
                    ),
                    onTap: () async {
                      await _showAddPlayerDialog(bowlingTeamId);
                      if (context.mounted) Navigator.pop(context);
                    },
                  ),
                ],
              ),
            ),
          ),
    ),
    );
  }

  Future<Map<String, dynamic>?> _showExtrasBottomSheet(String type) async {
    int selectedRuns = 0;
    String extraType = 'From Bat';
    final TextEditingController customRunsController = TextEditingController();
    final runOptions =
        type == "OTHER" ? [5, 7, 8, 9] : [0, 1, 2, 3, 4, 5, 6, 7];
    return await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      backgroundColor: AppColors.cardBackground,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        bool isInputValid = true;
        String? errorText;
        return StatefulBuilder(
          builder:
              (context, setModalState) => Padding(
                padding: EdgeInsets.only(
                  bottom: MediaQuery.of(context).viewInsets.bottom,
                  left: 20,
                  right: 20,
                  top: 20,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.white24,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      type == 'NB'
                          ? "No Ball"
                          : type == 'WD'
                          ? "Wide"
                          : type == 'BYE'
                          ? 'Bye'
                          : type == 'OTHER'
                          ? "Other"
                          : 'Leg Bye',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 20),
                    if (type == 'NB') ...[
                      Text(
                        "Any extra runs on no ball?",
                        style: TextStyle(
                          fontSize: 14,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          _buildTypeRadio(
                            "From Bat",
                            extraType,
                            (val) => setModalState(() => extraType = val!),
                          ),
                          _buildTypeRadio(
                            "Bye",
                            extraType,
                            (val) => setModalState(() => extraType = val!),
                          ),
                          _buildTypeRadio(
                            "Leg Bye",
                            extraType,
                            (val) => setModalState(() => extraType = val!),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                    ],
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.05),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Wrap(
                        spacing: 12,
                        runSpacing: 12,
                        alignment: WrapAlignment.center,
                        children: List.generate(runOptions.length, (index) {
                          final value = runOptions[index];
                          bool isSelected =
                              selectedRuns == value &&
                              customRunsController.text.isEmpty;
                          return GestureDetector(
                            onTap:
                                () => setModalState(() {
                                  selectedRuns = value;
                                  customRunsController.clear();
                                  isInputValid = true;
                                  errorText = null;
                                }),
                            child: Container(
                              width: 60,
                              height: 60,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                gradient:
                                    isSelected
                                        ? LinearGradient(
                                          colors: [
                                            Colors.green.shade600,
                                            Colors.green.shade800,
                                          ],
                                        )
                                        : null,
                                color: isSelected ? null : Colors.white10,
                                shape: BoxShape.circle,
                              ),
                              child: Text(
                                "$value",
                                style: TextStyle(
                                  color:
                                      isSelected
                                          ? Colors.white
                                          : AppColors.textPrimary,
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          );
                        }),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Align(
                      alignment: Alignment.center,
                      child: Text(
                        "Other value? Add manually",
                        style: TextStyle(
                          fontSize: 14,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Container(
                          width: 60,
                          height: 60,
                          decoration: BoxDecoration(
                            color: Colors.white10,
                            shape: BoxShape.circle,
                            border:
                                errorText != null
                                    ? Border.all(
                                      color: Colors.redAccent,
                                      width: 2,
                                    )
                                    : null,
                          ),
                          child: Center(
                            child: TextField(
                              controller: customRunsController,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    signed: true,
                                  ),
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: AppColors.textPrimary,
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                              onChanged:
                                  (val) => setModalState(() {
                                    if (val.isEmpty) {
                                      selectedRuns = 0;
                                      isInputValid = true;
                                      errorText = null;
                                    } else {
                                      final parsed = int.tryParse(val);
                                      if (parsed == null ||
                                          parsed < -20 ||
                                          parsed > 20) {
                                        isInputValid = false;
                                        errorText = "Enter -20 to 20";
                                      } else {
                                        selectedRuns = parsed;
                                        isInputValid = true;
                                        errorText = null;
                                      }
                                    }
                                  }),
                              decoration: const InputDecoration(
                                hintText: "...",
                                hintStyle: TextStyle(color: Colors.white24),
                                border: InputBorder.none,
                                isDense: true,
                                contentPadding: EdgeInsets.zero,
                              ),
                            ),
                          ),
                        ),
                        if (errorText != null) ...[
                          const SizedBox(width: 12),
                          Text(
                            errorText!,
                            style: const TextStyle(
                              color: Colors.redAccent,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 24),
                    Align(
                      alignment: Alignment.centerRight,
                      child: SizedBox(
                        height: 50,
                        child: ElevatedButton(
                          onPressed:
                              isInputValid
                                  ? () => Navigator.pop(context, {
                                    'runs': selectedRuns,
                                    'extraType': extraType,
                                  })
                                  : null,
                          style: ElevatedButton.styleFrom(
                            backgroundColor:
                                isInputValid
                                    ? Colors.green
                                    : Colors.grey.shade800,
                            foregroundColor:
                                isInputValid ? Colors.white : Colors.white38,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                          ),
                          child: const Text(
                            "Submit",
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
        );
      },
    );
  }

  Widget _buildTypeRadio(
    String label,
    String current,
    Function(String?) onChanged,
  ) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Radio<String>(
          value: label,
          groupValue: current,
          onChanged: onChanged,
          activeColor: Colors.blueAccent,
        ),
        Text(
          label,
          style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
        ),
      ],
    );
  }

  void _scrollToEnd() {
    if (!_scrollController.hasClients) return;
    _scrollController.animateTo(
      _scrollController.position.maxScrollExtent + 50,
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeInOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(
      ballsProvider(widget.matchId),
      (prev, next) => next.whenData((newB) {
        if (newB.length > (prev?.value?.length ?? 0))
          Future.delayed(
            const Duration(milliseconds: 100),
            () => _scrollToEnd(),
          );
      }),
    );
    final timeline = ref.watch(ballTimelineProvider(widget.matchId));
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        backgroundColor: AppColors.scaffoldBackground,
        appBar: AppBar(
          title: const Text(
            'A vs B',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
          ),
          backgroundColor: Colors.transparent,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.white),
            onPressed: () => Navigator.pop(context),
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.edit, color: Colors.white),
              onPressed: () {
                _showEditConfigDialog();
              },
            ),
          ],
          bottom: const TabBar(
            indicatorColor: Color(0xFFFBC02D),
            labelColor: Color(0xFFFBC02D),
            unselectedLabelColor: Colors.white54,
            tabs: [
              Tab(text: "Scoring"),
              Tab(text: "Scorecard"),
              Tab(text: "Overs"),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            // Tab 1: Scoring
            Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    child: Column(
                      children: [
                        MatchHeaderCard(matchId: widget.matchId),
                        PlayerStatsCard(matchId: widget.matchId),
                        ThisOverTimeline(matchId: widget.matchId),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: [
                      Text(
                        "Timeline",
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  height: 50,
                  child: ListView.separated(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    controller: _scrollController,
                    scrollDirection: Axis.horizontal,
                    itemCount: timeline.length,
                    separatorBuilder: (context, index) => const SizedBox(width: 8),
                    itemBuilder: (context, index) => timeline[index],
                  ),
                ),
                const SizedBox(height: 16),
                ScoringKeypad(onButtonTap: _onKeypadTap),
                const SizedBox(height: 16),
              ],
            ),
            
            // Tab 2: Scorecard
            _buildScorecardTab(),

            // Tab 3: Overs
            _buildOversTab(),
          ],
        ),
      ),
    );
  }

  Widget _buildScorecardTab() {
    final stateP = ref.watch(matchStateProvider(widget.matchId));
    return stateP.when(
      data: (state) {
        return ListView(
           padding: const EdgeInsets.all(16),
           children: [
              const Text('Batsmen', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
              ...state.batsmanStats.entries.map((e) {
                 final player = [...team1Players, ...team2Players].firstWhere((p) => p.id == e.key, orElse: () => Player(id: 0, name: 'Unknown', teamId: 0));
                 return ListTile(
                    title: Text(player.name, style: const TextStyle(color: Colors.white)),
                    trailing: Text('${e.value['runs']} (${e.value['balls']})', style: const TextStyle(color: Colors.white70)),
                 );
              }),
              const Divider(color: Colors.white24),
              const Text('Bowlers', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
              ...state.bowlerStats.entries.map((e) {
                 final player = [...team1Players, ...team2Players].firstWhere((p) => p.id == e.key, orElse: () => Player(id: 0, name: 'Unknown', teamId: 0));
                 return ListTile(
                    title: Text(player.name, style: const TextStyle(color: Colors.white)),
                    trailing: Text('${e.value['wickets']}/${e.value['runs']} (${e.value['overs']}.${e.value['ballsInOver']} ov)', style: const TextStyle(color: Colors.white70)),
                 );
              }),
           ],
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (_, __) => const SizedBox(),
    );
  }

  Widget _buildOversTab() {
    final ballsP = ref.watch(ballsProvider(widget.matchId));
    return ballsP.when(
      data: (balls) {
        Map<int, List<Ball>> oversMap = {};
        for (var b in balls) {
           oversMap.putIfAbsent(b.overNumber, () => []).add(b);
        }
        return ListView.builder(
           padding: const EdgeInsets.all(16),
           itemCount: oversMap.keys.length,
           itemBuilder: (context, index) {
              int overNum = oversMap.keys.elementAt(index);
              final overBalls = oversMap[overNum]!;
              return Card(
                 color: AppColors.cardBackground,
                 margin: const EdgeInsets.only(bottom: 12),
                 child: ListTile(
                    title: Text('Over $overNum', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                    subtitle: SingleChildScrollView(
                       scrollDirection: Axis.horizontal,
                       child: Row(
                          children: overBalls.map((b) => BallWidget(ball: b)).toList()
                       ),
                    ),
                 ),
              );
           }
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (_, __) => const SizedBox(),
    );
  }

  void _showEditConfigDialog() async {
     final matchStateAsync = ref.read(matchStateProvider(widget.matchId));
     final state = matchStateAsync.value;
     if (state == null) return;
     final config = state.matchConfig;

     TextEditingController oversController = TextEditingController(text: config['overs']?.toString() ?? '20');
     TextEditingController wicketsController = TextEditingController(text: config['players_per_side']?.toString() ?? '11');
     TextEditingController wideController = TextEditingController(text: config['wide_run']?.toString() ?? '1');
     TextEditingController nbController = TextEditingController(text: config['no_ball_run']?.toString() ?? '1');

     await showDialog(
        context: context,
        builder: (context) => AlertDialog(
           backgroundColor: AppColors.cardBackground,
           title: const Text("Edit Match Config", style: TextStyle(color: Colors.white)),
           content: SingleChildScrollView(
              child: Column(
                 mainAxisSize: MainAxisSize.min,
                 children: [
                    TextField(controller: oversController, keyboardType: TextInputType.number, style: const TextStyle(color: Colors.white), decoration: const InputDecoration(labelText: "Overs", labelStyle: TextStyle(color: Colors.white54))),
                    TextField(controller: wicketsController, keyboardType: TextInputType.number, style: const TextStyle(color: Colors.white), decoration: const InputDecoration(labelText: "Players per side (Wickets)", labelStyle: TextStyle(color: Colors.white54))),
                    TextField(controller: wideController, keyboardType: TextInputType.number, style: const TextStyle(color: Colors.white), decoration: const InputDecoration(labelText: "Wide Run", labelStyle: TextStyle(color: Colors.white54))),
                    TextField(controller: nbController, keyboardType: TextInputType.number, style: const TextStyle(color: Colors.white), decoration: const InputDecoration(labelText: "No Ball Run", labelStyle: TextStyle(color: Colors.white54))),
                 ]
              )
           ),
           actions: [
              TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
              ElevatedButton(
                 onPressed: () async {
                    final db = await DBBalls.instance.database;
                    await db.update('matches', {
                       'overs': int.tryParse(oversController.text) ?? 20,
                       'players_per_side': int.tryParse(wicketsController.text) ?? 11,
                       'wide_run': int.tryParse(wideController.text) ?? 1,
                       'no_ball_run': int.tryParse(nbController.text) ?? 1,
                    }, where: 'id = ?', whereArgs: [widget.matchId]);
                    
                    if (context.mounted) {
                       Navigator.pop(context);
                       ref.invalidate(matchConfigProvider(widget.matchId));
                    }
                 }, 
                 child: const Text("Save")
              )
           ]
        )
     );
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  // --- NEW HELPERS ---

  Future<int> _getOrAddPlayer(String name, int teamId) async {
    final db = await DBBalls.instance.database;
    final existing = await db.query(
      'players',
      where: 'name = ? COLLATE NOCASE AND team_id = ?',
      whereArgs: [name.trim(), teamId],
    );
    if (existing.isNotEmpty) {
      return existing.first['id'] as int;
    } else {
      return await DBBalls.instance.insertPlayer(name.trim(), teamId);
    }
  }

  void _checkInningsTransition(List<Ball> updatedBalls) async {
    final matchStateAsync = ref.read(matchStateProvider(widget.matchId));
    final matchState = matchStateAsync.value;
    if (matchState == null) return;

    final config = matchState.matchConfig;
    
    int oversLimit = config['overs'] ?? 20;
    int playersLimit = config['players_per_side'] ?? 11;
    bool lastManStands = (config['last_man_stands'] ?? 0) == 1;
    
    int wicketLimit = lastManStands ? playersLimit : playersLimit - 1;
    
    bool isWicket = updatedBalls.isNotEmpty && updatedBalls.last.isWicket;
    bool isLegalBall = updatedBalls.isNotEmpty && !updatedBalls.last.isWide && !updatedBalls.last.isNoBall;
    int runsFromLastBall = 0;
    if (updatedBalls.isNotEmpty) {
      runsFromLastBall = updatedBalls.last.runs;
      if (updatedBalls.last.isWide) runsFromLastBall += config['wide_run'] as int? ?? 1;
      if (updatedBalls.last.isNoBall) runsFromLastBall += config['no_ball_run'] as int? ?? 1;
    }

    int currentTotalBalls = matchState.totalBalls + (isLegalBall ? 1 : 0);
    int currentTotalWickets = matchState.totalWickets + (isWicket ? 1 : 0);
    int currentTotalRuns = matchState.totalRuns + runsFromLastBall;
    
    bool isOverLimitReached = currentTotalBalls >= (oversLimit * 6);
    bool isWicketLimitReached = currentTotalWickets >= wicketLimit;
    
    final target = matchState.target;

    if (matchState.currentInnings == 1 && (isOverLimitReached || isWicketLimitReached)) {
       // START 2ND INNINGS
       _showInningsBreakDialog(currentTotalRuns + 1);
    } else if (matchState.currentInnings == 2 && target != null) {
       // CHECK MATCH END
       if (currentTotalRuns >= target) {
          _showMatchOverDialog("Batting Team Won! Chased $target");
       } else if (isOverLimitReached || isWicketLimitReached) {
          if (currentTotalRuns == target - 1) {
             _showMatchOverDialog("Match Tied!");
          } else {
             _showMatchOverDialog("Bowling Team Won!");
          }
       }
    }
  }

  void _showInningsBreakDialog(int target) {
    showDialog(
       context: context,
       barrierDismissible: false,
       builder: (context) => AlertDialog(
          backgroundColor: AppColors.cardBackground,
          title: Text("Innings Break", style: TextStyle(color: AppColors.textPrimary)),
          content: Text("1st Innings is over. Target is $target.\n\nPlease start the 2nd Innings.", style: TextStyle(color: AppColors.textSecondary)),
          actions: [
             TextButton(
                onPressed: () {
                   Navigator.pop(context);
                   _setupSecondInnings();
                },
                child: const Text("Start 2nd Innings", style: TextStyle(color: Colors.orangeAccent)),
             )
          ],
       )
    );
  }

  Future<void> _setupSecondInnings() async {
     int newBatTeamId = bowlingTeamId; 
     int newBowlTeamId = battingTeamId; 

     List<Player> newBatters = newBatTeamId == 1 ? team1Players : team2Players;
     List<Player> newBowlers = newBowlTeamId == 1 ? team1Players : team2Players;

     int? sId, nsId, bId;
     String sName = "Striker";
     String nsName = "Non-Striker";
     String bName = "Bowler";

     final strikerDialogRes = await _showNextBatsmanDialog(newBatters, title: "Select Striker for 2nd Innings");
     if (strikerDialogRes != null) {
         sId = strikerDialogRes.id;
         sName = strikerDialogRes.name;
     }
     
     final nonStrikerDialogRes = await _showNextBatsmanDialog(newBatters.where((p) => p.id != sId).toList(), title: "Select Non-Striker for 2nd Innings");
     if (nonStrikerDialogRes != null) {
         nsId = nonStrikerDialogRes.id;
         nsName = nonStrikerDialogRes.name;
     }

     final bowlerDialogRes = await _showNextBowlerDialog(newBowlers, title: "Select Bowler for 2nd Innings");
     if (bowlerDialogRes != null) {
         bId = bowlerDialogRes.id;
         bName = bowlerDialogRes.name;
     }

     if (sId != null && nsId != null && bId != null) {
        battingTeamId = newBatTeamId;
        bowlingTeamId = newBowlTeamId;

        final db = await DBBalls.instance.database;
        await db.update(
          'matches',
          {
            'inn2_striker_id': sId,
            'inn2_non_striker_id': nsId,
            'inn2_bowler_id': bId,
          },
          where: 'id = ?',
          whereArgs: [widget.matchId],
        );

        ref.read(currentPlayersProvider.notifier).setInitialPlayers(
           Player(id: sId, name: sName, teamId: newBatTeamId),
           Player(id: nsId, name: nsName, teamId: newBatTeamId),
           Player(id: bId, name: bName, teamId: newBowlTeamId),
        );
        
        final updated = await DBBalls.instance.getBallsByMatch(widget.matchId);
        if (context.mounted) {
           final match = await DBBalls.instance.getMatch(widget.matchId);
           ref.read(currentPlayersProvider.notifier).recomputeState(
             balls: updated,
             team1Players: team1Players,
             team2Players: team2Players,
             inn1StrikerId: match?['inn1_striker_id'],
             inn1NonStrikerId: match?['inn1_non_striker_id'],
             inn1BowlerId: match?['inn1_bowler_id'],
             inn2StrikerId: sId,
             inn2NonStrikerId: nsId,
             inn2BowlerId: bId,
           );
           ref.invalidate(ballsProvider(widget.matchId));
        }
     }
  }

  void _showMatchOverDialog(String message) {
    showDialog(
       context: context,
       barrierDismissible: false,
       builder: (context) => AlertDialog(
          backgroundColor: AppColors.cardBackground,
          title: Text("Match Over", style: TextStyle(color: AppColors.textPrimary)),
          content: Text(message, style: TextStyle(color: AppColors.textSecondary, fontSize: 16)),
          actions: [
             TextButton(
                onPressed: () {
                   Navigator.pop(context);
                   Navigator.pop(context); 
                },
                child: const Text("Finish", style: TextStyle(color: Colors.greenAccent)),
             )
          ],
       )
    );
  }
}
