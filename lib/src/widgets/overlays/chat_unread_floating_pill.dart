import 'package:flutter/widgets.dart';

import '../../models/chat_unread_state.dart';
import '../painters/chat_chevron_painter.dart';

/// 默认内置可定制企业级未读新消息计数与一键回到底部悬浮胶囊组件。
///
/// Built-in customizable floating pill displaying unread message count and
/// quick return-to-bottom navigation when scrolled into history.
class ChatUnreadFloatingPill extends StatelessWidget {
  /// 创建未读新消息/回到底部悬浮胶囊实例。
  ///
  /// Creates a [ChatUnreadFloatingPill] widget.
  ///
  /// 参数说明 / Parameters:
  /// - [key]：组件标识键 / Optional widget key.
  /// - [state]：当前未读计数与近底状态快照 / Current unread state snapshot.
  /// - [onTap]：点击跳转回调 / Tap navigation callback.
  /// - [labelBuilder]：可选自定义角标文案构建函数（默认生成 `'$count new'` 或 `'99+ new'`） /
  ///   Optional custom badge label formatter (`'$count new'` by default).
  /// - [maxCount]：角标数字折叠上限（默认 `99`） / Maximum count before `'+'` cap (`99`).
  /// - [showWhenNoUnread]：离底但未读数为 `0` 时是否仍展示纯箭头回到底部按钮 /
  ///   Whether to display an arrow-only scroll-to-bottom button when unread is `0`.
  /// - [accentColor]：箭头与默认角标主题色 / Accent color for chevron and badge.
  /// - [backgroundColor]：外层胶囊背景色 / Outer pill background color.
  /// - [badgeBackgroundColor]：未读计数角标背景色（缺省跟随 [accentColor]） /
  ///   Unread badge background color (defaults to [accentColor]).
  /// - [badgeTextColor]：未读计数角标文字颜色 / Unread badge text color.
  /// - [borderRadius]：外层胶囊圆角 / Outer pill border radius.
  /// - [badgeBorderRadius]：内层计数角标圆角 / Inner badge border radius.
  /// - [padding]：外层胶囊内边距 / Outer pill padding.
  /// - [badgePadding]：内层计数角标内边距 / Inner badge padding.
  /// - [badgeTextStyle]：可选计数文本样式覆盖 / Optional badge text style override.
  /// - [boxShadow]：可选外层阴影列表 / Optional outer pill shadow list.
  /// - [arrowSize]：向下箭头尺寸 / Downward chevron icon size in pixels.
  const ChatUnreadFloatingPill({
    super.key,
    required this.state,
    required this.onTap,
    this.labelBuilder,
    this.maxCount = 99,
    this.showWhenNoUnread = true,
    this.accentColor = const Color(0xFF2563EB),
    this.backgroundColor = const Color(0xF5FFFFFF),
    this.badgeBackgroundColor,
    this.badgeTextColor = const Color(0xFFFFFFFF),
    this.borderRadius = const BorderRadius.all(Radius.circular(20)),
    this.badgeBorderRadius = const BorderRadius.all(Radius.circular(10)),
    this.padding,
    this.badgePadding = const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
    this.badgeTextStyle,
    this.boxShadow = const <BoxShadow>[
      BoxShadow(color: Color(0x22000000), blurRadius: 10, offset: Offset(0, 3)),
    ],
    this.arrowSize = 14.0,
  }) : assert(maxCount >= 1);

  /// 当前未读状态快照 / Immutable unread counter and near-bottom snapshot.
  final ChatUnreadState state;

  /// 点击胶囊触发跳转的回调 / Callback triggered on pill tap.
  final VoidCallback onTap;

  /// 自定义未读角标文本格式化函数 / Optional unread count label formatter.
  final String Function(int unreadCount)? labelBuilder;

  /// 显示为 `'maxCount+'` 的计数上限 / Count cap before appending `'+'`.
  final int maxCount;

  /// 离底且无未读时是否显示纯箭头回到底部按钮 / Show arrow pill when unread is zero.
  final bool showWhenNoUnread;

  /// 箭头与默认角标强调色 / Primary accent color for arrow and badge.
  final Color accentColor;

  /// 外层胶囊背景色 / Background color of the outer pill.
  final Color backgroundColor;

  /// 内层角标背景色 / Optional background color override for the count badge.
  final Color? badgeBackgroundColor;

  /// 内层角标文本色 / Text color inside the count badge.
  final Color badgeTextColor;

  /// 外层胶囊圆角 / Outer pill border radius.
  final BorderRadiusGeometry borderRadius;

  /// 内层角标圆角 / Inner badge border radius.
  final BorderRadiusGeometry badgeBorderRadius;

  /// 可选外层内边距覆盖 / Optional outer padding override.
  final EdgeInsetsGeometry? padding;

  /// 内层角标内边距 / Inner count badge padding.
  final EdgeInsetsGeometry badgePadding;

  /// 可选角标文字样式覆盖 / Optional badge text style override.
  final TextStyle? badgeTextStyle;

  /// 外层胶囊阴影 / Outer pill box shadows.
  final List<BoxShadow>? boxShadow;

  /// 矢量双箭头尺寸 / Square dimension of the downward chevron.
  final double arrowSize;

  /// 构建未读悬浮胶囊（近底且无未读，或离底无未读且禁用纯箭头时自动隐藏）。
  ///
  /// Builds the customizable floating unread pill, or shrinks when hidden.
  ///
  /// 参数说明 / Parameters:
  /// - [context]：构建上下文 / Active build context.
  ///
  /// 返回值 / Returns:
  /// - `Widget`：未读悬浮胶囊组件 / Floating unread pill widget.
  @override
  Widget build(BuildContext context) {
    final bool hasUnread = state.unreadCount > 0;
    if ((state.isNearBottom && !hasUnread) ||
        (!hasUnread && !showWhenNoUnread)) {
      return const SizedBox.shrink();
    }

    final String countText = state.unreadCount > maxCount
        ? '$maxCount+'
        : '${state.unreadCount}';
    final String label = labelBuilder != null
        ? labelBuilder!(state.unreadCount)
        : '$countText new';
    final TextStyle effectiveBadgeStyle = TextStyle(
      color: badgeTextColor,
      fontSize: 11.5,
      fontWeight: FontWeight.w600,
    ).merge(badgeTextStyle);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: borderRadius,
          boxShadow: boxShadow,
        ),
        child: Padding(
          padding:
              padding ??
              EdgeInsets.symmetric(
                horizontal: hasUnread ? 12 : 10,
                vertical: 8,
              ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              CustomPaint(
                size: Size.square(arrowSize),
                painter: ChatChevronPainter(color: accentColor),
              ),
              if (hasUnread) ...<Widget>[
                const SizedBox(width: 6),
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: badgeBackgroundColor ?? accentColor,
                    borderRadius: badgeBorderRadius,
                  ),
                  child: Padding(
                    padding: badgePadding,
                    child: Text(label, style: effectiveBadgeStyle),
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
