import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../data/models/subject_offering.dart';

class SubjectResultsDropdown extends StatelessWidget {
  const SubjectResultsDropdown({
    super.key,
    required this.controller,
    required this.tapGroup,
    required this.child,
    required this.results,
    required this.emptyMessage,
    required this.onSelect,
    required this.onDismiss,
    this.highlighted = -1,
    this.highlightedKey,
  });

  final OverlayPortalController controller;
  final Object tapGroup;
  final Widget child;
  final List<SubjectOffering> results;
  final String emptyMessage;
  final ValueChanged<SubjectOffering> onSelect;
  final VoidCallback onDismiss;
  final int highlighted;
  final GlobalKey? highlightedKey;

  @override
  Widget build(BuildContext context) => OverlayPortal.overlayChildLayoutBuilder(
    controller: controller,
    overlayChildBuilder: (context, info) {
      final anchor = MatrixUtils.transformRect(
        info.childPaintTransform,
        Offset.zero & info.childSize,
      );
      final view = View.of(context);
      final viewportBottom =
          info.overlaySize.height -
          view.viewInsets.bottom / view.devicePixelRatio;
      const gap = 6.0;
      final below = viewportBottom - anchor.bottom - gap * 2;
      final above = anchor.top - gap * 2;
      final openBelow = below >= 116 || below >= above;
      final available = openBelow ? below : above;
      if (available <= 0 || anchor.bottom < 0 || anchor.top >= viewportBottom) {
        return const SizedBox.shrink();
      }
      final width = math.min(
        info.overlaySize.width - gap * 2,
        math.max(anchor.width, 240.0),
      );
      final left = anchor.left.clamp(gap, info.overlaySize.width - width - gap);
      return Stack(
        children: [
          Positioned(
            left: left,
            width: width,
            top: openBelow ? anchor.bottom + gap : null,
            bottom: openBelow
                ? null
                : info.overlaySize.height - anchor.top + gap,
            child: TapRegion(
              groupId: tapGroup,
              onTapOutside: (_) => onDismiss(),
              child: Material(
                elevation: 14,
                color: AppColors.surface.withValues(alpha: .98),
                clipBehavior: Clip.antiAlias,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                  side: const BorderSide(color: AppColors.border),
                ),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight: math.min(300, available),
                  ),
                  child: SingleChildScrollView(
                    primary: false,
                    padding: const EdgeInsets.all(5),
                    child: results.isEmpty
                        ? Padding(
                            padding: const EdgeInsets.all(14),
                            child: Semantics(
                              liveRegion: true,
                              child: Text(
                                emptyMessage,
                                style: const TextStyle(color: AppColors.muted),
                              ),
                            ),
                          )
                        : Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              for (final (index, result) in results.indexed)
                                Semantics(
                                  key: index == highlighted
                                      ? highlightedKey
                                      : null,
                                  selected: index == highlighted,
                                  child: ListTile(
                                    dense: true,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    selected: index == highlighted,
                                    selectedColor: AppColors.text,
                                    selectedTileColor: AppColors.accent
                                        .withValues(alpha: .12),
                                    title: Text(result.subject.title),
                                    subtitle: Text(
                                      '${result.subject.code} · ${result.institution}',
                                    ),
                                    onTap: () => onSelect(result),
                                  ),
                                ),
                            ],
                          ),
                  ),
                ),
              ),
            ),
          ),
        ],
      );
    },
    child: TapRegion(groupId: tapGroup, child: child),
  );
}
