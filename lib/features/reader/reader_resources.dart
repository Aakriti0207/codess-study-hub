import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../data/models/academic_resource.dart';
import '../../shared/widgets/resources/resource_star.dart';
import '../saved/saved_session.dart';

class ReaderResources extends StatelessWidget {
  const ReaderResources({
    super.key,
    required this.resources,
    required this.activeId,
    required this.onOpen,
    this.onClose,
    this.closeLabel = 'Close resources',
  });

  final List<AcademicResource> resources;
  final String activeId;
  final ValueChanged<AcademicResource> onOpen;
  final VoidCallback? onClose;
  final String closeLabel;

  static const _rowHeight = 62.0;

  @override
  Widget build(BuildContext context) {
    final active = resources.indexWhere((item) => item.id == activeId);
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 240);
    final hasSession = SavedSession.maybeOf(context) != null;
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 16, right: 4),
            child: SizedBox(
              height: 48,
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Resources',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                  if (onClose != null)
                    IconButton(
                      tooltip: closeLabel,
                      onPressed: onClose,
                      icon: Icon(
                        closeLabel == 'Close resources'
                            ? Icons.close_rounded
                            : Icons.chevron_left_rounded,
                        size: 20,
                      ),
                    ),
                ],
              ),
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              key: const PageStorageKey('reader-resource-list'),
              child: Stack(
                children: [
                  Column(
                    children: [
                      for (final resource in resources)
                        Semantics(
                          selected: resource.id == activeId,
                          child: SizedBox(
                            height: _rowHeight,
                            child: AnimatedContainer(
                              key: ValueKey('reader-row-${resource.id}'),
                              duration: duration,
                              color: resource.id == activeId
                                  ? AppColors.accent.withValues(alpha: .09)
                                  : Colors.transparent,
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Expanded(
                                    child: InkWell(
                                      onTap: () => onOpen(resource),
                                      child: Padding(
                                        padding: const EdgeInsets.fromLTRB(
                                          12,
                                          0,
                                          0,
                                          0,
                                        ),
                                        child: Row(
                                          children: [
                                            Icon(
                                              Icons.description_outlined,
                                              size: 18,
                                              color: resource.id == activeId
                                                  ? AppColors.accent
                                                  : AppColors.muted,
                                            ),
                                            const SizedBox(width: 8),
                                            Expanded(
                                              child: Tooltip(
                                                message: resource.title,
                                                child: Text(
                                                  resource.title,
                                                  maxLines: 2,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: const TextStyle(
                                                    fontSize: 13,
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                  if (hasSession)
                                    ResourceStar(resourceId: resource.id),
                                ],
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  if (active >= 0)
                    AnimatedPositioned(
                      key: const ValueKey('active-resource-light'),
                      duration: duration,
                      curve: Curves.easeOutCubic,
                      left: 0,
                      top: active * _rowHeight + 12,
                      width: 3,
                      height: _rowHeight - 24,
                      child: IgnorePointer(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: AppColors.accent,
                            borderRadius: BorderRadius.circular(4),
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.accent.withValues(alpha: .6),
                                blurRadius: 12,
                                spreadRadius: 2,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
