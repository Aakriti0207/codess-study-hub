import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

class SilkBackground extends StatefulWidget {
  const SilkBackground({
    super.key,
    required this.animate,
    required this.onAvailable,
    required this.child,
  });

  final bool animate;
  final VoidCallback onAvailable;
  final Widget child;

  @override
  State<SilkBackground> createState() => _SilkBackgroundState();
}

class _SilkBackgroundState extends State<SilkBackground>
    with SingleTickerProviderStateMixin {
  late final _clock = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 95),
  );
  ui.FragmentShader? _shader;
  Offset? _pointer;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final program = await ui.FragmentProgram.fromAsset(
        'shaders/silk_mesh.frag',
      );
      if (!mounted) return;
      final shader = program.fragmentShader();
      setState(() => _shader = shader);
      _syncMotion();
      widget.onAvailable();
    } catch (error) {
      debugPrint('Silk background unavailable: $error');
    }
  }

  void _syncMotion() {
    if (_shader != null && widget.animate) {
      _clock.repeat();
    } else {
      _clock.stop();
      _pointer = null;
    }
  }

  @override
  void didUpdateWidget(covariant SilkBackground oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.animate != widget.animate) _syncMotion();
  }

  @override
  void dispose() {
    _clock.dispose();
    _shader?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final shader = _shader;
    return MouseRegion(
      onHover: widget.animate
          ? (event) => _pointer = event.localPosition
          : null,
      onExit: (_) => _pointer = null,
      child: ColoredBox(
        color: AppColors.background,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (shader != null)
              RepaintBoundary(
                child: CustomPaint(
                  painter: _SilkPainter(shader, _clock, () => _pointer),
                ),
              ),
            widget.child,
          ],
        ),
      ),
    );
  }
}

class _SilkPainter extends CustomPainter {
  _SilkPainter(this.shader, this.clock, this.pointer) : super(repaint: clock);

  final ui.FragmentShader shader;
  final Animation<double> clock;
  final Offset? Function() pointer;
  Offset? _position;
  double _hover = 0;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final target = pointer();
    if (target != null) {
      _position = Offset.lerp(_position ?? target, target, .075);
    }
    _hover = ui.lerpDouble(_hover, target == null ? 0 : 1, .075)!;
    final position = _position ?? size.center(Offset.zero);
    shader
      ..setFloat(0, size.width)
      ..setFloat(1, size.height)
      ..setFloat(2, clock.value * 2 * math.pi)
      ..setFloat(3, position.dx / size.width)
      ..setFloat(4, position.dy / size.height)
      ..setFloat(5, _hover);
    canvas.drawRect(Offset.zero & size, Paint()..shader = shader);
  }

  @override
  bool shouldRepaint(covariant _SilkPainter oldDelegate) =>
      shader != oldDelegate.shader;
}
