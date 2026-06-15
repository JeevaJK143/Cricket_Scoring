import 'package:flutter/material.dart';
import '../../../../core/utils/colors.dart';
import '../../data/models/player_model.dart';
import '../provider/current_players_provider.dart';

class RecordWicketBottomSheet extends StatefulWidget {
  final bool isEndOfOver;
  final CurrentMatchPlayers currentState;
  final List<Player> availableBatsmen;
  final List<Player> availableBowlers;
  final bool isLastWicket;
  final bool requiresRunnerOnly;

  const RecordWicketBottomSheet({
    super.key,
    required this.isEndOfOver,
    required this.currentState,
    required this.availableBatsmen,
    required this.availableBowlers,
    required this.isLastWicket,
    required this.requiresRunnerOnly,
  });

  @override
  State<RecordWicketBottomSheet> createState() => _RecordWicketBottomSheetState();
}

class _RecordWicketBottomSheetState extends State<RecordWicketBottomSheet> {
  final List<String> wicketTypes = [
    "Bowled", "Caught", "Run out", "Lbw", 
    "Stumped", "Hit wicket", "Obstructing field", "Hit ball twice"
  ];

  String selectedWicketType = "Bowled";
  
  // Fields that might be needed
  final TextEditingController fielderController = TextEditingController(); // catcher, stumper, run-out taker
  final TextEditingController newBatsmanController = TextEditingController();
  final TextEditingController newBowlerController = TextEditingController();
  final TextEditingController runOutRunsController = TextEditingController(text: "0");
  
  String detailsPlayerGotOut = ""; // ID or name
  String newPlayerPosition = "Striker"; // Striker or Non-Striker

  @override
  void initState() {
    super.initState();
    detailsPlayerGotOut = widget.currentState.striker.name; // Default assuming striker got out.
  }

  @override
  void dispose() {
    fielderController.dispose();
    newBatsmanController.dispose();
    newBowlerController.dispose();
    runOutRunsController.dispose();
    super.dispose();
  }

  void _submit() {
    bool noNewBatsmanRequired = widget.isLastWicket || widget.requiresRunnerOnly;

    if (!noNewBatsmanRequired && newBatsmanController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("New batsman name is required")));
      return;
    }
    if (widget.isEndOfOver && newBowlerController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("New bowler name is required")));
      return;
    }
    if (['Caught', 'Stumped', 'Run out'].contains(selectedWicketType) && fielderController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Fielder name is required")));
      return;
    }

    // Determine who got out ID
    int outPlayerId = widget.currentState.striker.id!;
    if (detailsPlayerGotOut == widget.currentState.nonStriker.name) {
      outPlayerId = widget.currentState.nonStriker.id!;
    }

    Navigator.pop(context, {
      'wicketType': selectedWicketType,
      'fielderName': fielderController.text.trim(),
      'outPlayerId': outPlayerId,
      'runs': int.tryParse(runOutRunsController.text) ?? 0,
      'newBatsmanName': noNewBatsmanRequired ? 'None' : newBatsmanController.text.trim(),
      'newBowlerName': newBowlerController.text.trim(),
      'newPlayerPosition': noNewBatsmanRequired ? 'Non-Striker' : newPlayerPosition,
    });
  }

  @override
  Widget build(BuildContext context) {
    bool noNewBatsmanRequired = widget.isLastWicket || widget.requiresRunnerOnly;

    return Container(
      padding: EdgeInsets.only(
        left: 20, right: 20, top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      decoration: BoxDecoration(
        color: AppColors.background, // Used standard mode-aware background
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                IconButton(
                  icon: Icon(Icons.arrow_back, color: AppColors.textPrimary),
                  onPressed: () => Navigator.pop(context, null),
                ),
                Text(
                  "Record Your Wicket",
                  style: TextStyle(color: AppColors.textPrimary, fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text("How was the batsman out?", style: TextStyle(color: AppColors.textSecondary, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            _buildWicketTypeGrid(),
            const SizedBox(height: 24),
            
            // Dynamic Fields based on Wicket Type
            if (['Caught', 'Stumped', 'Run out'].contains(selectedWicketType)) ...[
              Text(
                selectedWicketType == 'Caught' ? "Who caught the ball?" 
                : selectedWicketType == 'Stumped' ? "Who stumped?" 
                : "Who took the run-out?",
                style: TextStyle(color: AppColors.textSecondary, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              _buildTextInput(fielderController, "Player name", Icons.person_outline),
              const SizedBox(height: 16),
            ],

            if (selectedWicketType == 'Run out') ...[
              Text("Which player got out?", style: TextStyle(color: AppColors.textSecondary, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              _buildDropdown(
                value: detailsPlayerGotOut,
                items: [widget.currentState.striker.name, widget.currentState.nonStriker.name],
                onChanged: (val) => setState(() => detailsPlayerGotOut = val!),
              ),
              const SizedBox(height: 16),

              Text("How many runs did the batsman score in the run-out?", style: TextStyle(color: AppColors.textSecondary, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              _buildTextInput(runOutRunsController, "0", Icons.numbers, isNumber: true),
              const SizedBox(height: 16),
            ],

            if (!noNewBatsmanRequired) ...[
              Text("Who is the new batsman?", style: TextStyle(color: AppColors.textSecondary, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              _buildAutocomplete(newBatsmanController, "Who is the new batsman?", widget.availableBatsmen),
              const SizedBox(height: 16),
            ],

            if (widget.isEndOfOver) ...[
              Text("Who is new bowler?", style: TextStyle(color: AppColors.textSecondary, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              _buildAutocomplete(newBowlerController, "Who is new bowler?", widget.availableBowlers),
              const SizedBox(height: 16),
            ],

            if (!noNewBatsmanRequired && ['Caught', 'Run out', 'Obstructing field', 'Retired Hurt', 'Retired Out'].contains(selectedWicketType)) ...[
              Text("Will the new player be the striker or non-striker?", style: TextStyle(color: AppColors.textSecondary, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              _buildDropdown(
                value: newPlayerPosition,
                items: ["Striker", "Non-Striker"],
                onChanged: (val) => setState(() => newPlayerPosition = val!),
              ),
              const SizedBox(height: 24),
            ],

            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFFBC02D),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
                onPressed: _submit,
                child: const Text("Submit", style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold, fontSize: 16)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWicketTypeGrid() {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: wicketTypes.map((type) {
        bool isSelected = selectedWicketType == type;
        return GestureDetector(
          onTap: () => setState(() => selectedWicketType = type),
          child: Container(
            width: (MediaQuery.of(context).size.width - 48) / 2, // 2 columns
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
              color: isSelected ? const Color(0xFF2E4172) : AppColors.cardBackground,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: isSelected ? Colors.transparent : Colors.white12),
            ),
            alignment: Alignment.center,
            child: Text(
              type,
              style: TextStyle(
                color: isSelected ? Colors.white : AppColors.textSecondary,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildTextInput(TextEditingController controller, String hint, IconData icon, {bool isNumber = false}) {
    return TextField(
      controller: controller,
      keyboardType: isNumber ? TextInputType.number : TextInputType.text,
      style: TextStyle(color: AppColors.textPrimary),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(color: AppColors.textTertiary),
        prefixIcon: Icon(icon, color: AppColors.textTertiary),
        filled: true,
        fillColor: AppColors.cardBackground,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }

  Widget _buildDropdown({required String value, required List<String> items, required Function(String?) onChanged}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(8),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          isExpanded: true,
          dropdownColor: AppColors.cardBackground,
          style: TextStyle(color: AppColors.textPrimary),
          icon: Icon(Icons.keyboard_arrow_down, color: AppColors.textSecondary),
          items: items.map((item) {
            return DropdownMenuItem(value: item, child: Text(item));
          }).toList(),
          onChanged: onChanged,
        ),
      ),
    );
  }

  Widget _buildAutocomplete(TextEditingController controller, String hint, List<Player> playersList) {
    return Autocomplete<Player>(
      optionsBuilder: (TextEditingValue textEditingValue) {
        if (textEditingValue.text == '') {
          return const Iterable<Player>.empty();
        }
        return playersList.where((Player option) {
          return option.name.toLowerCase().contains(textEditingValue.text.toLowerCase());
        });
      },
      displayStringForOption: (Player option) => option.name,
      onSelected: (Player selection) {
        controller.text = selection.name;
      },
      fieldViewBuilder: (context, textEditingController, focusNode, onFieldSubmitted) {
        // Sync the passed controller with the autocomplete controller
        textEditingController.addListener(() {
          controller.text = textEditingController.text;
        });
        return TextField(
          controller: textEditingController,
          focusNode: focusNode,
          style: TextStyle(color: AppColors.textPrimary),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(color: AppColors.textTertiary),
            prefixIcon: Icon(Icons.person_outline, color: AppColors.textTertiary),
            filled: true,
            fillColor: AppColors.cardBackground,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide.none,
            ),
          ),
        );
      },
      optionsViewBuilder: (context, onSelected, options) {
        return Align(
          alignment: Alignment.topLeft,
          child: Material(
            elevation: 4,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            color: AppColors.cardBackground,
            child: SizedBox(
              width: MediaQuery.of(context).size.width - 40,
              height: 200,
              child: ListView.builder(
                padding: const EdgeInsets.all(8.0),
                itemCount: options.length,
                itemBuilder: (BuildContext context, int index) {
                  final Player option = options.elementAt(index);
                  return ListTile(
                    title: Text(option.name, style: TextStyle(color: AppColors.textPrimary)),
                    onTap: () => onSelected(option),
                  );
                },
              ),
            ),
          ),
        );
      },
    );
  }
}
