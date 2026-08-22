import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';

/// Compact page navigator: "< 1 2 3 .. 11 >".
class PaginationBar extends StatelessWidget {
  const PaginationBar({
    super.key,
    required this.currentPage,
    required this.totalPages,
    required this.onPageChanged,
  });

  final int currentPage;
  final int totalPages;
  final ValueChanged<int> onPageChanged;

  List<Object> get _pages {
    if (totalPages <= 6) {
      return List.generate(totalPages, (i) => i + 1);
    }
    if (currentPage <= 3) {
      return [1, 2, 3, '..', totalPages];
    }
    if (currentPage >= totalPages - 2) {
      return [1, '..', totalPages - 2, totalPages - 1, totalPages];
    }
    return [1, '..', currentPage, '..', totalPages];
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        IconButton(
          tooltip: 'Previous page',
          onPressed: currentPage <= 1
              ? null
              : () => onPageChanged(currentPage - 1),
          icon: const Icon(Icons.chevron_left),
        ),
        for (final entry in _pages)
          entry is String
              ? Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Text(
                    entry,
                    style: TextStyle(
                      color: colors.textSecondary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                )
              : _pageButton(entry as int),
        IconButton(
          tooltip: 'Next page',
          onPressed: currentPage >= totalPages
              ? null
              : () => onPageChanged(currentPage + 1),
          icon: const Icon(Icons.chevron_right),
        ),
      ],
    );
  }

  Widget _pageButton(int page) {
    return _PageButton(
      page: page,
      selected: page == currentPage,
      onTap: () => onPageChanged(page),
    );
  }
}

class _PageButton extends StatelessWidget {
  const _PageButton({
    required this.page,
    required this.selected,
    required this.onTap,
  });

  final int page;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 3),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          width: 34,
          height: 34,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected
                ? AppColors.of(context).primary
                : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            '$page',
            style: TextStyle(
              color: selected
                  ? Colors.white
                  : AppColors.of(context).textSecondary,
              fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
              fontSize: 13,
            ),
          ),
        ),
      ),
    );
  }
}
