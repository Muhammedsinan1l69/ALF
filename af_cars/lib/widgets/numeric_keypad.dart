import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';

/// 3x4 on-screen numeric keypad (1-9, backspace, 0, check).
class NumericKeypad extends StatelessWidget {
  const NumericKeypad({
    super.key,
    required this.onDigit,
    required this.onBackspace,
    required this.onSubmit,
    this.submitEnabled = false,
  });

  final ValueChanged<String> onDigit;
  final VoidCallback onBackspace;
  final VoidCallback onSubmit;
  final bool submitEnabled;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var row = 0; row < 3; row++) _row(row * 3 + 1, row * 3 + 3),
        Row(
          children: [
            Expanded(child: _Key(icon: Icons.backspace_outlined, onTap: onBackspace)),
            Expanded(child: _Key(digit: '0', onTap: () => onDigit('0'))),
            Expanded(
              child: _Key(
                icon: Icons.check,
                onTap: onSubmit,
                enabled: submitEnabled,
                accent: true,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _row(int start, int end) {
    return Row(
      children: [
        for (var d = start; d <= end; d++)
          Expanded(child: _Key(digit: '$d', onTap: () => onDigit('$d'))),
      ],
    );
  }
}

class _Key extends StatelessWidget {
  const _Key({
    this.digit,
    this.icon,
    required this.onTap,
    this.enabled = true,
    this.accent = false,
  });

  final String? digit;
  final IconData? icon;
  final VoidCallback onTap;
  final bool enabled;
  final bool accent;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Padding(
      padding: const EdgeInsets.all(5),
      child: Material(
        color: accent
            ? (enabled ? AppTheme.primaryGold : colors.border)
            : colors.card,
        shape: const CircleBorder(),
        elevation: 0,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: enabled ? onTap : null,
          child: SizedBox(
            width: 64,
            height: 58,
            child: Center(
              child: digit != null
                  ? Text(
                      digit!,
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: enabled ? colors.textPrimary : colors.textSecondary,
                      ),
                    )
                  : Icon(
                      icon,
                      size: 22,
                      color: accent
                          ? Colors.white
                          : colors.textPrimary,
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
