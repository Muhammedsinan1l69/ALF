import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';

/// Row of PIN entry boxes with the entered digits filled in.
class PinDots extends StatelessWidget {
  const PinDots({
    super.key,
    required this.length,
    required this.digits,
    this.showDigits = true,
  });

  final int length;
  final String digits;
  final bool showDigits;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 0; i < length; i++) ...[
          if (i > 0) const SizedBox(width: 10),
          AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            width: 46,
            height: 54,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: i < digits.length ? colors.primaryLight : colors.card,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: i == digits.length
                    ? colors.primary
                    : i < digits.length
                        ? colors.primary.withValues(alpha: 0.45)
                        : colors.border,
                width: i == digits.length ? 1.8 : 1,
              ),
            ),
            child: Text(
              i < digits.length
                  ? (showDigits ? digits[i] : '•')
                  : '',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: colors.primaryHover,
              ),
            ),
          ),
        ],
      ],
    );
  }
}
