import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';

class ResourceTagWatermark extends StatelessWidget {
  const ResourceTagWatermark({super.key, required this.tag});

  final String tag;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: LayoutBuilder(
      builder: (context, constraints) => Align(
        alignment: Alignment.bottomLeft,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.bottomLeft,
          child: Text(
            tag.toUpperCase(),
            maxLines: 1,
            softWrap: false,
            textScaler: TextScaler.noScaling,
            style: AppTypography.body.copyWith(
              color: AppColors.accent,
              fontSize: (constraints.maxWidth * .28).clamp(36.0, 108.0),
              height: 1,
              fontWeight: FontWeight.w900,
              letterSpacing: -2,
            ),
          ),
        ),
      ),
    ),
  );
}
