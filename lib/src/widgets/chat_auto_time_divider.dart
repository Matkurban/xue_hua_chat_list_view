import 'package:flutter/widgets.dart';

/// 默认内置可定制自动时间分组分隔条组件（在相邻消息时间跨度超过阈值时展示）。
///
/// Customizable default inline time grouping divider rendered above messages
/// when adjacent timestamps exceed the configured grouping interval.
class ChatAutoTimeDivider extends StatelessWidget {
  /// 创建自动时间分隔条实例。
  ///
  /// Creates a [ChatAutoTimeDivider] widget.
  ///
  /// 参数说明 / Parameters:
  /// - [key]：组件标识键 / Optional widget key.
  /// - [label]：格式化后的时间字符串 / Formatted timestamp string to display.
  /// - [backgroundColor]：分隔胶囊背景色 / Background color of the divider pill.
  /// - [textColor]：默认文字颜色 / Default label text color.
  /// - [textStyle]：可选文本样式覆盖 / Optional text style override.
  /// - [borderRadius]：胶囊圆角半径 / Border radius of the divider pill.
  /// - [padding]：胶囊内边距 / Inner padding around [label].
  /// - [margin]：外围上下外边距 / Outer margin around the divider row.
  /// - [alignment]：分隔条水平对齐位置 / Alignment within the row (`Alignment.center`).
  const ChatAutoTimeDivider({
    super.key,
    required this.label,
    this.backgroundColor = const Color(0x14000000),
    this.textColor = const Color(0xFF64748B),
    this.textStyle,
    this.borderRadius = const BorderRadius.all(Radius.circular(10)),
    this.padding = const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
    this.margin = const EdgeInsets.symmetric(vertical: 8),
    this.alignment = Alignment.center,
  });

  /// 显示的友好时间文本 / Human-friendly timestamp label text.
  final String label;

  /// 胶囊背景填充色 / Background fill color of the capsule.
  final Color backgroundColor;

  /// 默认时间文字颜色 / Default text color when [textStyle] omits color.
  final Color textColor;

  /// 可选自定义文本样式覆盖 / Optional custom text style override.
  final TextStyle? textStyle;

  /// 胶囊圆角半径 / Border radius of the time capsule.
  final BorderRadiusGeometry borderRadius;

  /// 胶囊内部边距 / Inner padding inside the capsule.
  final EdgeInsetsGeometry padding;

  /// 分隔条外部边距 / Outer margin surrounding the divider.
  final EdgeInsetsGeometry margin;

  /// 分隔条对齐方式 / Horizontal alignment of the divider capsule.
  final AlignmentGeometry alignment;

  /// 构建可定制样式的半透明圆角时间分隔胶囊。
  ///
  /// Builds the customizable translucent time divider pill.
  ///
  /// 参数说明 / Parameters:
  /// - [context]：构建上下文 / Active build context.
  ///
  /// 返回值 / Returns:
  /// - `Widget`：时间分隔条组件 / Time divider widget.
  @override
  Widget build(BuildContext context) {
    final TextStyle effectiveStyle = TextStyle(
      fontSize: 11,
      color: textColor,
      fontWeight: FontWeight.w500,
    ).merge(textStyle);

    return Padding(
      padding: margin,
      child: Align(
        alignment: alignment,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: backgroundColor,
            borderRadius: borderRadius,
          ),
          child: Padding(
            padding: padding,
            child: Text(label, style: effectiveStyle),
          ),
        ),
      ),
    );
  }
}
