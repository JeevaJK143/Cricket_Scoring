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
  int hostTeamId = 1;
  int visitorTeamId = 2;
  int battingTeamId = 1;
  int bowlingTeamId = 2;
  String hostTeamName = 'Host';
  String visitorTeamName = 'Visitor';

  final ScrollController _scrollController = ScrollController();
  bool _isDialogOpen = false;
  bool _inningsBreakPending = false;

  @override
  void initState() {
    super.initState();
    _loadPlayers();
    WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToEnd());
  }

  Future<void> _loadPlayers() async {
    final match = await DBBalls.instance.getMatch(widget.matchId);
    if (match == null) return;

    final hostName = match['host_team'] as String? ?? 'Host';
    final visitorName = match['visitor_team'] as String? ?? 'Visitor';

    int hTeamId = match['host_team_id'] as int? ?? await DBBalls.instance.getOrAddTeam(hostName);
    int vTeamId = match['visitor_team_id'] as int? ?? await DBBalls.instance.getOrAddTeam(visitorName);

    final tossWinner = match['toss_winner'];
    final electedTo = match['elected_to'];
    bool hostBatting = (tossWinner == "Host" && electedTo == "Bat") ||
                       (tossWinner == "Visitor" && electedTo == "Bowl");
    int initialBatTeamId = hostBatting ? hTeamId : vTeamId;
    int initialBowlTeamId = hostBatting ? vTeamId : hTeamId;

    final t1 = await DBBalls.instance.getPlayersByTeam(hTeamId);
    final t2 = await DBBalls.instance.getPlayersByTeam(vTeamId);
    final list1 = t1.map((e) => Player.fromMap(e as Map<String, dynamic>)).toList();
    final list2 = t2.map((e) => Player.fromMap(e as Map<String, dynamic>)).toList();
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
        hostTeamId = hTeamId;
        visitorTeamId = vTeamId;
        battingTeamId = currentBatTeamId;
        bowlingTeamId = currentBowlTeamId;
        team1Players = list1;
        team2Players = list2;
        hostTeamName = hostName;
        visitorTeamName = visitorName;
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

      if (match['innings_break_pending'] == 1) {
        _inningsBreakPending = true;
        WidgetsBinding.instance.addPostFrameCallback((_) => _tryShowPendingInningsBreak());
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
                  await DBBalls.instance.insertPlayerByName(name, teamId);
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
    final availableBatsmen = battingTeamId == hostTeamId ? team1Players : team2Players;
    final availableBowlers = bowlingTeamId == hostTeamId ? team1Players : team2Players;

    if (value == 'UNDO') {
      await _performUndo();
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

    // Only trigger end-of-over bowler selection if the last ball is from the current innings
    final lastBallIsCurrentInnings = balls.isNotEmpty && (() {
      final allPlayers = [...team1Players, ...team2Players];
      final lastBatsman = allPlayers.firstWhere(
        (p) => p.id == balls.last.batsmanId,
        orElse: () => const Player(name: ''),
      );
      return lastBatsman.teamId == battingTeamId || lastBatsman.id == null;
    })();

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

    final isFirstDeliveryOfOver =
        balls.isEmpty ||
            (balls.last.ballNumber == 6 &&
                !balls.last.isWide &&
                !balls.last.isNoBall);

    if (isFirstDeliveryOfOver && lastBallIsCurrentInnings) {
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

    // Resolve new batsman BEFORE inserting the ball so IDs can be stored on the ball
    int? outBatId;
    int? newBatId;
    bool? newBatIsStriker;
    String? fielderNameVal;
    if (isWicket && wicketRes != null) {
      outBatId = wicketRes['outPlayerId'] as int?;
      final newName = wicketRes['newBatsmanName']?.toString() ?? '';
      if (newName.isNotEmpty && newName != 'None') {
        newBatId = await _getOrAddPlayer(newName, battingTeamId);
        newBatIsStriker = wicketRes['newPlayerPosition'] == 'Striker';
      }
      final fn = wicketRes['fielderName']?.toString() ?? '';
      if (fn.isNotEmpty) fielderNameVal = fn;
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
      outBatsmanId: outBatId,
      newBatsmanId: newBatId,
      newBatsmanIsStriker: newBatIsStriker,
      fielderName: fielderNameVal,
    );

    // Insert ball
    await DBBalls.instance.insertBall(newBall);

    final updated = await DBBalls.instance.getBallsByMatch(widget.matchId);
    if (context.mounted) {
      await _refreshTeamPlayers();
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

      _checkInningsTransition(updated);

      ref.invalidate(ballsProvider(widget.matchId));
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
            ? (battingTeamId == hostTeamId ? team1Players : team2Players)
            : (bowlingTeamId == hostTeamId ? team1Players : team2Players);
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

  Future<Player?> _showNextBatsmanDialog(List<Player> players, {String title = "Select Next Batsman", int? teamId}) async {
    final addTeamId = teamId ?? battingTeamId;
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
                      await _showAddPlayerDialog(addTeamId);
                      await _refreshTeamPlayers();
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

  Future<Player?> _showNextBowlerDialog(List<Player> players, {String title = "Select Next Bowler", int? teamId}) async {
    final addTeamId = teamId ?? bowlingTeamId;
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
                      await _showAddPlayerDialog(addTeamId);
                      await _refreshTeamPlayers();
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
    ref.listen(matchStateProvider(widget.matchId), (_, __) {
      _tryShowPendingInningsBreak();
    });
    final timeline = ref.watch(ballTimelineProvider(widget.matchId));
    final matchState = ref.watch(matchStateProvider(widget.matchId)).value;
    final isMatchComplete = _computeIsMatchComplete(matchState);
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        backgroundColor: AppColors.scaffoldBackground,
        appBar: AppBar(
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '$hostTeamName vs $visitorTeamName',
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
              ),
              Builder(builder: (_) {
                final ms = ref.watch(matchStateProvider(widget.matchId)).value;
                final inn = ms?.currentInnings == 2 ? '2nd' : '1st';
                final ov = ms?.matchConfig['overs'] ?? '';
                final pl = ms?.matchConfig['players_per_side'] ?? '';
                return Text(
                  '$inn Inn  •  $ov ov  •  $pl a side',
                  style: const TextStyle(color: Colors.white54, fontSize: 11),
                );
              }),
            ],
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
                if (isMatchComplete)
                  _buildMatchCompleteBanner(matchState!)
                else ...[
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
        final allPlayers = [...team1Players, ...team2Players];
        String playerName(int id) => allPlayers
            .firstWhere((p) => p.id == id, orElse: () => Player(id: id, name: 'Player $id', teamId: 0))
            .name;

        // Determine team names for innings headers
        final inn1TeamName = state.inn1BatTeamId == 1 ? hostTeamName : visitorTeamName;
        final inn2TeamName = state.inn1BatTeamId == 1 ? visitorTeamName : hostTeamName;

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // ── 1st Innings batting ──
            _scorecardInningsBatting(
              label: '$inn1TeamName  •  1st Innings',
              bStats: state.inn1BatsmanStats,
              bHowOut: state.batsmanHowOut,
              outIds: state.outBatsmenIds,
              striker: state.striker,
              nonStriker: state.nonStriker,
              currentInn: state.currentInnings,
              inningsNum: 1,
              extras: state.inn1Extras,
              totalRuns: state.firstInningsRuns,
              totalWickets: state.firstInningsWickets,
              totalBalls: state.firstInningsBalls,
              playerName: playerName,
              fallOfWickets: state.inn1FallOfWickets,
            ),

            // ── 1st Innings bowling ──
            _scorecardInningsBowling(
              label: 'Bowling  •  1st Innings',
              bwStats: state.inn1BowlerStats,
              playerName: playerName,
            ),

            // ── 2nd innings (only when started) ──
            if (state.currentInnings == 2 || state.secondInningsBalls > 0 || state.secondInningsWickets > 0) ...[
              const SizedBox(height: 16),
              _scorecardInningsBatting(
                label: '$inn2TeamName  •  2nd Innings',
                bStats: state.inn2BatsmanStats,
                bHowOut: state.batsmanHowOut,
                outIds: state.outBatsmenIds,
                striker: state.striker,
                nonStriker: state.nonStriker,
                currentInn: state.currentInnings,
                inningsNum: 2,
                extras: state.inn2Extras,
                totalRuns: state.secondInningsRuns,
                totalWickets: state.secondInningsWickets,
                totalBalls: state.secondInningsBalls,
                playerName: playerName,
                fallOfWickets: state.inn2FallOfWickets,
              ),
              _scorecardInningsBowling(
                label: 'Bowling  •  2nd Innings',
                bwStats: state.inn2BowlerStats,
                playerName: playerName,
              ),
            ],
          ],
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (_, __) => const SizedBox(),
    );
  }

  Widget _scorecardInningsBatting({
    required String label,
    required Map<int, Map<String, dynamic>> bStats,
    required Map<int, Map<String, dynamic>> bHowOut,
    required Set<int> outIds,
    required Player striker,
    required Player nonStriker,
    required int currentInn,
    required int inningsNum,
    required Map<String, int> extras,
    required int totalRuns,
    required int totalWickets,
    required int totalBalls,
    required String Function(int) playerName,
    required List<Map<String, dynamic>> fallOfWickets,
  }) {
    final int totalExtras = (extras['wides'] ?? 0) + (extras['noBalls'] ?? 0) +
        (extras['byes'] ?? 0) + (extras['legByes'] ?? 0);
    final int overs = totalBalls ~/ 6;
    final int balls = totalBalls % 6;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Section header
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: const Color(0xFF2E4172),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(label, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
        ),
        // Column header
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          child: Row(children: [
            Expanded(child: Text('Batsman', style: TextStyle(color: Colors.white38, fontSize: 11, fontWeight: FontWeight.bold))),
            _scCol('R', Colors.white38), _scCol('B', Colors.white38),
            _scCol('4s', Colors.white38), _scCol('6s', Colors.white38), _scCol('SR', Colors.white38, width: 52),
          ]),
        ),
        const Divider(color: Colors.white12, height: 1),
        // Batsman rows
        ...bStats.entries.map((e) {
          final id = e.key;
          final s = e.value;
          final runs = s['runs'] as int;
          final bs = s['balls'] as int;
          final fours = s['fours'] as int;
          final sixes = s['sixes'] as int;
          final sr = bs > 0 ? (runs / bs * 100).toStringAsFixed(1) : '-';
          final isCurrentStriker = (currentInn == inningsNum) && id == striker.id;
          final isCurrentNS = (currentInn == inningsNum) && id == nonStriker.id;
          final howOutStr = _howOutDisplay(id, outIds, bHowOut, striker, nonStriker, currentInn, inningsNum);

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          RichText(
                            text: TextSpan(
                              text: playerName(id),
                              style: TextStyle(
                                color: isCurrentStriker ? Colors.greenAccent : Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                              children: [
                                if (isCurrentStriker) const TextSpan(text: ' *', style: TextStyle(color: Colors.green)),
                                if (isCurrentNS) const TextSpan(text: ' †', style: TextStyle(color: Colors.white54)),
                              ],
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(howOutStr, style: const TextStyle(color: Colors.white38, fontSize: 11)),
                        ],
                      ),
                    ),
                    _scCol('$runs', Colors.white, bold: true),
                    _scCol('$bs', Colors.white70),
                    _scCol('$fours', Colors.lightBlueAccent.shade100),
                    _scCol('$sixes', Colors.orangeAccent),
                    _scCol(sr, Colors.white60, width: 52),
                  ],
                ),
              ),
              const Divider(color: Colors.white12, height: 1),
            ],
          );
        }),
        // Extras row
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          child: Row(children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Extras', style: TextStyle(color: Colors.white70, fontWeight: FontWeight.bold, fontSize: 13)),
                  const SizedBox(height: 2),
                  Text(
                    'W:${extras['wides']}  NB:${extras['noBalls']}  B:${extras['byes']}  LB:${extras['legByes']}',
                    style: const TextStyle(color: Colors.white38, fontSize: 11),
                  ),
                ],
              ),
            ),
            _scCol('$totalExtras', Colors.white70, bold: true),
            _scCol('', Colors.transparent), _scCol('', Colors.transparent),
            _scCol('', Colors.transparent), _scCol('', Colors.transparent, width: 52),
          ]),
        ),
        const Divider(color: Colors.white24, height: 1),
        // Total row
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          child: Row(children: [
            Expanded(
              child: Text(
                'TOTAL  $totalRuns/$totalWickets  ($overs.$balls ov)',
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
              ),
            ),
          ]),
        ),

        // Fall of Wickets
        if (fallOfWickets.isNotEmpty) ...[
          const Divider(color: Colors.white12, height: 1),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Fall of Wickets',
                  style: TextStyle(
                    color: Colors.white38,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.8,
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: fallOfWickets.map((f) {
                    return Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.06),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        '${f['n']}-${f['score']}  (${f['player']}, ${f['over']} ov)',
                        style: const TextStyle(color: Colors.white54, fontSize: 11),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        ],

        const SizedBox(height: 8),
      ],
    );
  }

  Widget _scorecardInningsBowling({
    required String label,
    required Map<int, Map<String, dynamic>> bwStats,
    required String Function(int) playerName,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: const Color(0xFF1B2C3E),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(label, style: const TextStyle(color: Colors.white70, fontWeight: FontWeight.bold, fontSize: 13)),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          child: Row(children: [
            Expanded(child: Text('Bowler', style: TextStyle(color: Colors.white38, fontSize: 11, fontWeight: FontWeight.bold))),
            _scCol('O', Colors.white38), _scCol('M', Colors.white38),
            _scCol('R', Colors.white38), _scCol('W', Colors.white38), _scCol('ECO', Colors.white38, width: 52),
          ]),
        ),
        const Divider(color: Colors.white12, height: 1),
        ...bwStats.entries.where((e) => e.key != 0).map((e) {
          final id = e.key;
          final s = e.value;
          final overs = s['overs'] as int;
          final bio = s['ballsInOver'] as int;
          final maidens = s['maidens'] as int;
          final runs = s['runs'] as int;
          final wickets = s['wickets'] as int;
          final totalOversF = overs + bio / 6;
          final eco = totalOversF > 0 ? (runs / totalOversF).toStringAsFixed(2) : '-';

          return Column(children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              child: Row(children: [
                Expanded(child: Text(playerName(id), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13))),
                _scCol('$overs.$bio', Colors.white70),
                _scCol('$maidens', Colors.white70),
                _scCol('$runs', Colors.white70),
                _scCol('$wickets', wickets > 0 ? Colors.orangeAccent : Colors.white70, bold: wickets > 0),
                _scCol(eco, Colors.white60, width: 52),
              ]),
            ),
            const Divider(color: Colors.white12, height: 1),
          ]);
        }),
        const SizedBox(height: 8),
      ],
    );
  }

  Widget _scCol(String text, Color color, {double width = 34, bool bold = false}) {
    return SizedBox(
      width: width,
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: TextStyle(color: color, fontSize: 12, fontWeight: bold ? FontWeight.bold : FontWeight.normal),
      ),
    );
  }

  String _howOutDisplay(
    int id,
    Set<int> outIds,
    Map<int, Map<String, dynamic>> bHowOut,
    Player striker,
    Player nonStriker,
    int currentInn,
    int inningsNum,
  ) {
    if (!outIds.contains(id)) {
      if (currentInn == inningsNum) {
        if (id == striker.id) return 'batting *';
        if (id == nonStriker.id) return 'not out';
      }
      return 'not out';
    }
    final h = bHowOut[id];
    if (h == null) return 'out';
    final type = h['type'] as String? ?? '';
    final fielder = h['fielder'] as String? ?? '';
    final bowler = h['bowler'] as String? ?? '';
    switch (type) {
      case 'Bowled': return 'b $bowler';
      case 'Caught': return fielder.isEmpty ? 'c & b $bowler' : 'c $fielder b $bowler';
      case 'Lbw': case 'LBW': return 'lbw b $bowler';
      case 'Stumped': return fielder.isEmpty ? 'st b $bowler' : 'st $fielder b $bowler';
      case 'Run out': return fielder.isEmpty ? 'run out' : 'run out ($fielder)';
      case 'Hit wicket': return 'hit wkt b $bowler';
      case 'Obstructing field': return 'obstructing field';
      case 'Hit ball twice': return 'hit ball twice';
      case 'Retired Hurt': return 'retired hurt';
      case 'Retired Out': return 'retired out';
      default: return type.toLowerCase();
    }
  }

  Widget _buildOversTab() {
    final ballsP = ref.watch(ballsProvider(widget.matchId));
    final playersP = ref.watch(matchPlayersProvider(widget.matchId));
    final configP = ref.watch(matchConfigProvider(widget.matchId));
    final stateP = ref.watch(matchStateProvider(widget.matchId));

    return ballsP.when(
      data: (balls) {
        if (balls.isEmpty) {
          return const Center(
            child: Text('No overs yet', style: TextStyle(color: Colors.white38)),
          );
        }

        final config = configP.value ?? {};
        final wideRun = config['wide_run'] as int? ?? 1;
        final noBallRun = config['no_ball_run'] as int? ?? 1;

        final Map<int, String> nameMap = {};
        final Map<int, int> teamMap = {};
        for (final p in playersP.value ?? []) {
          final id = p['id'] as int;
          nameMap[id] = p['name'] as String;
          teamMap[id] = p['team_id'] as int;
        }

        final inn1BatTeamId = stateP.value?.inn1BatTeamId;
        final inn1TeamName = inn1BatTeamId == 1 ? hostTeamName : visitorTeamName;
        final inn2TeamName = inn1BatTeamId == 1 ? visitorTeamName : hostTeamName;

        // Separate balls into innings
        final Map<int, List<Ball>> inn1Overs = {};
        final Map<int, List<Ball>> inn2Overs = {};
        for (final b in balls) {
          final batTeamId = b.batsmanId != null ? teamMap[b.batsmanId] : null;
          final isInn1 = inn1BatTeamId == null || batTeamId == null || batTeamId == inn1BatTeamId;
          (isInn1 ? inn1Overs : inn2Overs)
              .putIfAbsent(b.overNumber, () => [])
              .add(b);
        }

        final inn1OverNums = inn1Overs.keys.toList()..sort();
        final inn2OverNums = inn2Overs.keys.toList()..sort();
        // Inn2 over display resets to 1
        final inn2OverOffset = inn2OverNums.isNotEmpty ? inn2OverNums.first : 0;

        Widget inningsHeader(String label) => Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFF2E4172),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(label, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
            );

        Widget overCard(int overNum, int displayOver, List<Ball> overBalls) {
          int overRuns = 0, overWickets = 0, validBalls = 0;
          String? bowlerName;
          for (final b in overBalls) {
            int r = b.runs;
            if (b.isWide) r += wideRun;
            if (b.isNoBall) r += noBallRun;
            overRuns += r;
            if (b.isWicket) overWickets++;
            if (!b.isWide && !b.isNoBall) validBalls++;
            if (bowlerName == null && b.bowlerId != null) bowlerName = nameMap[b.bowlerId!];
          }
          final bool isMaiden = validBalls == 6 && overRuns == 0;

          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: AppColors.cardBackground,
              borderRadius: BorderRadius.circular(12),
              border: isMaiden ? Border.all(color: Colors.greenAccent.withValues(alpha: 0.35)) : null,
            ),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  child: Row(
                    children: [
                      Container(
                        width: 30, height: 30,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(color: Colors.white10, borderRadius: BorderRadius.circular(6)),
                        child: Text('$displayOver', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(bowlerName ?? '—', style: const TextStyle(color: Colors.white60, fontSize: 13), overflow: TextOverflow.ellipsis),
                      ),
                      if (isMaiden)
                        Container(
                          margin: const EdgeInsets.only(right: 8),
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(color: Colors.green.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(4)),
                          child: const Text('M', style: TextStyle(color: Colors.greenAccent, fontWeight: FontWeight.bold, fontSize: 11)),
                        ),
                      RichText(
                        text: TextSpan(
                          style: const TextStyle(fontSize: 14),
                          children: [
                            TextSpan(text: '$overRuns', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                            const TextSpan(text: ' runs', style: TextStyle(color: Colors.white38)),
                            if (overWickets > 0)
                              TextSpan(text: '  $overWickets W', style: const TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const Divider(color: Colors.white10, height: 1),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  child: Wrap(children: overBalls.map((b) => BallWidget(ball: b)).toList()),
                ),
              ],
            ),
          );
        }

        return ListView(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          children: [
            if (inn1OverNums.isNotEmpty) ...[
              inningsHeader('$inn1TeamName  •  1st Innings'),
              ...inn1OverNums.map((n) => overCard(n, n + 1, inn1Overs[n]!)),
            ],
            if (inn2OverNums.isNotEmpty) ...[
              const SizedBox(height: 8),
              inningsHeader('$inn2TeamName  •  2nd Innings'),
              ...inn2OverNums.map((n) => overCard(n, n - inn2OverOffset + 1, inn2Overs[n]!)),
            ],
          ],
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

  bool _computeIsMatchComplete(MatchStateData? state) {
    if (state == null || state.currentInnings != 2 || state.target == null) return false;
    final config = state.matchConfig;
    final oversLimit = config['overs'] as int? ?? 20;
    final playersLimit = config['players_per_side'] as int? ?? 11;
    final lastManStands = (config['last_man_stands'] as int? ?? 0) == 1;
    final wicketLimit = lastManStands ? playersLimit : playersLimit - 1;
    return state.totalRuns >= state.target! ||
        state.totalBalls >= oversLimit * 6 ||
        state.totalWickets >= wicketLimit;
  }

  Widget _buildMatchCompleteBanner(MatchStateData state) {
    final inn1TeamName = state.inn1BatTeamId == 1 ? hostTeamName : visitorTeamName;
    final inn2TeamName = state.inn1BatTeamId == 1 ? visitorTeamName : hostTeamName;

    // Compute result string
    final target = state.target ?? 0;
    final isTie = state.totalRuns == target - 1;
    String resultText;
    if (isTie) {
      resultText = 'Match Tied!';
    } else if (state.totalRuns >= target) {
      final config = state.matchConfig;
      final playersLimit = config['players_per_side'] as int? ?? 11;
      final lastManStands = (config['last_man_stands'] as int? ?? 0) == 1;
      final wicketLimit = lastManStands ? playersLimit : playersLimit - 1;
      final wkts = wicketLimit - state.totalWickets;
      resultText = '$inn2TeamName won by $wkts wicket${wkts != 1 ? "s" : ""}';
    } else {
      final diff = (target - 1) - state.totalRuns;
      resultText = '$inn1TeamName won by $diff run${diff != 1 ? "s" : ""}';
    }

    final inn1OvC = state.firstInningsBalls ~/ 6;
    final inn1OvB = state.firstInningsBalls % 6;
    final inn2OvC = state.secondInningsBalls ~/ 6;
    final inn2OvB = state.secondInningsBalls % 6;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFFBC02D).withValues(alpha: 0.4)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.emoji_events, color: Color(0xFFFBC02D), size: 36),
          const SizedBox(height: 10),
          Text(
            resultText,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 17),
          ),
          const SizedBox(height: 14),
          _scoreRow(inn1TeamName, '${state.firstInningsRuns}/${state.firstInningsWickets}  ($inn1OvC.$inn1OvB ov)'),
          const SizedBox(height: 6),
          _scoreRow(inn2TeamName, '${state.secondInningsRuns}/${state.secondInningsWickets}  ($inn2OvC.$inn2OvB ov)'),
          const SizedBox(height: 16),
          const Text(
            'Tap Scorecard tab to view full details',
            style: TextStyle(color: Colors.white38, fontSize: 12),
          ),
        ],
      ),
    );
  }

  /// Undoes the last recorded ball.
  /// If [crossInningsAllowed] is false (default), blocks undoing an inn1 ball
  /// once the 2nd innings is active.
  Future<void> _performUndo({bool crossInningsAllowed = false}) async {
    final balls = await DBBalls.instance.getBallsByMatch(widget.matchId);
    if (balls.isEmpty) return;

    // Guard: once inn2 is active (battingTeamId switched), block undoing inn1 balls.
    // Uses battingTeamId (local state, updated synchronously) — more reliable than
    // reading matchStateProvider which may be loading.
    if (!crossInningsAllowed) {
      final lastBall = balls.last;
      final allPlayers = [...team1Players, ...team2Players];
      final lastBatsman = allPlayers.firstWhere(
        (p) => p.id == lastBall.batsmanId,
        orElse: () => const Player(name: ''),
      );
      // lastBatsman.teamId != battingTeamId means the last ball is from the
      // previous innings — block the undo.
      if (lastBatsman.id != null && lastBatsman.teamId != null && lastBatsman.teamId != battingTeamId) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Cannot undo into 1st innings')),
          );
        }
        return;
      }
    }

    await DBBalls.instance.deleteLastBall(widget.matchId);
    final remaining = await DBBalls.instance.getBallsByMatch(widget.matchId);
    if (!mounted) return;
    await _refreshTeamPlayers();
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

  Future<void> _refreshTeamPlayers() async {
    if (hostTeamId == 0 || visitorTeamId == 0) return;
    final t1 = await DBBalls.instance.getPlayersByTeam(hostTeamId);
    final t2 = await DBBalls.instance.getPlayersByTeam(visitorTeamId);
    if (mounted) {
      setState(() {
        team1Players = t1.map((e) => Player.fromMap(e as Map<String, dynamic>)).toList();
        team2Players = t2.map((e) => Player.fromMap(e as Map<String, dynamic>)).toList();
      });
    }
  }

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
      return await DBBalls.instance.insertPlayerByName(name.trim(), teamId);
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

    // Team name helpers (derived from who batted first in ball history)
    final inn1TeamName = matchState.inn1BatTeamId == 1 ? hostTeamName : visitorTeamName;
    final inn2TeamName = matchState.inn1BatTeamId == 1 ? visitorTeamName : hostTeamName;

    if (matchState.currentInnings == 1 && (isOverLimitReached || isWicketLimitReached)) {
      _showInningsBreakDialog(currentTotalRuns + 1, matchState);
    } else if (matchState.currentInnings == 2 && target != null) {
      if (currentTotalRuns >= target) {
        final wkts = wicketLimit - currentTotalWickets;
        _showMatchOverDialog(
          '$inn2TeamName won by $wkts wicket${wkts != 1 ? "s" : ""}',
          matchState: matchState,
          inn1TeamName: inn1TeamName,
          inn2TeamName: inn2TeamName,
        );
      } else if (isOverLimitReached || isWicketLimitReached) {
        final diff = (target - 1) - currentTotalRuns;
        if (diff == 0) {
          _showMatchOverDialog(
            'Match Tied!',
            matchState: matchState,
            inn1TeamName: inn1TeamName,
            inn2TeamName: inn2TeamName,
          );
        } else {
          _showMatchOverDialog(
            '$inn1TeamName won by $diff run${diff != 1 ? "s" : ""}',
            matchState: matchState,
            inn1TeamName: inn1TeamName,
            inn2TeamName: inn2TeamName,
          );
        }
      }
    }
  }

  void _tryShowPendingInningsBreak() {
    if (!_inningsBreakPending) return;
    final state = ref.read(matchStateProvider(widget.matchId)).value;
    if (state == null) return;
    _inningsBreakPending = false;
    if (state.currentInnings == 1) {
      _showInningsBreakDialog(state.firstInningsRuns + 1, state);
    } else {
      _clearInningsBreakPending();
    }
  }

  Future<void> _clearInningsBreakPending() async {
    final db = await DBBalls.instance.database;
    await db.update('matches', {'innings_break_pending': 0},
        where: 'id = ?', whereArgs: [widget.matchId]);
  }

  void _showInningsBreakDialog(int target, MatchStateData state) async {
    final db = await DBBalls.instance.database;
    await db.update('matches', {'innings_break_pending': 1},
        where: 'id = ?', whereArgs: [widget.matchId]);
    if (!mounted) return;

    final allPlayers = [...team1Players, ...team2Players];
    String pName(int id) => allPlayers
        .firstWhere((p) => p.id == id, orElse: () => Player(id: id, name: 'Player', teamId: 0))
        .name;

    final inn1TeamName = state.inn1BatTeamId == 1 ? hostTeamName : visitorTeamName;
    final inn2TeamName = state.inn1BatTeamId == 1 ? visitorTeamName : hostTeamName;

    // Top scorer in inn1
    int topRuns = 0; String topScorerStr = '—';
    for (var e in state.inn1BatsmanStats.entries) {
      final r = e.value['runs'] as int;
      if (r > topRuns) {
        topRuns = r;
        topScorerStr = '${pName(e.key)}  $r (${e.value['balls']})';
      }
    }

    // Top wicket-taker in inn1
    int topWkts = 0; String topBowlerStr = '—';
    for (var e in state.inn1BowlerStats.entries) {
      final w = e.value['wickets'] as int;
      if (w > topWkts) {
        topWkts = w;
        topBowlerStr = '${pName(e.key)}  $w/${e.value['runs']}';
      }
    }

    final overC = state.firstInningsBalls ~/ 6;
    final ballC = state.firstInningsBalls % 6;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => PopScope(
        canPop: false,
        child: AlertDialog(
          backgroundColor: AppColors.cardBackground,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Row(children: [
            const Icon(Icons.sports_cricket, color: Color(0xFFFBC02D), size: 20),
            const SizedBox(width: 8),
            Text('Innings Break', style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.bold)),
          ]),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Inn1 score card
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.06),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(inn1TeamName, style: const TextStyle(color: Colors.white70, fontWeight: FontWeight.bold)),
                    Text(
                      '${state.firstInningsRuns}/${state.firstInningsWickets}  ($overC.$ballC ov)',
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              if (topRuns > 0) _infoRow(Icons.person, 'Top Scorer', topScorerStr),
              if (topRuns > 0) const SizedBox(height: 5),
              if (topWkts > 0) _infoRow(Icons.sports_baseball, 'Best Bowler', topBowlerStr),
              if (topWkts > 0) const SizedBox(height: 12),
              // Target
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: Colors.orangeAccent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '$inn2TeamName need $target to win',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.orangeAccent, fontWeight: FontWeight.bold, fontSize: 15),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () async {
                await _clearInningsBreakPending();
                if (context.mounted) Navigator.pop(context);
                await _performUndo(crossInningsAllowed: true);
              },
              child: const Text('Undo & Continue', style: TextStyle(color: Colors.white38)),
            ),
            TextButton(
              onPressed: () async {
                await _clearInningsBreakPending();
                if (context.mounted) Navigator.pop(context);
                _setupSecondInnings();
              },
              child: const Text('Start 2nd Innings  ▶', style: TextStyle(color: Colors.orangeAccent, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _infoRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, size: 13, color: Colors.white38),
        const SizedBox(width: 6),
        Text('$label: ', style: const TextStyle(color: Colors.white38, fontSize: 12)),
        Expanded(
          child: Text(value, style: const TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.w600), overflow: TextOverflow.ellipsis),
        ),
      ],
    );
  }

  Future<void> _setupSecondInnings() async {
     int newBatTeamId = bowlingTeamId; 
     int newBowlTeamId = battingTeamId; 

     List<Player> newBatters = newBatTeamId == hostTeamId ? team1Players : team2Players;
     List<Player> newBowlers = newBowlTeamId == hostTeamId ? team1Players : team2Players;

     int? sId, nsId, bId;
     String sName = "Striker";
     String nsName = "Non-Striker";
     String bName = "Bowler";

     final strikerDialogRes = await _showNextBatsmanDialog(newBatters, title: "Select Striker for 2nd Innings", teamId: newBatTeamId);
     if (strikerDialogRes != null) {
         sId = strikerDialogRes.id;
         sName = strikerDialogRes.name;
     }

     // Refresh in case a new player was added
     await _refreshTeamPlayers();
     newBatters = newBatTeamId == hostTeamId ? team1Players : team2Players;

     final nonStrikerDialogRes = await _showNextBatsmanDialog(newBatters.where((p) => p.id != sId).toList(), title: "Select Non-Striker for 2nd Innings", teamId: newBatTeamId);
     if (nonStrikerDialogRes != null) {
         nsId = nonStrikerDialogRes.id;
         nsName = nonStrikerDialogRes.name;
     }

     final bowlerDialogRes = await _showNextBowlerDialog(newBowlers, title: "Select Bowler for 2nd Innings", teamId: newBowlTeamId);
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

  void _showMatchOverDialog(
    String result, {
    MatchStateData? matchState,
    String inn1TeamName = '',
    String inn2TeamName = '',
  }) {
    final isTie = result.toLowerCase().contains('tied');
    final resultColor = isTie ? Colors.orangeAccent : Colors.greenAccent;

    final inn1OvC = (matchState?.firstInningsBalls ?? 0) ~/ 6;
    final inn1OvB = (matchState?.firstInningsBalls ?? 0) % 6;
    final inn2OvC = (matchState?.secondInningsBalls ?? 0) ~/ 6;
    final inn2OvB = (matchState?.secondInningsBalls ?? 0) % 6;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.cardBackground,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(children: [
          Icon(isTie ? Icons.handshake : Icons.emoji_events, color: const Color(0xFFFBC02D), size: 22),
          const SizedBox(width: 8),
          Text('Match Over', style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.bold)),
        ]),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Result
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 14),
              decoration: BoxDecoration(
                color: resultColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                result,
                textAlign: TextAlign.center,
                style: TextStyle(color: resultColor, fontSize: 17, fontWeight: FontWeight.bold),
              ),
            ),
            // Scorecard summary
            if (matchState != null) ...[
              const SizedBox(height: 14),
              _scoreRow(inn1TeamName.isEmpty ? '1st Innings' : inn1TeamName,
                  '${matchState.firstInningsRuns}/${matchState.firstInningsWickets}  ($inn1OvC.$inn1OvB ov)'),
              const SizedBox(height: 6),
              _scoreRow(inn2TeamName.isEmpty ? '2nd Innings' : inn2TeamName,
                  '${matchState.secondInningsRuns}/${matchState.secondInningsWickets}  ($inn2OvC.$inn2OvB ov)'),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              await _performUndo(); // last ball is inn2, guard safe
            },
            child: const Text('Undo & Continue', style: TextStyle(color: Colors.white38)),
          ),
          TextButton(
            onPressed: () { Navigator.pop(context); Navigator.pop(context); },
            child: const Text('Finish', style: TextStyle(color: Colors.greenAccent, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  Widget _scoreRow(String team, String score) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(team, style: const TextStyle(color: Colors.white60, fontSize: 13, fontWeight: FontWeight.w600), overflow: TextOverflow.ellipsis),
        Text(score, style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold)),
      ],
    );
  }
}
