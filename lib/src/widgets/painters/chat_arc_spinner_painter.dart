import 'dart:math' as math;

import 'package:flutter/rendering.dart';

/// 零 Material 依赖的轻量圆弧旋转加载指示器画笔。
///
/// Zero-Material custom painter rendering a crisp rotating arc spinner for
/// directional pagination indicators.
class ChatArcSpinnerPainter extends CustomPainter {
  /// 创建圆弧加载指示器画笔实例。
  ///
  /// Creates a [ChatArcSpinnerPainter] instance.
  ///
  /// 参数说明 / Parameters:
  /// - [progress]：旋转归一化进度（`0.0..1.0`） / Normalized rotation (`0.0..1.0`).
  /// - [color]：圆弧描边主色调 / Stroke color of the spinner arc.
  /// - [strokeWidth]：圆弧线条粗细（默认 `2.0`） / Stroke width in logical pixels.
  const ChatArcSpinnerPainter({
    required this.progress,
    required this.color,
    this.strokeWidth = 2.0,
  });

  /// 当前旋转周期进度（`0.0..1.0`）。
  ///
  /// Normalized rotation progress (`0.0..1.0`).
  final double progress;

  /// 圆弧颜色。
  ///
  /// Foreground arc stroke color.
  final Color color;

  /// 描边线宽。
  ///
  /// Stroke width in logical pixels.
  final double strokeWidth;

  /// 在画布中心绘制圆角轨道与旋转圆弧。
  ///
  /// Paints the background track and rotating foreground arc onto [canvas].
  ///
  /// 参数说明 / Parameters:
  /// - [canvas]：目标绘制画布 / Target drawing canvas.
  /// - [size]：绘制区域尺寸 / Available paint size.
  @override
  void paint(Canvas canvas, Size size) {
    final Offset center = size.center(Offset.zero);
    final double radius = (math.min(size.width, size.height) - strokeWidth) / 2;
    final Rect rect = Rect.fromCircle(center: center, radius: radius);

    final Paint trackPaint = Paint()
      ..color = color.withValues(alpha: 0.18)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    canvas.drawCircle(center, radius, trackPaint);

    final Paint arcPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = strokeWidth;
    final double startAngle = progress * math.pi * 2.0 - math.pi / 2.0;
    canvas.drawArc(rect, startAngle, math.pi * 1.35, false, arcPaint);
  }

  /// 判断画笔属性变化时是否需要重绘。
  ///
  /// Determines whether repainting is required when [oldDelegate] updates.
  ///
  /// 参数说明 / Parameters:
  /// - [oldDelegate]：上一帧旧画笔实例 / Previous painter delegate.
  ///
  /// 返回值 / Returns:
  /// - `bool`：进度、颜色或线宽变化时返回 `true` / `true` when properties differ.
  @override
  bool shouldRepaint(ChatArcSpinnerPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.color != color ||
        oldDelegate.strokeWidth != strokeWidth;
  }
}
