import 'package:flutter/material.dart';

import '../../../core/constants/app_breakpoints.dart';
import '../widgets/discovery_panel.dart';
import '../widgets/hero_content.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final wide = constraints.maxWidth >= AppBreakpoints.twoColumnHome;
      final inset = wide ? 24.0 : 20.0;
      const maxDesktopWidth = 1320.0;
      final contentWidth = (constraints.maxWidth - 2 * inset).clamp(
        0.0,
        maxDesktopWidth,
      );
      return SingleChildScrollView(
        padding: EdgeInsets.symmetric(
          horizontal: inset,
          vertical: wide ? 34 : 24,
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: wide
                ? (constraints.maxHeight - 68).clamp(0.0, double.infinity)
                : 0,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: wide ? maxDesktopWidth : 560,
              ),
              child: wide
                  ? Row(
                      children: [
                        const Expanded(child: HeroContent(desktop: true)),
                        const SizedBox(width: 30),
                        SizedBox(
                          width: (contentWidth * .51).clamp(0.0, 630.0),
                          child: const DiscoveryPanel(),
                        ),
                      ],
                    )
                  : const Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        HeroContent(),
                        SizedBox(height: 32),
                        DiscoveryPanel(),
                      ],
                    ),
            ),
          ),
        ),
      );
    },
  );
}
