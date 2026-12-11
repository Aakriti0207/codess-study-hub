import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_breakpoints.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../data/models/subject_offering.dart';
import '../../../shared/widgets/tubelight_tab_bar.dart';
import '../widgets/contextual_assistant.dart';
import '../widgets/resource_list.dart';
import '../widgets/syllabus_units.dart';

class SubjectWorkspace extends StatefulWidget {
  const SubjectWorkspace({
    super.key,
    required this.offering,
    this.initialTab = ResourceTab.syllabus,
  });

  final ResourceTab initialTab;

  final SubjectOffering offering;

  @override
  State<SubjectWorkspace> createState() => _SubjectWorkspaceState();
}

class _SubjectWorkspaceState extends State<SubjectWorkspace> {
  late ResourceTab _tab = widget.initialTab;
  final _expanded = <int>{};

  List<String> get _prompts => switch (_tab) {
    ResourceTab.syllabus => ['Summarize Unit I', 'Plan my syllabus revision'],
    ResourceTab.notes => [
      'Make a notes checklist',
      'Suggest revision questions',
    ],
    ResourceTab.pyqs => [
      'Plan a timed practice session',
      'Explain how to review my answers',
    ],
    ResourceTab.playlists => [
      'Suggest a viewing order',
      'Make a video study plan',
    ],
    ResourceTab.lab => ['Make a practical checklist', 'Suggest viva questions'],
  };

  @override
  Widget build(BuildContext context) {
    final offering = widget.offering;
    final tabs = [
      for (final tab in ResourceTab.values)
        if (tab != ResourceTab.lab || offering.hasLab) tab,
    ];
    final active = tabs.contains(_tab) ? _tab : ResourceTab.syllabus;
    final academicContext =
        '${offering.institution} · ${offering.branch} · '
        'Semester ${offering.semester} · ${offering.subject.code}';
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final split = offering.subject.title.lastIndexOf(' ');
    final first = split < 0
        ? ''
        : offering.subject.title.substring(0, split + 1);
    final last = offering.subject.title.substring(split + 1);
    final viewport = MediaQuery.sizeOf(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final desktop =
            viewport.width >= AppBreakpoints.navigationRail &&
            width >= AppBreakpoints.navigationRail - 80 &&
            constraints.maxHeight >= 350;
        final horizontalPadding = desktop ? width * .06 : 18.0;
        final headingSize = desktop
            ? (width * .075).clamp(64.0, 76.0)
            : (width * .11).clamp(36.0, 60.0);
        return Stack(
          fit: StackFit.expand,
          children: [
            SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                horizontalPadding,
                10,
                horizontalPadding,
                80,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      TextButton(
                        onPressed: () => context.go('/'),
                        child: const Text('Home'),
                      ),
                      const Icon(Icons.chevron_right_rounded, size: 15),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        child: Text(
                          offering.subject.code,
                          style: const TextStyle(color: AppColors.muted),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Semantics(
                    header: true,
                    child: Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(text: first),
                          TextSpan(
                            text: last,
                            style: const TextStyle(
                              color: AppColors.accent,
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                        ],
                      ),
                      textAlign: TextAlign.center,
                      style: AppTypography.display.copyWith(
                        fontSize: headingSize,
                        letterSpacing: -headingSize * .024,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    academicContext,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: AppColors.muted),
                  ),
                  const SizedBox(height: 9),
                  const Text(
                    'Illustrative syllabus and resources · Mock data',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.muted, fontSize: 12),
                  ),
                  const SizedBox(height: 30),
                  TubelightTabBar(
                    labels: [for (final tab in tabs) tab.label],
                    selectedIndex: tabs.indexOf(active),
                    onSelected: (index) => setState(() => _tab = tabs[index]),
                  ),
                  const SizedBox(height: 20),
                  AnimatedSwitcher(
                    duration: reduceMotion
                        ? Duration.zero
                        : const Duration(milliseconds: 200),
                    layoutBuilder: (current, previous) => Stack(
                      alignment: Alignment.topCenter,
                      children: [
                        for (final child in previous)
                          Positioned.fill(
                            child: ExcludeSemantics(
                              child: ExcludeFocus(
                                child: IgnorePointer(
                                  child: OverflowBox(
                                    alignment: Alignment.topCenter,
                                    maxHeight: double.infinity,
                                    child: child,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ?current,
                      ],
                    ),
                    child: active == ResourceTab.syllabus
                        ? SyllabusUnits(
                            key: ValueKey(active),
                            units: offering.syllabus,
                            expanded: _expanded,
                            onToggle: (index) => setState(() {
                              if (!_expanded.add(index)) {
                                _expanded.remove(index);
                              }
                            }),
                          )
                        : ResourceList(
                            key: ValueKey(active),
                            tab: active,
                            offering: offering,
                          ),
                  ),
                ],
              ),
            ),
            ContextualAssistant(
              desktop: desktop,
              subject: offering.subject.title,
              courseId: offering.id,
              academicContext: academicContext,
              section: active.label,
              prompts: _prompts,
            ),
          ],
        );
      },
    );
  }
}
