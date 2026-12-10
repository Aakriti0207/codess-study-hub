import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import 'college_search_form.dart';
import 'universal_search.dart';

class DiscoveryPanel extends StatelessWidget {
  const DiscoveryPanel({super.key});

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => Container(
      padding: EdgeInsets.all(constraints.maxWidth < 400 ? 20 : 34),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
        gradient: RadialGradient(
          center: Alignment.topRight,
          radius: .82,
          colors: [
            Color.lerp(
              AppColors.surface,
              AppColors.accent,
              .045,
            )!.withValues(alpha: .92),
            AppColors.surface.withValues(alpha: .89),
          ],
        ),
        boxShadow: const [BoxShadow(color: Color(0x38000000), blurRadius: 24)],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const UniversalSearch(),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 26),
            child: LayoutBuilder(
              builder: (context, constraints) => Row(
                children: [
                  const Expanded(child: Divider(color: AppColors.border)),
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: constraints.maxWidth * .9,
                    ),
                    child: const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 10),
                      child: Text(
                        'OR BROWSE BY COLLEGE',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: AppColors.muted,
                          fontSize: 10,
                          letterSpacing: 1.3,
                        ),
                      ),
                    ),
                  ),
                  const Expanded(child: Divider(color: AppColors.border)),
                ],
              ),
            ),
          ),
          const CollegeSearchForm(),
        ],
      ),
    ),
  );
}
