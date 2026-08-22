import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';

/// Filter chip that opens a dropdown menu of [options].
class FilterMenuChip<T> extends StatelessWidget {
  const FilterMenuChip({
    super.key,
    required this.label,
    required this.options,
    required this.onSelected,
    this.selected,
    this.selectedLabel,
    this.icon,
  });

  final String label;
  final T? selected;
  final String? selectedLabel;
  final List<(T, String)> options;
  final ValueChanged<T?> onSelected;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final active = selected != null;
    final display = active ? (selectedLabel ?? label) : label;
    return PopupMenuButton<T?>(
      tooltip: 'Filter by $label',
      onSelected: onSelected,
      itemBuilder: (context) => [
        PopupMenuItem<T?>(
          value: null,
          child: Row(
            children: [
              Icon(
                selected == null ? Icons.check : null,
                size: 18,
                color: colors.primaryHover,
              ),
              const SizedBox(width: 8),
              const Text('All'),
            ],
          ),
        ),
        const PopupMenuDivider(),
        for (final option in options)
          PopupMenuItem<T?>(
            value: option.$1,
            child: Row(
              children: [
                Icon(
                  selected == option.$1 ? Icons.check : null,
                  size: 18,
                  color: colors.primaryHover,
                ),
                const SizedBox(width: 8),
                Text(option.$2),
              ],
            ),
          ),
      ],
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: active ? colors.primaryLight : colors.card,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: active ? colors.primary : colors.border,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon ?? Icons.filter_list,
              size: 16,
              color: active ? colors.primaryHover : colors.textSecondary,
            ),
            const SizedBox(width: 6),
            Text(
              display,
              style: TextStyle(
                fontSize: 13,
                fontWeight: active ? FontWeight.w800 : FontWeight.w500,
                color: active ? colors.primaryHover : colors.textPrimary,
              ),
            ),
            const SizedBox(width: 2),
            Icon(
              Icons.arrow_drop_down,
              size: 18,
              color: active ? colors.primaryHover : colors.textSecondary,
            ),
          ],
        ),
      ),
    );
  }
}
