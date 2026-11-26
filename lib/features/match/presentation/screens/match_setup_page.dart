import 'package:cricket_scoring/core/utils/common_utils.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/database/db_balls.dart';
import '../../../../core/utils/colors.dart';
import '../../data/models/player_model.dart';
import '../provider/current_players_provider.dart';
import '../../../home/presentation/provider/match_history_provider.dart';
import '../../../tournament/data/models/fixture_model.dart';
import '../../../tournament/presentation/providers/fixture_list_provider.dart';

class MatchSetupPage extends ConsumerStatefulWidget {
  final int? tournamentId;
  final Fixture? presetFixture;
  final String? presetTeamAName;
  final String? presetTeamBName;

  const MatchSetupPage({
    super.key,
    this.tournamentId,
    this.presetFixture,
    this.presetTeamAName,
    this.presetTeamBName,
  });

  @override
  ConsumerState<MatchSetupPage> createState() => _MatchSetupPageState();
}

class _MatchSetupPageState extends ConsumerState<MatchSetupPage> {
  final TextEditingController _teamAController = TextEditingController();
  final TextEditingController _teamBController = TextEditingController();
  final TextEditingController _oversController = TextEditingController();
  final TextEditingController _playersController = TextEditingController();

  final FocusNode _teamAFocus = FocusNode();
  final FocusNode _teamBFocus = FocusNode();
  final FocusNode _oversFocus = FocusNode();
  final FocusNode _playersFocus = FocusNode();


  final PageController _pageController = PageController();
  int _currentStep = 0;

  // Step 1: Rules State
  String teamAErrorText = "";
  String teamBErrorText = "";
  String oversErrorText = "";
  String playersErrorText = "";
  String matchType = "Overs"; // "Overs", "Test Match"
  int overs = 20;
  int maxOvers = 50;
  int playersPerSide = 11;
  int maxPlayersPerSide = 15;
  int wideRun = 1;
  int? wideRunCustomValue;
  int noBallRun = 1;
  int? noBallRunCustomValue;
  bool lastManStands = false;

  // Step 2: Toss State
  String? tossWinner; // "Host", "Visitor"
  String? electedTo; // "Bat", "Bowl"

  // Step 3: Player Selection State
  final TextEditingController _strikerController = TextEditingController();
  final TextEditingController _nonStrikerController = TextEditingController();
  final TextEditingController _bowlerController = TextEditingController();

  FocusNode _strikerFocus = FocusNode();
  FocusNode _nonStrikerFocus = FocusNode();
  FocusNode _bowlerFocus = FocusNode();


  String strikerErrorText = "";
  String nonStrikerErrorText = "";
  String bowlerErrorText = "";

  @override
  void initState() {
    super.initState();
    _oversController.text = overs.toString();
    _playersController.text = playersPerSide.toString();
    if (widget.presetTeamAName != null) _teamAController.text = widget.presetTeamAName!;
    if (widget.presetTeamBName != null) _teamBController.text = widget.presetTeamBName!;
  }

  bool get _isFixtureMatch => widget.presetFixture != null;

  @override
  void dispose() {
    _pageController.dispose();
    _strikerController.dispose();
    _nonStrikerController.dispose();
    _bowlerController.dispose();
    super.dispose();
  }

  void _nextStep() {
    if (_currentStep == 0) {
      if (commonUtils.isNullOrEmpty(_teamAController.text)) {
        _showErrorMessage(_teamAFocus, "Please enter the team A name",(value) {
          setState(() {
            teamAErrorText = value;
          });
        });
        return;
      }
      if (commonUtils.isNullOrEmpty(_teamBController.text)) {
        _showErrorMessage(_teamBFocus, "Please enter the team B name", (value) {
          setState(() {
            teamBErrorText = value;
          });
        });
        return;
      }
      if (commonUtils.isNullOrEmpty(_oversController.text)) {
        _showErrorMessage(_oversFocus, "Please set the overs count", (value) {
          setState(() {
            oversErrorText = value;
          });
        });
        return;
      }
      if (commonUtils.isNullOrEmpty(_playersController.text)) {
        _showErrorMessage(_playersFocus, "Please set the players count", (value) {
        setState(() {
        playersErrorText = value;
        });
        });
        return;
      }
    } else if (_currentStep == 1) {
      if (commonUtils.isNullOrEmpty(tossWinner)) {
        commonUtils.toast("Please select the toss winner");
        return;
      }
      if (commonUtils.isNullOrEmpty(electedTo)) {
        commonUtils.toast("Please select bat or bowl");
        return;
      }
    }
    else if (_currentStep == 2) {
      if (commonUtils.isNullOrEmpty(_strikerController.text)) {
        _showErrorMessage(_strikerFocus, "Please enter the striker name", (value) {
          setState(() {
            strikerErrorText = value;
          });
        });
        return;
      }
      if (commonUtils.isNullOrEmpty(_nonStrikerController.text)) {
        _showErrorMessage(_nonStrikerFocus, "Please enter the non-striker name", (value) {
          setState(() {
            nonStrikerErrorText = value;
          });
        });
        return;
      }
      if (commonUtils.isNullOrEmpty(_bowlerController.text)) {
        _showErrorMessage(_bowlerFocus, "Please enter the bowler name", (value) {
          setState(() {
            bowlerErrorText = value;
          });
        });
        return;
      }
    }
    if (_currentStep < 2) {
      setState(() => _currentStep++);
      _pageController.animateToPage(
        _currentStep,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    } else {
      _startMatch();
    }
  }

  void _showErrorMessage(FocusNode focusNode, String error, Function(String) updateError) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      focusNode.requestFocus();
    });
    updateError(error);
  }

  Future<void> _startMatch() async {
    final hostTeamName = _teamAController.text.trim();
    final visitorTeamName = _teamBController.text.trim();

    // 1. Resolve team IDs — reuse the fixture's tournament teams directly
    // when launched from a fixture, otherwise get-or-create by name.
    final int hostTeamId;
    final int visitorTeamId;
    if (_isFixtureMatch) {
      hostTeamId = widget.presetFixture!.teamAId!;
      visitorTeamId = widget.presetFixture!.teamBId!;
    } else {
      hostTeamId = await DBBalls.instance.getOrAddTeam(hostTeamName);
      visitorTeamId = await DBBalls.instance.getOrAddTeam(visitorTeamName);
    }

    // Determine Team IDs and Roles
    bool hostBatting =
        (tossWinner == "Host" && electedTo == "Bat") ||
        (tossWinner == "Visitor" && electedTo == "Bowl");
    int batTeamId = hostBatting ? hostTeamId : visitorTeamId;
    int bowlTeamId = hostBatting ? visitorTeamId : hostTeamId;

    // 2. Insert Initial Players using unique team IDs
    String strikerName =
        _strikerController.text.isNotEmpty
            ? _strikerController.text
            : "Striker";
    String nonStrikerName =
        _nonStrikerController.text.isNotEmpty
            ? _nonStrikerController.text
            : "Non-Striker";
    String bowlerName =
        _bowlerController.text.isNotEmpty ? _bowlerController.text : "Bowler";

    final sId = await DBBalls.instance.insertPlayerByName(strikerName, batTeamId);
    final nsId = await DBBalls.instance.insertPlayerByName(nonStrikerName, batTeamId);
    final bId = await DBBalls.instance.insertPlayerByName(bowlerName, bowlTeamId);

    // 3. Prepare Match Data
    final matchData = {
      'host_team': hostTeamName,
      'visitor_team': visitorTeamName,
      'host_team_id': hostTeamId,
      'visitor_team_id': visitorTeamId,
      'match_type': matchType,
      'overs': overs,
      'players_per_side': playersPerSide,
      'wide_run': wideRun,
      'no_ball_run': noBallRun,
      'last_man_stands': lastManStands ? 1 : 0,
      'toss_winner': tossWinner ?? "Host",
      'elected_to': electedTo ?? "Bat",
      'inn1_striker_id': sId,
      'inn1_non_striker_id': nsId,
      'inn1_bowler_id': bId,
      if (widget.tournamentId != null) 'tournament_id': widget.tournamentId,
      if (widget.presetFixture?.id != null) 'fixture_id': widget.presetFixture!.id,
    };

    // 2. Insert Match
    final matchId = await DBBalls.instance.insertMatch(matchData);
    ref.invalidate(matchHistoryProvider);

    // Link the fixture back to this match so "Continue Match" works and
    // the fixture list shows it as Live.
    if (_isFixtureMatch && widget.tournamentId != null) {
      await ref.read(fixtureListProvider(widget.tournamentId!).notifier).updateFixture(
            widget.presetFixture!.copyWith(status: 'Live', matchId: matchId),
          );
    }

    // 5. Initialize Players Provider (using the IDs we just got)
    ref
        .read(currentPlayersProvider.notifier)
        .setInitialPlayers(
          Player(id: sId, name: strikerName, teamId: batTeamId),
          Player(id: nsId, name: nonStrikerName, teamId: batTeamId),
          Player(id: bId, name: bowlerName, teamId: bowlTeamId),
        );

    // 6. Navigate
    if (mounted) {
      context.pushReplacement('/match', extra: matchId);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      appBar: AppBar(
        backgroundColor: const Color(0xFF2E4172),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          "Casual Match",
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
      ),
      body: Column(
        children: [
          _buildStepper(),
          Expanded(
            child: PageView(
              controller: _pageController,
              physics: const NeverScrollableScrollPhysics(),
              children: [
                _buildRulesStep(),
                _buildTossStep(),
                _buildPlayerSelectionStep(),
              ],
            ),
          ),
          _buildBottomButton(),
        ],
      ),
    );
  }

  Widget _buildStepper() {
    return Container(
      color: const Color(0xFF2E4172),
      padding: const EdgeInsets.symmetric(vertical: 20),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _buildStepCircle(1, "Rules", _currentStep >= 0),
          _buildStepLine(_currentStep >= 1),
          _buildStepCircle(2, "Toss", _currentStep >= 1),
          _buildStepLine(_currentStep >= 2),
          _buildStepCircle(3, "Players", _currentStep >= 2),
        ],
      ),
    );
  }

  Widget _buildStepCircle(int step, String label, bool isActive) {
    return Column(
      children: [
        Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: isActive ? const Color(0xFFFBC02D) : Colors.white24,
            boxShadow:
                isActive
                    ? [
                      BoxShadow(
                        color: const Color(0xFFFBC02D).withValues(alpha: 0.5),
                        blurRadius: 10,
                      ),
                    ]
                    : null,
          ),
          alignment: Alignment.center,
          child: Text(
            step.toString(),
            style: TextStyle(
              color: isActive ? Colors.black : Colors.white70,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            color: isActive ? Colors.white : Colors.white38,
            fontSize: 10,
          ),
        ),
      ],
    );
  }

  Widget _buildStepLine(bool isActive) {
    return Container(
      width: 50,
      height: 2,
      margin: const EdgeInsets.only(left: 10, right: 10, bottom: 15),
      color: isActive ? const Color(0xFFFBC02D) : Colors.white24,
    );
  }

  Widget _buildRulesStep() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionHeader("TEAMS"),
          _buildTeamInput(_teamAController, _teamAFocus, "Team A", teamAErrorText, (value) {
            setState(() {
              teamAErrorText = "";
            });
          }, readOnly: _isFixtureMatch),
          const SizedBox(height: 12),
          _buildTeamInput(_teamBController, _teamBFocus, "Team B", teamBErrorText, (value) {
            setState(() {
              teamBErrorText = "";
            });
          }, readOnly: _isFixtureMatch),
          const SizedBox(height: 24),

          _buildSectionHeader("MATCH TYPE"),
          _buildToggleButtons(
            ["Overs", "Test Match"],
            matchType,
            (val) => setState(() => matchType = val),
          ),
          const SizedBox(height: 24),

          if (matchType.contains("Overs")) ...[
            _buildSectionHeader("OVERS"),
            _buildCounter(
              overs,
              "overs",
              maxOvers,
              _oversController,
              _oversFocus,
              oversErrorText,
                  (newValue) {
                setState(() {
                  oversErrorText = "";
                  overs = newValue;
                  _oversController.text = overs.toString();
                });
              },
            ),

            // CounterField(value: overs, hint: 20,max: maxOvers,onChanged: (val) => setState(() => overs = val)),
            const SizedBox(height: 24),
          ],

          _buildSectionHeader("PLAYER PER SIDE"),
          _buildCounter(
            playersPerSide,
            "players",
            maxPlayersPerSide,
            _playersController,
            _playersFocus,
            playersErrorText,
                (newValue) {
              setState(() {
                playersErrorText = "";
                playersPerSide = newValue;
                _playersController.text = playersPerSide.toString();
              });
            },
          ),
          // CounterField(value: playersPerSide, hint: 11,max: maxPlayersPerSide, onChanged: (val) => setState(() => playersPerSide = val)),
          const SizedBox(height: 24),

          _buildSectionHeader("EXTRAS & RULES"),
          _buildRuleItem(
            "Wide Run",
            wideRun,
            wideRunCustomValue,
                (val) => setState(() => wideRun = val),
                (custom) => setState(() => wideRunCustomValue = custom),
          ),
          _buildRuleItem(
            "No Ball Run",
            noBallRun,
            noBallRunCustomValue,
                (val) => setState(() => noBallRun = val),
                (custom) => setState(() => noBallRunCustomValue = custom),
          ),
          const SizedBox(height: 12),
          _buildSwitchItem(
            "Last Man Stands",
            lastManStands,
            (val) => setState(() => lastManStands = val),
          ),
        ],
      ),
    );
  }

  Widget _buildTossStep() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: const Color(0xFF1B222E),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildTeamAvatar(
                  _teamAController.text.isNotEmpty
                      ? _teamAController.text[0]
                      : "",
                  _teamAController.text,
                  "TEAM 1",
                ),
                const Text(
                  "VS",
                  style: TextStyle(
                    color: Colors.white38,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                _buildTeamAvatar(
                  _teamBController.text.isNotEmpty
                      ? _teamBController.text[0]
                      : "",
                  _teamBController.text,
                  "TEAM 2",
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _buildSmallChip("$overs Overs"),
              _buildSmallChip("$playersPerSide Players"),
              _buildSmallChip("$wideRun Wide Run"),
              _buildSmallChip("$noBallRun No Ball Run"),
            ],
          ),
          const SizedBox(height: 32),
          _buildSectionHeader("TOSS DETAILS"),
          const Text(
            "Who won the toss?",
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _buildTossBtn(
                _teamAController.text,
                tossWinner == "Host",
                () => setState(() => tossWinner = "Host"),
              ),
              const SizedBox(width: 12),
              _buildTossBtn(
                _teamBController.text,
                tossWinner == "Visitor",
                () => setState(() => tossWinner = "Visitor"),
              ),
            ],
          ),
          const SizedBox(height: 24),
          const Text(
            "Elected to",
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _buildElectionBtn(
                Icons.sports_cricket,
                "Bat",
                electedTo == "Bat",
                () => setState(() => electedTo = "Bat"),
              ),
              const SizedBox(width: 12),
              _buildElectionBtn(
                Icons.sports_baseball,
                "Bowl",
                electedTo == "Bowl",
                () => setState(() => electedTo = "Bowl"),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTeamAvatar(String initial, String name, String label) {
    return Column(
      children: [
        CircleAvatar(
          radius: 35,
          backgroundColor: Colors.purple.withValues(alpha: 0.2),
          child: Text(
            initial,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          label,
          style: const TextStyle(color: Colors.white38, fontSize: 10),
        ),
        Text(
          name,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  Widget _buildSmallChip(String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFF1B222E),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: const TextStyle(color: Colors.white70, fontSize: 12),
      ),
    );
  }

  Widget _buildTossBtn(String label, bool isSelected, VoidCallback onTap) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 16),
          decoration: BoxDecoration(
            color:
                isSelected ? const Color(0xFF2E4172) : const Color(0xFF1B222E),
            borderRadius: BorderRadius.circular(12),
            border: isSelected ? Border.all(color: Colors.blueAccent) : null,
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              color: isSelected ? Colors.white : Colors.white38,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildElectionBtn(
    IconData icon,
    String label,
    bool isSelected,
    VoidCallback onTap,
  ) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 16),
          decoration: BoxDecoration(
            color:
                isSelected ? const Color(0xFF2E4172) : const Color(0xFF1B222E),
            borderRadius: BorderRadius.circular(12),
            border: isSelected ? Border.all(color: Colors.blueAccent) : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                color: isSelected ? Colors.white : Colors.white38,
                size: 20,
              ),
              const SizedBox(width: 8),
              Text(
                label,
                style: TextStyle(
                  color: isSelected ? Colors.white : Colors.white38,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPlayerSelectionStep() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "Striker Name",
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          _buildPlayerInput(
            _strikerController,
              _strikerFocus,
            "Enter Striker Name",
            strikerErrorText,
            Icons.sports_cricket,
              TextInputAction.next,
              (value) {
                setState(() {
                  strikerErrorText = "";
                });
              }
          ),
          const SizedBox(height: 24),
          const Text(
            "Non-Striker Name",
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          _buildPlayerInput(
            _nonStrikerController,
            _nonStrikerFocus,
            "Enter Non-Striker Name",
            nonStrikerErrorText,
            Icons.people,
              TextInputAction.next,
              (value) {
                setState(() {
                  nonStrikerErrorText = "";
                });
              }
          ),
          const SizedBox(height: 24),
          const Text(
            "Bowler Name",
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          _buildPlayerInput(
            _bowlerController,
            _bowlerFocus,
            "Enter Bowler Name",
            bowlerErrorText,
            Icons.sports_baseball,
              TextInputAction.done,
              (value) {
                setState(() {
                  bowlerErrorText = "";
              });
              }
          ),
        ],
      ),
    );
  }

  Widget _buildPlayerInput(
    TextEditingController controller,
    FocusNode focusNode,
    String hint,
    String errorText,
    IconData icon,
      TextInputAction action,
      Function(String) onChanged
  ) {

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
    children: [
    Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFF1B222E),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color:
          errorText.isNotEmpty ? Colors.redAccent : Colors.transparent,
          width: 1.5,
        ),
    boxShadow:
    errorText.isNotEmpty
    ? [
    BoxShadow(
    color: Colors.redAccent.withOpacity(0.3),
    blurRadius: 6,
    spreadRadius: 1,
    ),
    ] : []
        ),
      child: TextField(
        controller: controller,
        focusNode: focusNode,
        textInputAction: action,
        textCapitalization: TextCapitalization.words,
        style: const TextStyle(color: Colors.white),
        decoration: InputDecoration(
          icon: Icon(icon, color: Colors.white24),
          hintText: hint,
          hintStyle: const TextStyle(color: Colors.white24),
          border: InputBorder.none,
        ),
        onChanged: onChanged,
      ),
      ),
    if (errorText.isNotEmpty)
    Padding(
    padding: const EdgeInsets.only(left: 12, top: 6),
    child: Text(
    errorText,
    style: const TextStyle(color: Colors.redAccent, fontSize: 12),
    ),
    )
    ],
    );
  }

  // label over Text by Vijay

  /*Widget _textField(
      BuildContext context, {
        required TextEditingController ctrl,
        required String label,
        required IconData icon,
        required TextInputAction action,
      }) {
    return TextFormField(
      controller: ctrl,
      textInputAction: action,
      style: TextStyle(color: colors.primary, fontSize: 14),
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: Colors.white24, size: 20),
      ),
      validator: (v) =>
      v == null || v.trim().isEmpty ? '$label is required' : null,
    );
  }*/

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        title,
        style: const TextStyle(
          color: Colors.white54,
          fontSize: 12,
          fontWeight: FontWeight.bold,
          letterSpacing: 1.2,
        ),
      ),
    );
  }

  Widget _buildTeamInput(
    TextEditingController controller,
    FocusNode focusNode,
    String hint,
    String errorText,
    Function(String) onChanged, {
    bool readOnly = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          decoration: BoxDecoration(
            color: const Color(0xFF1B222E),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color:
                  errorText.isNotEmpty ? Colors.redAccent : Colors.transparent,
              width: 1.5,
            ),
            boxShadow:
                errorText.isNotEmpty
                    ? [
                      BoxShadow(
                        color: Colors.redAccent.withOpacity(0.3),
                        blurRadius: 6,
                        spreadRadius: 1,
                      ),
                    ]
                    : [],
          ),
          child: TextField(
            controller: controller,
            focusNode: focusNode,
            readOnly: readOnly,
            textCapitalization: TextCapitalization.words,
            style: TextStyle(color: readOnly ? Colors.white54 : Colors.white),
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: const TextStyle(color: Colors.white38),
              border: InputBorder.none,
              suffixIcon: readOnly ? const Icon(Icons.lock_outline, color: Colors.white24, size: 16) : null,
            ),
            onChanged: onChanged,
          ),
        ),

        if (errorText.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(left: 12, top: 6),
            child: Text(
              errorText,
              style: const TextStyle(color: Colors.redAccent, fontSize: 12),
            ),
          ),
      ],
    );
  }

  Widget _buildNumberInput(
      TextEditingController controller,
      FocusNode focusNode,
      String hint,
      String errorText,
      int max,
      Function(String) onChanged,
      ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          height: 50,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: const Color(0xFF1B222E),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: errorText.isNotEmpty
                  ? Colors.redAccent
                  : Colors.transparent,
              width: 1.5,
            ),
            boxShadow: errorText.isNotEmpty
                ? [
              BoxShadow(
                color: Colors.redAccent.withOpacity(0.3),
                blurRadius: 6,
                spreadRadius: 1,
              ),
            ]
                : [],
          ),
          child: TextField(
            controller: controller,
            focusNode: focusNode,
            keyboardType: TextInputType.number,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
            decoration: const InputDecoration(
              hintText: '',
              border: InputBorder.none,
            ).copyWith(
              hintText: hint,
              hintStyle: const TextStyle(color: Colors.white38),
            ),
            onChanged: (text) {
              if (text.isEmpty) {
                return; // allow user to clear field
              }

              final parsed = int.tryParse(text);
              if (parsed == null) return;

              if (parsed > max) {
                controller.text = max.toString();
                controller.selection = TextSelection.collapsed(
                  offset: controller.text.length,
                );
              }

              onChanged(controller.text);
            },
          ),
        ),

        if (errorText.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(left: 12, top: 6),
            child: Text(
              errorText,
              style: const TextStyle(
                color: Colors.redAccent,
                fontSize: 12,
              ),
            ),
          ),
      ],
    );
  }

  /*Widget _buildTeamInput(TextEditingController controller, String hint, String errorText) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          decoration: BoxDecoration(
            color: const Color(0xFF1B222E),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: commonUtils.isNullOrEmpty(errorText) ? Colors.redAccent : Colors.transparent,
              width: 1.5,
            ),
            boxShadow: commonUtils.isNullOrEmpty(errorText)
                ?
            [
              BoxShadow(
                color: Colors.redAccent.withOpacity(0.3),
                blurRadius: 6,
                spreadRadius: 1,
              )
            ] : []
          ),
          child: TextField(
            controller: controller,
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: const TextStyle(color: Colors.white38),
              border: InputBorder.none,
            ),
            onChanged: (value) {
              setState(() {
                errorText = "";
              });
            },
          ),
        ),

        // 👇 Optional error text (like small red text)
        if (commonUtils.isNullOrEmpty(errorText))
          Padding(
            padding: const EdgeInsets.only(left: 12, top: 6),
            child: Text(
              errorText,
              style: const TextStyle(
                color: Colors.redAccent,
                fontSize: 12,
              ),
            ),
          ),
      ],
    );
  }*/

  Widget _buildToggleButtons(
    List<String> options,
    String selected,
    Function(String) onSelected,
  ) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF1B222E),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children:
            options.map((opt) {
              bool isSelected = opt == selected;
              return Expanded(
                child: GestureDetector(
                  onTap: () => onSelected(opt),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color:
                          isSelected
                              ? const Color(0xFF2E4172)
                              : Colors.transparent,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow:
                          isSelected
                              ? [
                                BoxShadow(
                                  color: Colors.black26,
                                  blurRadius: 4,
                                  offset: Offset(0, 2),
                                ),
                              ]
                              : null,
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      opt,
                      style: TextStyle(
                        color: isSelected ? Colors.white : Colors.white38,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
      ),
    );
  }

  /*Widget _buildCounter(int value, int hint, int max, Function(int) onChanged) {
    final TextEditingController controller = TextEditingController()
      ..text = value == 0 ? "" : value.toString()
      ..selection = TextSelection.collapsed(
        offset: (value == 0 ? "" : value.toString()).length,
      );

    final FocusNode focusNode = FocusNode();

    focusNode.addListener(() {
      if (!focusNode.hasFocus) {
        // Field lost focus
        final text = controller.text;
        if (text.isEmpty) {
          // Set hint as actual value
          onChanged(hint);
        } else {
          final parsed = int.tryParse(text) ?? hint;
          final clamped = parsed > max ? max : parsed;
          if (clamped != parsed) {
            // Fix displayed text if it was over max
            controller.text = clamped.toString();
            controller.selection = TextSelection.collapsed(offset: controller.text.length);
          }
          onChanged(clamped);
        }
      }
    });

    return Row(
      children: [
        _buildCounterBtn(Icons.remove, () {
          int newValue = value > 1 ? value - 1 : 1;
          onChanged(newValue);
        }),

        Expanded(
          child: Container(
            height: 50,
            margin: const EdgeInsets.symmetric(horizontal: 16),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: const Color(0xFF1B222E),
              borderRadius: BorderRadius.circular(12),
            ),
            child: TextField(
              key: ValueKey(value),
              focusNode: focusNode,
              keyboardType: TextInputType.number,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
              decoration: InputDecoration(
                border: InputBorder.none,
                hintText: hint.toString(),
                hintStyle: const TextStyle(color: Colors.grey),
              ),
              controller: controller,
              onChanged: (text) {
                if (text.isEmpty) return;

                final parsed = int.tryParse(text) ?? hint;

                if (parsed > max) {
                  // Clamp text immediately while typing
                  controller.text = max.toString();
                  controller.selection = TextSelection.collapsed(offset: controller.text.length);
                  onChanged(max);
                } else {
                  onChanged(parsed);
                }
              },
            ),
          ),
        ),

        _buildCounterBtn(Icons.add, () {
          int newValue = value + 1;
          if (newValue > max) newValue = max;
          onChanged(newValue);
        }),
      ],
    );
  }*/

  Widget _buildCounter(
      int value,
      String hint,
      int max,
      TextEditingController controller,
      FocusNode focusNode,
      String errorText,
      Function(int) onChanged,
      ) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildCounterBtn(Icons.remove, () {
          int newValue = value > 1 ? value - 1 : 1;

          setState(() {
            onChanged(newValue);
          });
        }),

        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: _buildNumberInput(
              controller,
              focusNode,
              hint,
              errorText,
              max,
                  (valueString) {
                setState(() {
                  // errorText = "";
                  onChanged(int.tryParse(valueString) ?? value);
                });
              },
            ),
          ),
        ),

        _buildCounterBtn(Icons.add, () {
          int newValue = value + 1;
          if (newValue > max) newValue = max;
          setState(() {
            onChanged(newValue);
          });
        }),
      ],
    );
  }

  Widget _buildRuleItem(
      String title,
      int value,
      int? customValue,
      Function(int) onChanged,
      Function(int?) onCustomChanged,
      ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              title,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
            const Text(
              "Runs Awarded",
              style: TextStyle(
                color: Colors.white38,
                fontSize: 10,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),

        Row(
          children: [0, 1, "Custom"].map((v) {
            bool isSelected =
                (v is int && value == v) ||
                    (v == "Custom" && customValue != null && value == customValue);

            String label = v == "Custom"
                ? (customValue != null
                ? "Custom ($customValue)"
                : "Custom")
                : v.toString();

            return Expanded(
              child: GestureDetector(
                onTap: () async {
                  if (v == "Custom") {
                    final result = await _showCustomDialog(context);

                    if (result != null) {
                      onCustomChanged(result);
                      onChanged(result);
                    }
                  } else {
                    onCustomChanged(null);
                    onChanged(v as int);
                  }
                },
                child: Container(
                  margin: EdgeInsets.only(
                    right: v != "Custom" ? 8 : 0,
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? const Color(0xFF2E4172)
                        : const Color(0xFF1B222E),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    label,
                    style: TextStyle(
                      color: isSelected
                          ? Colors.white
                          : Colors.white38,
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),

        const SizedBox(height: 16),
      ],
    );
  }

  Widget _buildSwitchItem(String title, bool value, Function(bool) onChanged) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF1B222E),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.deepPurple.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(
              Icons.person_outline,
              color: Colors.deepPurpleAccent,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Text(
                  "Single Player Batting",
                  style: TextStyle(color: Colors.white38, fontSize: 10),
                ),
              ],
            ),
          ),
          Switch(
            value: value,
            onChanged: onChanged,
            activeColor: Colors.deepPurpleAccent,
          ),
        ],
      ),
    );
  }

  Widget _buildBottomButton() {
    String text = _currentStep == 2 ? "Start Match" : "Next";
    return Container(
      padding: const EdgeInsets.all(20),
      child: ElevatedButton(
        onPressed: _nextStep,
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFFFBC02D),
          minimumSize: const Size(double.infinity, 50),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        child: Text(
          text,
          style: const TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
      ),
    );
  }

  Widget _buildCounterBtn(IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 50,
        height: 50,
        decoration: BoxDecoration(
          color: const Color(0xFF1B222E),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, color: const Color(0xFF2E4172)),
      ),
    );
  }
}

class CounterField extends StatefulWidget {
  final int value;
  final int hint;
  final int max;
  final Function(int) onChanged;

  const CounterField({
    super.key,
    required this.value,
    required this.hint,
    required this.max,
    required this.onChanged,
  });

  @override
  State<CounterField> createState() => _CounterFieldState();
}

class _CounterFieldState extends State<CounterField> {
  late TextEditingController _controller;
  late FocusNode _focusNode;
  bool _isEditing = false;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(
      text: widget.value == 0 ? "" : widget.value.toString(),
    );
    _focusNode = FocusNode();
    _focusNode.addListener(_onFocusChange);
  }

  @override
  void didUpdateWidget(CounterField old) {
    super.didUpdateWidget(old);
    if (!_isEditing) {
      final newText = widget.value == 0 ? "" : widget.value.toString();
      if (_controller.text != newText) {
        _controller.text = newText;
        _controller.selection = TextSelection.collapsed(offset: newText.length);
      }
    }
  }

  void _onFocusChange() {
    if (_focusNode.hasFocus) {
      _isEditing = true;
    } else {
      _isEditing = false;
      final text = _controller.text.trim();
      if (text.isEmpty) {
        final hintStr = widget.hint.toString();
        _controller.text = hintStr;
        _controller.selection = TextSelection.collapsed(offset: hintStr.length);
        widget.onChanged(widget.hint);
      }
    }
  }

  @override
  void dispose() {
    _focusNode.removeListener(_onFocusChange);
    _focusNode.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      focusNode: _focusNode,
      controller: _controller,
      keyboardType: TextInputType.number,
      textAlign: TextAlign.center,
      style: const TextStyle(
        color: Colors.white,
        fontSize: 18,
        fontWeight: FontWeight.bold,
      ),
      decoration: InputDecoration(
        border: InputBorder.none,
        hintText: widget.hint.toString(),
        hintStyle: const TextStyle(color: Colors.grey),
      ),
      onChanged: (text) {
        if (text.isEmpty) return;

        final parsed = int.tryParse(text);
        if (parsed == null) return;

        if (parsed > widget.max) {
          final maxStr = widget.max.toString();
          _controller.text = maxStr;
          _controller.selection = TextSelection.collapsed(
            offset: maxStr.length,
          );
          widget.onChanged(widget.max);
        } else {
          widget.onChanged(parsed);
        }
      },
    );
  }
}

Future<int?> _showCustomDialog(BuildContext context) async {
  final controller = TextEditingController();

  return showDialog<int>(
    context: context,
    builder: (context) {
      String? errorText;

      return StatefulBuilder(
        builder: (context, setState) {
          return AlertDialog(
            title: const Text("Custom Runs"),
            content: TextField(
              controller: controller,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                hintText: "Enter value (0 - 10)",
                errorText: errorText,
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text("Cancel"),
              ),
              ElevatedButton(
                onPressed: () {
                  final value = int.tryParse(controller.text);

                  if (value == null) {
                    setState(() {
                      errorText = "Enter a valid number";
                    });
                    return;
                  }

                  if (value < 0 || value > 10) {
                    setState(() {
                      errorText = "Value must be between 0 and 10";
                    });
                    return;
                  }

                  Navigator.pop(context, value);
                },
                child: const Text("OK"),
              ),
            ],
          );
        },
      );
    },
  );
}