import 'package:flutter/rendering.dart';

/// 零外部图标字体依赖的矢量双向箭头画笔（用于未读气泡、提及胶囊与历史横幅）。
///
/// Zero-font-dependency vector chevron painter rendering directional arrows for
/// floating unread, mention, and detached-window pills.
class ChatChevronPainter extends CustomPainter {
  /// 创建矢量箭头画笔实例。
  ///
  /// Creates a [ChatChevronPainter] instance.
  ///
  /// 参数说明 / Parameters:
  /// - [color]：箭头描边颜色 / Stroke color of the chevron lines.
  /// - [pointUp]：箭头是否朝上（`false` 时朝下） / Whether arrow points upward.
  /// - [doubleArrow]：是否绘制双层叠影箭头 / Whether to draw a double chevron.
  const ChatChevronPainter({
    required this.color,
    this.pointUp = false,
    this.doubleArrow = true,
  });

  /// 箭头线条颜色。
  ///
  /// Stroke color of the chevron lines.
  final Color color;

  /// 是否朝向顶部方向（`true` 向上，`false` 向下）。
  ///
  /// Whether the chevron points upward (`true`) or downward (`false`).
  final bool pointUp;

  /// 是否绘制双箭头样式。
  ///
  /// Whether to render a stacked double-chevron motif.
  final bool doubleArrow;

  /// 在指定尺寸区域内绘制抗锯齿圆角矢量折线箭头。
  ///
  /// Paints anti-aliased rounded vector chevron strokes onto [canvas].
  ///
  /// 参数说明 / Parameters:
  /// - [canvas]：目标画布 / Target canvas.
  /// - [size]：可用绘制尺寸 / Available paint size.
  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.75
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final double left = size.width * 0.22;
    final double midX = size.width * 0.50;
    final double right = size.width * 0.78;

    void drawSingle(double baseY, double tipY) {
      final Path path = Path()
        ..moveTo(left, baseY)
        ..lineTo(midX, tipY)
        ..lineTo(right, baseY);
      canvas.drawPath(path, paint);
    }

    if (!doubleArrow) {
      if (pointUp) {
        drawSingle(size.height * 0.68, size.height * 0.34);
      } else {
        drawSingle(size.height * 0.34, size.height * 0.68);
      }
      return;
    }

    if (pointUp) {
      drawSingle(size.height * 0.52, size.height * 0.20);
      drawSingle(size.height * 0.82, size.height * 0.50);
    } else {
      drawSingle(size.height * 0.20, size.height * 0.52);
      drawSingle(size.height * 0.50, size.height * 0.82);
    }
  }

  /// 判断新旧画笔属性变化时是否需要触发重绘。
  ///
  /// Checks whether repainting is required when [oldDelegate] changes.
  ///
  /// 参数说明 / Parameters:
  /// - [oldDelegate]：旧画笔实例 / Previous painter delegate.
  ///
  /// 返回值 / Returns:
  /// - `bool`：属性变化时返回 `true` / `true` when properties differ.
  @override
  bool shouldRepaint(ChatChevronPainter oldDelegate) {
    return oldDelegate.color != color ||
        oldDelegate.pointUp != pointUp ||
        oldDelegate.doubleArrow != doubleArrow;
  }
}
