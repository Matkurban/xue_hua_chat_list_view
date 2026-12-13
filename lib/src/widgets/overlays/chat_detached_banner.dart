import 'package:flutter/widgets.dart';

import '../painters/chat_chevron_painter.dart';

/// 历史独立切片模式（`ChatWindowMode.detached`）下的「回到最新消息」可定制悬浮提示条组件。
///
/// Built-in customizable floating banner displayed in `ChatWindowMode.detached`
/// allowing one-tap return to the live latest message stream.
class ChatDetachedBanner extends StatelessWidget {
  /// 创建历史切片模式悬浮提示横幅实例。
  ///
  /// Creates a [ChatDetachedBanner] widget.
  ///
  /// 参数说明 / Parameters:
  /// - [key]：组件标识键 / Optional widget key.
  /// - [onReturnToLive]：点击返回最新实时消息流的回调 / Return-to-live callback.
  /// - [label]：提示横幅文案（默认英文 `'Viewing older messages · Return to latest'`） /
  ///   Banner label text (`'Viewing older messages · Return to latest'` by default).
  /// - [accentColor]：文字与箭头主色调 / Primary text and chevron accent color.
  /// - [backgroundColor]：胶囊背景填充色 / Capsule background fill color.
  /// - [borderColor]：可选描边颜色（缺省按 [accentColor] 透明度自动派生） /
  ///   Optional border color; derived from [accentColor] when omitted.
  /// - [borderRadius]：圆角半径 / Capsule border radius.
  /// - [padding]：内部边距 / Inner content padding.
  /// - [textStyle]：可选自定义文本样式 / Optional custom text style override.
  /// - [boxShadow]：可选自定义阴影列表 / Optional custom box shadow list.
  /// - [showArrow]：是否展示右侧向下矢量箭头 / Whether to display the trailing chevron.
  /// - [arrowSize]：矢量箭头像素尺寸 / Pixel dimension of the trailing chevron.
  const ChatDetachedBanner({
    super.key,
    required this.onReturnToLive,
    this.label = 'Viewing older messages · Return to latest',
    this.accentColor = const Color(0xFF1D4ED8),
    this.backgroundColor = const Color(0xF5EFF6FF),
    this.borderColor,
    this.borderRadius = const BorderRadius.all(Radius.circular(18)),
    this.padding = const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
    this.textStyle,
    this.boxShadow = const <BoxShadow>[
      BoxShadow(color: Color(0x1E000000), blurRadius: 8, offset: Offset(0, 2)),
    ],
    this.showArrow = true,
    this.arrowSize = 13.0,
  });

  /// 点击一键切回实时最新消息窗口的回调 / Callback returning to the live stream.
  final VoidCallback onReturnToLive;

  /// 横幅显示的提示文本 / Text displayed inside the banner.
  final String label;

  /// 横幅文字与图标强调色 / Accent color for text and chevron icon.
  final Color accentColor;

  /// 横幅背景填充色 / Background color of the banner capsule.
  final Color backgroundColor;

  /// 可选自定义边框颜色 / Optional explicit border color.
  final Color? borderColor;

  /// 横幅圆角配置 / Border radius of the banner capsule.
  final BorderRadiusGeometry borderRadius;

  /// 横幅内边距 / Inner padding around text and arrow.
  final EdgeInsetsGeometry padding;

  /// 可选文本样式覆盖 / Optional text style override.
  final TextStyle? textStyle;

  /// 横幅投影列表 / Shadow list cast by the banner.
  final List<BoxShadow>? boxShadow;

  /// 是否显示右侧向下双箭头 / Whether to render the downward chevron icon.
  final bool showArrow;

  /// 右侧矢量箭头正方形尺寸 / Square size of the chevron icon in pixels.
  final double arrowSize;

  /// 构建可定制样式的历史切片悬浮提示横幅。
  ///
  /// Builds the customizable detached-window indicator banner.
  ///
  /// 参数说明 / Parameters:
  /// - [context]：构建上下文 / Active build context.
  ///
  /// 返回值 / Returns:
  /// - `Widget`：历史切片悬浮提示条组件 / Detached-mode floating banner widget.
  @override
  Widget build(BuildContext context) {
    final TextStyle effectiveStyle = TextStyle(
      color: accentColor,
      fontSize: 12,
      fontWeight: FontWeight.w600,
    ).merge(textStyle);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onReturnToLive,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: borderRadius,
          border: Border.all(
            color: borderColor ?? accentColor.withValues(alpha: 0.28),
          ),
          boxShadow: boxShadow,
        ),
        child: Padding(
          padding: padding,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Flexible(child: Text(label, style: effectiveStyle)),
              if (showArrow) ...<Widget>[
                const SizedBox(width: 6),
                CustomPaint(
                  size: Size.square(arrowSize),
                  painter: ChatChevronPainter(
                    color: effectiveStyle.color ?? accentColor,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
