import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/app_breakpoints.dart';
import '../../core/theme/app_colors.dart';
import '../../data/models/mock_role.dart';
import '../../features/saved/mock_auth.dart';
import '../../features/saved/saved_session.dart';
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
    final typingInAssistant =
        widget.path == '/ai-assistant' &&
        MediaQuery.viewInsetsOf(context).bottom > 0;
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
                _page(
                  home,
                  compact,
                  reducedMotion,
                  constraints.maxWidth,
                  hideHeader: typingInAssistant,
                ),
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
          bottomNavigationBar:
              compact && !widget.fullscreen && !typingInAssistant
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

  Widget _page(
    bool home,
    bool compact,
    bool reducedMotion,
    double width, {
    bool hideHeader = false,
  }) => SafeArea(
    child: Column(
      children: [
        if (!widget.fullscreen && !hideHeader)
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
                if (home)
                  Flexible(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (_silkAvailable && !reducedMotion)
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
                        Flexible(child: _HomeAccountButton(compact: compact)),
                      ],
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

enum _AccountAction { workspace, switchRole, signOut }

class _HomeAccountButton extends StatelessWidget {
  const _HomeAccountButton({required this.compact});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    final session = SavedSession.maybeOf(context);
    if (session == null) return const SizedBox.shrink();
    final auth = session.auth;
    final role = auth.role;
    if (role == null) {
      return OutlinedButton(
        onPressed: session.loading || session.unavailable
            ? null
            : () => showMockLogin(context, auth),
        child: const Text('Sign in', maxLines: 1),
      );
    }
    final roleLabel = switch (role) {
      MockRole.student => 'Demo student',
      MockRole.moderator => 'Demo moderator',
      MockRole.administrator => 'Demo administrator',
    };
    return PopupMenuButton<_AccountAction>(
      tooltip: 'Account menu: $roleLabel',
      onSelected: (action) async {
        switch (action) {
          case _AccountAction.workspace:
            context.go(role == MockRole.administrator ? '/admin' : '/profile');
          case _AccountAction.switchRole:
            await showMockLogin(context, auth);
          case _AccountAction.signOut:
            try {
              await auth.signOut();
            } catch (_) {
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Could not sign out. Try again.'),
                  ),
                );
              }
            }
        }
      },
      itemBuilder: (context) => [
        PopupMenuItem(enabled: false, child: Text('$roleLabel · Simulated')),
        if (role != MockRole.moderator)
          PopupMenuItem(
            value: _AccountAction.workspace,
            child: Text(
              role == MockRole.administrator
                  ? 'Admin workspace'
                  : 'Student profile',
            ),
          ),
        const PopupMenuItem(
          value: _AccountAction.switchRole,
          child: Text('Switch demo role'),
        ),
        const PopupMenuItem(
          value: _AccountAction.signOut,
          child: Text('Sign out'),
        ),
      ],
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
        child: compact
            ? const Icon(Icons.account_circle_outlined)
            : Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.account_circle_outlined, size: 20),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(roleLabel, overflow: TextOverflow.ellipsis),
                  ),
                  const Icon(Icons.expand_more, size: 18),
                ],
              ),
      ),
    );
  }
}
