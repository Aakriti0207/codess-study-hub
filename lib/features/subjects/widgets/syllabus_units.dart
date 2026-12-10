import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';

const syllabusUnitLabels = ['UNIT I', 'UNIT II', 'UNIT III', 'UNIT IV'];

class SyllabusUnits extends StatelessWidget {
  const SyllabusUnits({
    super.key,
    required this.units,
    required this.expanded,
    required this.onToggle,
  });

  final List<String> units;
  final Set<int> expanded;
  final ValueChanged<int> onToggle;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (var index = 0; index < units.length; index++)
        _SyllabusUnit(
          label: syllabusUnitLabels[index],
          content: units[index],
          expanded: expanded.contains(index),
          onToggle: () => onToggle(index),
        ),
    ],
  );
}

class _SyllabusUnit extends StatelessWidget {
  const _SyllabusUnit({
    required this.label,
    required this.content,
    required this.expanded,
    required this.onToggle,
  });

  final String label;
  final String content;
  final bool expanded;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 280);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Divider(height: 1, color: AppColors.border),
        Semantics(
          expanded: expanded,
          child: TextButton(
            onPressed: onToggle,
            style: TextButton.styleFrom(
              foregroundColor: AppColors.text,
              shape: const RoundedRectangleBorder(),
              minimumSize: const Size(0, 72),
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 19),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    label,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      letterSpacing: .7,
                    ),
                  ),
                ),
                AnimatedRotation(
                  turns: expanded ? .5 : 0,
                  duration: duration,
                  child: const Icon(
                    Icons.expand_more_rounded,
                    color: AppColors.text,
                    size: 26,
                  ),
                ),
              ],
            ),
          ),
        ),
        TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: expanded ? 1 : 0),
          duration: duration,
          curve: Curves.easeInOutCubic,
          builder: (context, fraction, child) => fraction == 0
              ? const SizedBox.shrink()
              : ClipRect(
                  child: Align(
                    alignment: Alignment.topLeft,
                    heightFactor: fraction,
                    child: ExcludeSemantics(excluding: !expanded, child: child),
                  ),
                ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 0, 18, 23),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: Text(
                content,
                style: const TextStyle(fontSize: 16, height: 1.7),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
