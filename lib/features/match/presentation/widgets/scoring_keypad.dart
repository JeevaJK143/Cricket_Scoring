import 'package:flutter/material.dart';
import '../../../../core/utils/colors.dart';

class ScoringKeypad extends StatelessWidget {
  final Function(String) onButtonTap;

  const ScoringKeypad({super.key, required this.onButtonTap});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(child: _KeypadButton(text: '0', color: AppColors.keypadBtnNumber, onTap: () => onButtonTap('0'))),
              const SizedBox(width: 8),
              Expanded(child: _KeypadButton(text: '1', color: AppColors.keypadBtnNumber, onTap: () => onButtonTap('1'))),
              const SizedBox(width: 8),
              Expanded(child: _KeypadButton(text: '2', color: AppColors.keypadBtnNumber, onTap: () => onButtonTap('2'))),
              const SizedBox(width: 8),
              Expanded(child: _KeypadButton(text: 'WD', color: AppColors.keypadBtnSpecial, onTap: () => onButtonTap('WD'))),
              const SizedBox(width: 8),
              Expanded(child: _KeypadButton(text: 'NB', color: AppColors.keypadBtnSpecial, onTap: () => onButtonTap('NB'))),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(child: _KeypadButton(text: '3', color: AppColors.keypadBtnNumber, onTap: () => onButtonTap('3'))),
              const SizedBox(width: 8),
              Expanded(child: _KeypadButton(text: '4', color: AppColors.keypadBtnNumber, onTap: () => onButtonTap('4'))),
              const SizedBox(width: 8),
              Expanded(child: _KeypadButton(text: '6', color: AppColors.keypadBtnNumber, onTap: () => onButtonTap('6'))),
              const SizedBox(width: 8),
              Expanded(child: _KeypadButton(text: 'LB', color: AppColors.keypadBtnNumber, onTap: () => onButtonTap('LB'))),
              const SizedBox(width: 8),
              Expanded(child: _KeypadButton(text: 'BYE', color: AppColors.keypadBtnNumber, onTap: () => onButtonTap('BYE'))),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(child: _KeypadButton(text: 'OUT', color: AppColors.keypadBtnOut, onTap: () => onButtonTap('OUT'))),
              const SizedBox(width: 8),
              Expanded(child: _KeypadButton(text: 'UNDO', icon: Icons.undo, color: AppColors.keypadBtnUndo, textColor: Colors.black87, onTap: () => onButtonTap('UNDO'))),
              const SizedBox(width: 8),
              Expanded(child: _KeypadButton(text: 'MORE', icon: Icons.more_horiz, color: AppColors.keypadBtnSwap, onTap: () => onButtonTap('MORE'))),
              const SizedBox(width: 8),
              Expanded(child: _KeypadButton(text: 'OTHER', color: AppColors.keypadBtnSwap, onTap: () => onButtonTap('OTHER'))),
              const SizedBox(width: 8),
              Expanded(child: _KeypadButton(text: 'SWAP', icon: Icons.swap_horiz, color: AppColors.keypadBtnSwap, onTap: () => onButtonTap('SWAP'))),
            ],
          ),
        ],
      ),
    );
  }
}

class _KeypadButton extends StatelessWidget {
  final String text;
  final IconData? icon;
  final Color color;
  final Color textColor;
  final VoidCallback onTap;

  const _KeypadButton({
    required this.text,
    this.icon,
    required this.color,
    this.textColor = Colors.white,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 65,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4.0),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (icon != null) ...[
                  Icon(icon, color: textColor, size: 20),
                  const SizedBox(width: 4),
                ],
                Text(
                  text,
                  style: TextStyle(
                    color: textColor,
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
