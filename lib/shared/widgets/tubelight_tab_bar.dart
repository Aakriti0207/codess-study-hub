import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';

import '../../core/constants/app_breakpoints.dart';
import '../../core/theme/app_colors.dart';

class TubelightTabBar extends StatefulWidget {
  const TubelightTabBar({
    super.key,
    required this.labels,
    required this.selectedIndex,
    required this.onSelected,
  }) : assert(labels.length > 0),
       assert(selectedIndex >= 0 && selectedIndex < labels.length);

  final List<String> labels;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  State<TubelightTabBar> createState() => _TubelightTabBarState();
}

class _TubelightTabBarState extends State<TubelightTabBar>
    with SingleTickerProviderStateMixin {
  late final _position = AnimationController.unbounded(
    vsync: this,
    value: widget.selectedIndex.toDouble(),
  );
  final _focusNodes = <FocusNode>[];
  final _tabKeys = <GlobalKey>[];
  bool _reducedMotion = false;

  @override
  void initState() {
    super.initState();
    _updateTabs();
  }

  void _updateTabs() {
    while (_focusNodes.length < widget.labels.length) {
      _focusNodes.add(FocusNode());
      _tabKeys.add(GlobalKey());
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reducedMotion = MediaQuery.disableAnimationsOf(context);
    if (_reducedMotion) _position.value = widget.selectedIndex.toDouble();
  }

  @override
  void didUpdateWidget(covariant TubelightTabBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    _updateTabs();
    final target = widget.selectedIndex.toDouble();
    if (_reducedMotion || oldWidget.labels.length != widget.labels.length) {
      _position.value = target;
    } else if (oldWidget.selectedIndex != widget.selectedIndex) {
      _position.animateWith(
        SpringSimulation(
          const SpringDescription(mass: 1, stiffness: 300, damping: 30),
          _position.value,
          target,
          _position.velocity,
        ),
      );
    }
    if (oldWidget.selectedIndex != widget.selectedIndex ||
        oldWidget.labels.length != widget.labels.length) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _revealSelected(animate: !_reducedMotion),
      );
    }
  }

  void _revealSelected({bool animate = false}) {
    if (!mounted) return;
    final tab = _tabKeys[widget.selectedIndex].currentContext;
    final object = tab?.findRenderObject();
    if (tab == null || object == null) return;
    final position = Scrollable.of(tab, axis: Axis.horizontal).position;
    if (position.maxScrollExtent == 0) return;
    final viewport = RenderAbstractViewport.of(object);
    final start = viewport.getOffsetToReveal(object, 0).offset;
    final end = viewport.getOffsetToReveal(object, 1).offset;
    final target = position.pixels
        .clamp(math.min(end, start), start)
        .clamp(position.minScrollExtent, position.maxScrollExtent)
        .toDouble();
    if (target == position.pixels) return;
    if (animate) {
      position.animateTo(
        target,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
      );
    } else {
      position.jumpTo(target);
    }
  }

  @override
  void dispose() {
    _position.dispose();
    for (final node in _focusNodes) {
      node.dispose();
    }
    super.dispose();
  }

  void _select(int index, {bool focus = false}) {
    if (focus) _focusNodes[index].requestFocus();
    widget.onSelected(index);
  }

  @override
  Widget build(BuildContext context) {
    final desktop =
        MediaQuery.sizeOf(context).width >= AppBreakpoints.navigationRail;
    final style = Theme.of(context).textTheme.labelLarge!
        .copyWith(fontWeight: FontWeight.w600, fontSize: desktop ? 15 : 14);
    final direction = Directionality.of(context);
    final step = direction == TextDirection.ltr ? 1 : -1;
    var minimumWidth = 65.0;
    for (final label in widget.labels) {
      final painter = TextPainter(
        text: TextSpan(text: label, style: style),
        textDirection: direction,
        textScaler: MediaQuery.textScalerOf(context),
      )..layout();
      minimumWidth = math.max(minimumWidth, painter.width.ceilToDouble() + 26);
      painter.dispose();
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        const outerPadding = 5.0;
        final count = widget.labels.length;
        final tabWidth = math.max(
          minimumWidth,
          (constraints.maxWidth - outerPadding * 2) / count,
        );
        return DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                AppColors.elevated.withValues(alpha: .68),
                AppColors.surface.withValues(alpha: .80),
              ],
            ),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: AppColors.border),
          ),
          child: Padding(
            padding: const EdgeInsets.all(outerPadding),
            child: NotificationListener<ScrollMetricsNotification>(
              onNotification: (notification) {
                WidgetsBinding.instance.addPostFrameCallback(
                  (_) => _revealSelected(),
                );
                return false;
              },
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Stack(
                  children: [
                    AnimatedBuilder(
                      animation: _position,
                      builder: (context, child) {
                        final value = _position.value.clamp(0.0, count - 1.0);
                        return PositionedDirectional(
                          start: value * tabWidth,
                          width: tabWidth,
                          top: 0,
                          bottom: 0,
                          child: child!,
                        );
                      },
                      child: const IgnorePointer(child: _Tubelight()),
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (
                          var index = 0;
                          index < widget.labels.length;
                          index++
                        )
                          SizedBox(
                            key: _tabKeys[index],
                            width: tabWidth,
                            child: CallbackShortcuts(
                              bindings: {
                                const SingleActivator(
                                  LogicalKeyboardKey.arrowLeft,
                                ): () => _select(
                                  (index - step) % count,
                                  focus: true,
                                ),
                                const SingleActivator(
                                  LogicalKeyboardKey.arrowRight,
                                ): () => _select(
                                  (index + step) % count,
                                  focus: true,
                                ),
                                const SingleActivator(
                                  LogicalKeyboardKey.home,
                                ): () =>
                                    _select(0, focus: true),
                                const SingleActivator(
                                  LogicalKeyboardKey.end,
                                ): () =>
                                    _select(count - 1, focus: true),
                              },
                              child: Semantics(
                                selected: index == widget.selectedIndex,
                                child: TextButton(
                                  focusNode: _focusNodes[index],
                                  onPressed: () => _select(index),
                                  style: TextButton.styleFrom(
                                    padding: const EdgeInsets.fromLTRB(
                                      8,
                                      15,
                                      8,
                                      10,
                                    ),
                                    minimumSize: Size(0, desktop ? 52 : 48),
                                    tapTargetSize:
                                        MaterialTapTargetSize.shrinkWrap,
                                    foregroundColor: AppColors.text,
                                    overlayColor: AppColors.accent,
                                  ),
                                  child: AnimatedDefaultTextStyle(
                                    duration: _reducedMotion
                                        ? Duration.zero
                                        : const Duration(milliseconds: 150),
                                    style: style.copyWith(
                                      color: index == widget.selectedIndex
                                          ? AppColors.text
                                          : AppColors.muted,
                                    ),
                                    child: Text(
                                      widget.labels[index],
                                      maxLines: 1,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _Tubelight extends StatelessWidget {
  const _Tubelight();

  @override
  Widget build(BuildContext context) => Stack(
    alignment: Alignment.topCenter,
    children: [
      Positioned(
        left: 3,
        right: 3,
        top: 5,
        bottom: 0,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.elevated,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: AppColors.border),
          ),
        ),
      ),
      Container(
        width: 32,
        height: 3,
        decoration: BoxDecoration(
          color: AppColors.accent,
          borderRadius: BorderRadius.circular(3),
          boxShadow: [
            BoxShadow(
              color: AppColors.accent.withValues(alpha: .55),
              blurRadius: 9,
              spreadRadius: 1,
              offset: const Offset(0, 4),
            ),
          ],
        ),
      ),
    ],
  );
}
