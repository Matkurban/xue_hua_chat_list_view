import 'package:flutter/widgets.dart';

import '../painters/chat_chevron_painter.dart';

/// 默认内置可定制 `@我` 提及锚点队列快捷跳转悬浮胶囊组件。
///
/// Built-in customizable floating shortcut pill navigating sequentially through
/// queued `@mention` messages.
class ChatMentionFloatingPill extends StatelessWidget {
  /// 创建 `@我` 提及快捷跳转悬浮胶囊实例。
  ///
  /// Creates a [ChatMentionFloatingPill] widget.
  ///
  /// 参数说明 / Parameters:
  /// - [key]：组件标识键 / Optional widget key.
  /// - [mentionIds]：待跳转的 `@我` 消息 ID 列表 / Pending `@mention` item IDs.
  /// - [onTapNext]：点击跳转到下一条提及消息的回调 / Tap callback for next mention.
  /// - [labelBuilder]：可选自定义文案构建器（默认英文 `'@ 1 mention'` / `'@ N mentions'`） /
  ///   Optional label formatter (`'@ 1 mention'` / `'@ N mentions'` by default).
  /// - [accentColor]：提醒文字与箭头主色调 / Primary accent color.
  /// - [backgroundColor]：胶囊背景填充色 / Capsule background color.
  /// - [borderColor]：可选边框颜色 / Optional capsule border color.
  /// - [borderRadius]：胶囊圆角半径 / Capsule border radius.
  /// - [padding]：胶囊内边距 / Inner content padding.
  /// - [textStyle]：可选文本样式覆盖 / Optional text style override.
  /// - [boxShadow]：可选阴影列表 / Optional box shadow list.
  /// - [showArrow]：是否展示右侧方向箭头 / Whether to display the trailing chevron.
  /// - [arrowSize]：方向箭头尺寸 / Chevron size in logical pixels.
  const ChatMentionFloatingPill({
    super.key,
    required this.mentionIds,
    required this.onTapNext,
    this.labelBuilder,
    this.accentColor = const Color(0xFFDC2626),
    this.backgroundColor = const Color(0xF5FFFFFF),
    this.borderColor,
    this.borderRadius = const BorderRadius.all(Radius.circular(20)),
    this.padding = const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
    this.textStyle,
    this.boxShadow = const <BoxShadow>[
      BoxShadow(color: Color(0x22000000), blurRadius: 10, offset: Offset(0, 3)),
    ],
    this.showArrow = true,
    this.arrowSize = 12.0,
  });

  /// 当前尚未消费的 `@我` 消息唯一 ID 队列 / Ordered pending `@mention` item IDs.
  final List<String> mentionIds;

  /// 点击依次定位下一条 `@我` 消息的回调 / Callback jumping to next mention.
  final VoidCallback onTapNext;

  /// 自定义提及数量文本生成函数 / Optional custom mention count label builder.
  final String Function(int count)? labelBuilder;

  /// 胶囊文字与箭头强调色 / Accent color for text and chevron.
  final Color accentColor;

  /// 胶囊背景颜色 / Background color of the pill.
  final Color backgroundColor;

  /// 可选边框颜色 / Optional border stroke color.
  final Color? borderColor;

  /// 胶囊圆角 / Border radius of the pill.
  final BorderRadiusGeometry borderRadius;

  /// 胶囊内边距 / Inner padding around label and arrow.
  final EdgeInsetsGeometry padding;

  /// 可选文本样式覆盖 / Optional custom text style override.
  final TextStyle? textStyle;

  /// 胶囊投影列表 / Box shadows cast by the pill.
  final List<BoxShadow>? boxShadow;

  /// 是否显示右侧箭头 / Whether to show the trailing directional arrow.
  final bool showArrow;

  /// 右侧箭头像素尺寸 / Square pixel size of the arrow icon.
  final double arrowSize;

  /// 构建 `@我` 悬浮提醒胶囊（队列为空时自动折叠）。
  ///
  /// Builds the `@mention` floating pill, or empty space when [mentionIds] is empty.
  ///
  /// 参数说明 / Parameters:
  /// - [context]：构建上下文 / Active build context.
  ///
  /// 返回值 / Returns:
  /// - `Widget`：`@我` 悬浮胶囊节点 / Floating `@mention` pill widget.
  @override
  Widget build(BuildContext context) {
    if (mentionIds.isEmpty) {
      return const SizedBox.shrink();
    }
    final int count = mentionIds.length;
    final String text = labelBuilder != null
        ? labelBuilder!(count)
        : (count == 1 ? '@ 1 mention' : '@ $count mentions');
    final TextStyle effectiveStyle = TextStyle(
      color: accentColor,
      fontSize: 12,
      fontWeight: FontWeight.w600,
    ).merge(textStyle);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTapNext,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: borderRadius,
          border: borderColor == null ? null : Border.all(color: borderColor!),
          boxShadow: boxShadow,
        ),
        child: Padding(
          padding: padding,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(text, style: effectiveStyle),
              if (showArrow) ...<Widget>[
                const SizedBox(width: 5),
                CustomPaint(
                  size: Size.square(arrowSize),
                  painter: ChatChevronPainter(
                    color: effectiveStyle.color ?? accentColor,
                    doubleArrow: false,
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
