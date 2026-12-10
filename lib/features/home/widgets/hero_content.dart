import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';

class HeroContent extends StatelessWidget {
  const HeroContent({super.key, this.desktop = false});

  final bool desktop;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final size = (constraints.maxWidth * (desktop ? .20 : .205)).clamp(
        42.0,
        desktop ? 116.0 : 104.0,
      );
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'BUILT FOR STUDENTS, BY STUDENTS',
            style: AppTypography.label,
          ),
          const SizedBox(height: 22),
          Semantics(
            header: true,
            child: Text.rich(
              const TextSpan(
                children: [
                  TextSpan(text: 'Less searching.\nMore '),
                  TextSpan(
                    text: 'studying',
                    style: TextStyle(
                      fontStyle: FontStyle.italic,
                      color: AppColors.accent,
                    ),
                  ),
                  TextSpan(
                    text: '.',
                    style: TextStyle(fontStyle: FontStyle.italic),
                  ),
                ],
              ),
              style: AppTypography.display.copyWith(
                fontSize: size,
                color: AppColors.text,
                letterSpacing: -size * .025,
              ),
            ),
          ),
          const SizedBox(height: 24),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Text(
              'From your first semester to your final exam. Find notes, previous year papers and curated learning resources for your university.',
              style: TextStyle(
                color: AppColors.muted,
                fontSize: desktop ? 16 : 15,
                height: 1.65,
              ),
            ),
          ),
          const SizedBox(height: 28),
          const Text(
            'NO SIGN-UP REQUIRED TO EXPLORE',
            style: TextStyle(
              color: AppColors.muted,
              fontSize: 10,
              letterSpacing: 1.55,
            ),
          ),
        ],
      );
    },
  );
}
