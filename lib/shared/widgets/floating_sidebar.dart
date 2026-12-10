import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';

const navigationDestinations = [
  (path: '/', label: 'Home', icon: Icons.home_outlined),
  (path: '/search', label: 'Search', icon: Icons.search_rounded),
  (path: '/subjects', label: 'Subjects', icon: Icons.menu_book_outlined),
  (
    path: '/ai-assistant',
    label: 'AI assistant',
    icon: Icons.chat_bubble_outline_rounded,
  ),
  (
    path: '/contributions',
    label: 'Contributions',
    icon: Icons.add_circle_outline_rounded,
  ),
  (path: '/profile', label: 'Profile', icon: Icons.person_outline_rounded),
];

class FloatingSidebar extends StatelessWidget {
  const FloatingSidebar({super.key, required this.path, required this.compact});

  final String path;
  final bool compact;

  @override
  Widget build(BuildContext context) => Material(
    color: AppColors.surface.withValues(alpha: .93),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(15),
      side: const BorderSide(color: AppColors.border),
    ),
    child: Padding(
      padding: compact
          ? const EdgeInsets.symmetric(vertical: 3)
          : const EdgeInsets.all(5),
      child: Flex(
        direction: compact ? Axis.horizontal : Axis.vertical,
        mainAxisSize: compact ? MainAxisSize.max : MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          for (final destination in navigationDestinations)
            Semantics(
              selected: path == destination.path,
              child: IconButton(
                tooltip: destination.label,
                onPressed: () => context.go(destination.path),
                color: path == destination.path
                    ? AppColors.accent
                    : AppColors.muted,
                style: IconButton.styleFrom(
                  padding: EdgeInsets.zero,
                  minimumSize: Size(compact ? 40 : 46, 48),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  backgroundColor: path == destination.path
                      ? AppColors.elevated
                      : null,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(9),
                  ),
                ),
                icon: Icon(destination.icon, size: 21),
              ),
            ),
        ],
      ),
    ),
  );
}
