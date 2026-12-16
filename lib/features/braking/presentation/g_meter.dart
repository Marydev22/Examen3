import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';

/// Velocímetro de desaceleración con la marca del umbral de frenazo.
class GMeter extends StatelessWidget {
  const GMeter({super.key, required this.value, required this.threshold});

  static const max = 12.0;

  final double value;
  final double threshold;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final over = value >= threshold;

    return Semantics(
      label:
          'Acelerómetro ${value.toStringAsFixed(1)} metros por segundo '
          'al cuadrado',
      child: AspectRatio(
        aspectRatio: 1.35,
        child: TweenAnimationBuilder<double>(
          tween: Tween(end: value.clamp(0, max).toDouble()),
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          builder: (context, animated, child) => CustomPaint(
            painter: _DialPainter(
              fraction: animated / max,
              thresholdFraction: threshold / max,
              color: over ? AppColors.coral : AppColors.aqua,
              track: scheme.surfaceContainer,
            ),
            child: child,
          ),
          child: Center(
            child: FittedBox(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    value.toStringAsFixed(1),
                    style: TextStyle(
                      fontSize: 64,
                      fontWeight: FontWeight.w300,
                      fontFeatures: const [FontFeature.tabularFigures()],
                      color: over ? AppColors.coral : scheme.onSurface,
                    ),
                  ),
                  const Text('m/s²'),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DialPainter extends CustomPainter {
  _DialPainter({
    required this.fraction,
    required this.thresholdFraction,
    required this.color,
    required this.track,
  });

  static const _start = pi * 0.8;
  static const _sweep = pi * 1.4;

  final double fraction;
  final double thresholdFraction;
  final Color color;
  final Color track;

  @override
  void paint(Canvas canvas, Size size) {
    final radius = min(size.width / 2, size.height / 1.7) - 12;
    final center = Offset(size.width / 2, radius + 12);
    final rect = Rect.fromCircle(center: center, radius: radius);
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 14;

    canvas.drawArc(rect, _start, _sweep, false, stroke..color = track);
    if (fraction > 0) {
      canvas.drawArc(
        rect,
        _start,
        _sweep * fraction,
        false,
        stroke..color = color,
      );
    }

    final angle = _start + _sweep * thresholdFraction;
    final direction = Offset(cos(angle), sin(angle));
    canvas.drawLine(
      center + direction * (radius - 14),
      center + direction * (radius + 12),
      Paint()
        ..color = AppColors.coral
        ..strokeWidth = 3,
    );
  }

  @override
  bool shouldRepaint(_DialPainter old) =>
      old.fraction != fraction || old.color != color || old.track != track;
}
