import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../data/models/academic_resource.dart';
import 'resource_tag_watermark.dart';
import 'resource_star.dart';

class ResourceTile extends StatefulWidget {
  const ResourceTile({
    super.key,
    required this.resource,
    required this.onOpen,
    this.showStar = false,
    this.details,
  });

  final AcademicResource resource;
  final VoidCallback onOpen;
  final bool showStar;
  final String? details;

  @override
  State<ResourceTile> createState() => _ResourceTileState();
}

class _ResourceTileState extends State<ResourceTile> {
  bool _hovered = false;
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final resource = widget.resource;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final duration = reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 160);
    final active = _hovered || _focused;
    final (icon, typeLabel) = switch (resource.type) {
      AcademicResourceType.notes => (Icons.menu_book_outlined, 'Notes'),
      AcademicResourceType.pyq => (
        Icons.description_outlined,
        'Question paper',
      ),
      AcademicResourceType.lab => (Icons.science_outlined, 'Lab'),
    };
    final tag = resource.adminTag?.trim();
    final accessibilityDetails = [
      typeLabel,
      ?resource.unit,
      if (resource.examinationYear case final year?) '$year',
      ?resource.examinationType,
      if (tag != null && tag.isNotEmpty) tag,
    ];
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(18),
    );

    final tile = AnimatedSlide(
      duration: duration,
      curve: Curves.easeOut,
      offset: _hovered && !reduceMotion ? const Offset(0, -.015) : Offset.zero,
      child: AnimatedContainer(
        duration: duration,
        foregroundDecoration: ShapeDecoration(
          shape: shape.copyWith(
            side: BorderSide(
              color: active
                  ? AppColors.accent.withValues(alpha: _focused ? .9 : .45)
                  : AppColors.border,
              width: _focused ? 2 : 1,
            ),
          ),
        ),
        decoration: ShapeDecoration(
          shape: shape,
          shadows: [
            if (active)
              BoxShadow(
                color: AppColors.accent.withValues(alpha: .13),
                blurRadius: 16,
              ),
          ],
        ),
        child: Material(
          type: MaterialType.transparency,
          shape: shape,
          clipBehavior: Clip.antiAlias,
          child: Ink(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xdf242424), Color(0xee151515)],
              ),
            ),
            child: Semantics(
              button: true,
              label: accessibilityDetails.join(', '),
              child: InkWell(
                customBorder: shape,
                onTap: widget.onOpen,
                onHover: (value) => setState(() => _hovered = value),
                onFocusChange: (value) => setState(() => _focused = value),
                hoverColor: Colors.transparent,
                focusColor: Colors.transparent,
                highlightColor: AppColors.accent.withValues(alpha: .09),
                splashFactory: NoSplash.splashFactory,
                mouseCursor: SystemMouseCursors.click,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 220),
                  child: Stack(
                    fit: StackFit.passthrough,
                    children: [
                      if (tag != null && tag.isNotEmpty)
                        Positioned(
                          left: 0,
                          right: 0,
                          bottom: 0,
                          height: 108,
                          child: IgnorePointer(
                            child: AnimatedOpacity(
                              duration: duration,
                              opacity: _hovered ? .14 : .09,
                              child: ResourceTagWatermark(tag: tag),
                            ),
                          ),
                        ),
                      Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(icon, color: AppColors.accent, size: 27),
                                const SizedBox(height: 16),
                                Text(
                                  resource.title,
                                  style: AppTypography.body.copyWith(
                                    color: AppColors.text,
                                    fontSize: 24,
                                    fontWeight: FontWeight.w600,
                                    height: 1.14,
                                    letterSpacing: -.55,
                                  ),
                                ),
                                if (widget.details case final details?) ...[
                                  const SizedBox(height: 9),
                                  Text(
                                    details,
                                    style: const TextStyle(
                                      color: AppColors.muted,
                                    ),
                                  ),
                                ],
                                const SizedBox(height: 18),
                              ],
                            ),
                            Align(
                              alignment: Alignment.bottomRight,
                              child: AnimatedContainer(
                                duration: duration,
                                width: 38,
                                height: 38,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: active
                                      ? AppColors.accent
                                      : AppColors.elevated,
                                  border: Border.all(
                                    color: active
                                        ? AppColors.accent
                                        : AppColors.border,
                                  ),
                                ),
                                child: Icon(
                                  Icons.arrow_outward_rounded,
                                  size: 17,
                                  color: active
                                      ? AppColors.background
                                      : AppColors.text,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    if (!widget.showStar) return tile;
    return Stack(
      fit: StackFit.passthrough,
      children: [
        tile,
        Positioned(
          top: 8,
          right: 8,
          child: ResourceStar(resourceId: resource.id),
        ),
      ],
    );
  }
}
