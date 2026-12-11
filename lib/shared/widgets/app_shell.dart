import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/app_breakpoints.dart';
import '../../core/theme/app_colors.dart';
import 'floating_sidebar.dart';
import 'silk_background.dart';
import 'subject_search_field.dart';

class AppShell extends StatefulWidget {
  const AppShell({
    super.key,
    required this.path,
    required this.child,
    this.fullscreen = false,
  });

  final bool fullscreen;

  final String path;
  final Widget child;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  bool _paused = false;
  bool _silkAvailable = false;

  @override
  void didUpdateWidget(covariant AppShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.path != '/') _silkAvailable = false;
  }

  @override
  Widget build(BuildContext context) {
    final home = widget.path == '/';
    final reducedMotion = MediaQuery.disableAnimationsOf(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact =
            constraints.maxWidth < AppBreakpoints.navigationRail ||
            constraints.maxHeight < 430;
        return Scaffold(
          body: Stack(
            fit: StackFit.expand,
            children: [
              if (home)
                SilkBackground(
                  animate: !_paused && !reducedMotion,
                  onAvailable: () => setState(() => _silkAvailable = true),
                  child: _page(
                    home,
                    compact,
                    reducedMotion,
                    constraints.maxWidth,
                  ),
                )
              else
                _page(home, compact, reducedMotion, constraints.maxWidth),
              if (!compact && !widget.fullscreen)
                Align(
                  alignment: Alignment.centerLeft,
                  child: SafeArea(
                    child: Padding(
                      padding: const EdgeInsets.only(left: 20),
                      child: FloatingSidebar(path: widget.path, compact: false),
                    ),
                  ),
                ),
            ],
          ),
          bottomNavigationBar: compact && !widget.fullscreen
              ? SafeArea(
                  top: false,
                  minimum: const EdgeInsets.fromLTRB(10, 4, 10, 8),
                  child: FloatingSidebar(path: widget.path, compact: true),
                )
              : null,
        );
      },
    );
  }

  Widget _page(bool home, bool compact, bool reducedMotion, double width) =>
      SafeArea(
        child: Column(
          children: [
            if (!widget.fullscreen)
              Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: compact ? 16 : 30,
                  vertical: 8,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        maxWidth: compact ? width * .49 : 300,
                      ),
                      child: TextButton(
                        onPressed: () => context.go('/'),
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.text,
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.code_rounded,
                              color: AppColors.accent,
                              size: 21,
                            ),
                            SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                'Codess Cafe',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 16,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (!home) ...[
                      const SizedBox(width: 12),
                      Flexible(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 312),
                          child: const SubjectSearchField(),
                        ),
                      ),
                    ],
                    if (home && _silkAvailable && !reducedMotion)
                      IconButton(
                        tooltip: _paused
                            ? 'Resume background motion'
                            : 'Pause background motion',
                        color: AppColors.muted,
                        onPressed: () => setState(() => _paused = !_paused),
                        icon: Icon(
                          _paused
                              ? Icons.play_arrow_outlined
                              : Icons.pause_rounded,
                          size: 20,
                        ),
                      ),
                  ],
                ),
              ),
            Expanded(
              child: Padding(
                padding: EdgeInsets.only(
                  left: compact || widget.fullscreen ? 0 : 80,
                ),
                child: widget.child,
              ),
            ),
          ],
        ),
      );
}
