import 'package:flutter/material.dart';
import '../../../../core/utils/colors.dart';
import '../../data/models/player_model.dart';
import '../provider/current_players_provider.dart';

class NextBowlerBottomSheet extends StatefulWidget {
  final List<Player> availablePlayers;
  final CurrentMatchPlayers currentState;

  const NextBowlerBottomSheet({
    super.key,
    required this.availablePlayers,
    required this.currentState,
  });

  @override
  State<NextBowlerBottomSheet> createState() => _NextBowlerBottomSheetState();
}

class _NextBowlerBottomSheetState extends State<NextBowlerBottomSheet> {
  final TextEditingController newBowlerController = TextEditingController();

  @override
  void dispose() {
    newBowlerController.dispose();
    super.dispose();
  }

  void _submit() {
    if (newBowlerController.text.trim().isEmpty) {
       ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("New bowler name is required")));
       return;
    }
    
    // Prevent same bowler bowling two overs in a row
    if (newBowlerController.text.trim().toLowerCase() == widget.currentState.bowler.name.toLowerCase()) {
       ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("A bowler cannot bowl consecutive overs")));
       return;
    }

    Navigator.pop(context, newBowlerController.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.only(
        left: 20, right: 20, top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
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
                "End of Over",
                style: TextStyle(color: AppColors.textPrimary, fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          const SizedBox(height: 16),
          
          Text("Who is new bowler?", style: TextStyle(color: AppColors.textSecondary, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          _buildAutocomplete(newBowlerController, "Who is new bowler?"),
          const SizedBox(height: 24),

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
    );
  }

  Widget _buildAutocomplete(TextEditingController controller, String hint) {
    return Autocomplete<Player>(
      optionsBuilder: (TextEditingValue textEditingValue) {
        if (textEditingValue.text == '') {
          return const Iterable<Player>.empty();
        }
        return widget.availablePlayers.where((Player option) {
          return option.name.toLowerCase().contains(textEditingValue.text.toLowerCase());
        });
      },
      displayStringForOption: (Player option) => option.name,
      onSelected: (Player selection) {
        controller.text = selection.name;
      },
      fieldViewBuilder: (context, textEditingController, focusNode, onFieldSubmitted) {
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
            fillColor: AppColors.background,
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
                  if (option.name.toLowerCase() == widget.currentState.bowler.name.toLowerCase()) return const SizedBox.shrink(); // Hide current bowler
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
