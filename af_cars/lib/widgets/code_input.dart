import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';

/// Renders a row of digit boxes (used for PIN and OTP entry).
class CodeBoxes extends StatelessWidget {
  const CodeBoxes({
    super.key,
    required this.code,
    this.length = 6,
    this.boxSize = 44,
  });

  final String code;
  final int length;
  final double boxSize;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(length, (i) {
        final filled = i < code.length;
        final active = i == code.length;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          margin: const EdgeInsets.symmetric(horizontal: 4),
          width: boxSize,
          height: boxSize,
          decoration: BoxDecoration(
            color: AppColors.of(context).card,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: active ? AppColors.of(context).primary : AppColors.of(context).border,
              width: active ? 1.5 : 1,
            ),
          ),
          alignment: Alignment.center,
          child: filled
              ? Text(
                  '•',
                  style: TextStyle(
                    fontSize: 24,
                    color: AppColors.of(context).textPrimary,
                    fontWeight: FontWeight.w800,
                  ),
                )
              : active
                  ? Container(
                      width: 2,
                      height: 18,
                      color: AppColors.of(context).primary,
                    )
                  : null,
        );
      }),
    );
  }
}

/// Custom 1-9 / backspace / 0 / check keypad matching the design spec.
class NumberKeypad extends StatelessWidget {
  const NumberKeypad({
    super.key,
    required this.onDigit,
    required this.onBackspace,
    required this.onCheck,
    this.checkEnabled = false,
  });

  final ValueChanged<String> onDigit;
  final VoidCallback onBackspace;
  final VoidCallback onCheck;
  final bool checkEnabled;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final row in const [
          ['1', '2', '3'],
          ['4', '5', '6'],
          ['7', '8', '9'],
        ])
          Row(
            children: [
              for (final digit in row)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(4),
                    child: _KeypadButton(
                      onTap: () => onDigit(digit),
                      child: Text(
                        digit,
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          color: AppColors.of(context).textPrimary,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        Row(
          children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: _KeypadButton(
                  onTap: onBackspace,
                  child: Icon(
                    Icons.backspace_outlined,
                    color: AppColors.of(context).textSecondary,
                  ),
                ),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: _KeypadButton(
                  onTap: () => onDigit('0'),
                  child: Text(
                    '0',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: AppColors.of(context).textPrimary,
                    ),
                  ),
                ),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: _KeypadButton(
                  onTap: checkEnabled ? onCheck : null,
                  child: Icon(
                    Icons.check,
                    color: checkEnabled
                        ? AppColors.of(context).primaryHover
                        : AppColors.of(context).textSecondary.withValues(alpha: 0.4),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _KeypadButton extends StatelessWidget {
  const _KeypadButton({required this.child, required this.onTap});

  final Widget child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 1.6,
      child: Material(
        color: AppColors.of(context).card,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: onTap,
          child: Center(child: child),
        ),
      ),
    );
  }
}
