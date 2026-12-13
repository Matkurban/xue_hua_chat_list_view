import 'package:flutter/animation.dart';
import 'package:flutter/foundation.dart';

/// 聊天视口近底判定、新消息自动贴底滚动与键盘顶起补偿策略配置。
///
/// Immutable configuration governing near-bottom detection, automatic bottom
/// scrolling, streaming growth follow, and keyboard shrink compensation.
@immutable
class ChatAutoScrollConfig {
  /// 创建自动贴底与视口补偿配置实例。
  ///
  /// Creates a [ChatAutoScrollConfig] instance.
  ///
  /// 参数说明 / Parameters:
  /// - [nearBottomThreshold]：判定为处于近底区域的像素距离阈值（默认 `50.0`） /
  ///   Pixel distance threshold from bottom to qualify as near-bottom (`50.0`).
  /// - [scrollDuration]：自动平滑贴底动画时长 /
  ///   Duration of automatic smooth scroll-to-bottom animations.
  /// - [scrollCurve]：自动贴底动画插值曲线 /
  ///   Easing curve used for automatic scroll-to-bottom animations.
  /// - [compensateViewportShrink]：视口因软键盘或底部面板弹起收缩时是否同帧补偿顶起 /
  ///   Whether to compensate scroll offset in the same frame when viewport shrinks.
  /// - [followBottomItemGrowth]：处于近底时最新消息持续增高（如 AI 流式输出）是否自动跟随 /
  ///   Whether to automatically stay pinned when the bottom-most item grows taller.
  /// - [unreadPillNavigatesToFirstUnread]：点击默认未读胶囊时是否优先跳转至首条未读而非最底部 /
  ///   Whether tapping the default unread pill jumps to first unread instead of bottom.
  const ChatAutoScrollConfig({
    this.nearBottomThreshold = 50.0,
    this.scrollDuration = const Duration(milliseconds: 220),
    this.scrollCurve = Curves.easeOutCubic,
    this.compensateViewportShrink = true,
    this.followBottomItemGrowth = true,
    this.unreadPillNavigatesToFirstUnread = false,
  }) : assert(nearBottomThreshold >= 0.0);

  /// 距离底部最新边界小于等于该像素值时判定为 `isNearBottom == true`（默认 `50.0`）。
  ///
  /// Maximum pixel distance from the bottom edge considered near-bottom.
  final double nearBottomThreshold;

  /// 新消息触发平滑贴底时的默认滚动时长。
  ///
  /// Default animation duration when smoothly scrolling to the bottom edge.
  final Duration scrollDuration;

  /// 新消息触发平滑贴底时的默认滚动动画曲线。
  ///
  /// Default animation curve when smoothly scrolling to the bottom edge.
  final Curve scrollCurve;

  /// 是否开启软键盘或底部面板弹起时的同帧差值顶起与贴底保护。
  ///
  /// Whether same-frame delta compensation is active during viewport shrinkage.
  final bool compensateViewportShrink;

  /// 近底态下底部消息内容流式增长或展开时是否自动保持贴底跟随。
  ///
  /// Whether continuous growth of the newest item automatically stays pinned.
  final bool followBottomItemGrowth;

  /// 点击默认未读悬浮气泡时是否定位到 `firstUnreadId`（为 `false` 时直达底部最新消息）。
  ///
  /// Whether the default unread pill navigates to `firstUnreadId` instead of
  /// scrolling straight to the newest bottom edge.
  final bool unreadPillNavigatesToFirstUnread;

  /// 复制并替换部分属性以创建新的自动贴底配置。
  ///
  /// Returns a copy of this [ChatAutoScrollConfig] with updated properties.
  ///
  /// 参数说明 / Parameters:
  /// - [nearBottomThreshold]：新的近底像素阈值 / New near-bottom threshold.
  /// - [scrollDuration]：新的滚动时长 / New scroll animation duration.
  /// - [scrollCurve]：新的滚动曲线 / New scroll animation curve.
  /// - [compensateViewportShrink]：新的视口收缩补偿开关 / New shrink compensation flag.
  /// - [followBottomItemGrowth]：新的流式增长跟随开关 / New bottom growth follow flag.
  /// - [unreadPillNavigatesToFirstUnread]：新的未读胶囊跳转目标策略 /
  ///   New unread pill tap target preference.
  ///
  /// 返回值 / Returns:
  /// - `ChatAutoScrollConfig`：替换字段后的新不可变配置 / Updated immutable config.
  ChatAutoScrollConfig copyWith({
    double? nearBottomThreshold,
    Duration? scrollDuration,
    Curve? scrollCurve,
    bool? compensateViewportShrink,
    bool? followBottomItemGrowth,
    bool? unreadPillNavigatesToFirstUnread,
  }) {
    return ChatAutoScrollConfig(
      nearBottomThreshold: nearBottomThreshold ?? this.nearBottomThreshold,
      scrollDuration: scrollDuration ?? this.scrollDuration,
      scrollCurve: scrollCurve ?? this.scrollCurve,
      compensateViewportShrink:
          compensateViewportShrink ?? this.compensateViewportShrink,
      followBottomItemGrowth:
          followBottomItemGrowth ?? this.followBottomItemGrowth,
      unreadPillNavigatesToFirstUnread:
          unreadPillNavigatesToFirstUnread ??
          this.unreadPillNavigatesToFirstUnread,
    );
  }

  /// 判断两个自动贴底配置实例在值语义上是否一致。
  ///
  /// Checks value equality between two [ChatAutoScrollConfig] instances.
  ///
  /// 参数说明 / Parameters:
  /// - [other]：待对比对象 / Object to compare with.
  ///
  /// 返回值 / Returns:
  /// - `bool`：全部属性一致时返回 `true` / `true` when all fields match.
  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is ChatAutoScrollConfig &&
        other.nearBottomThreshold == nearBottomThreshold &&
        other.scrollDuration == scrollDuration &&
        other.scrollCurve == scrollCurve &&
        other.compensateViewportShrink == compensateViewportShrink &&
        other.followBottomItemGrowth == followBottomItemGrowth &&
        other.unreadPillNavigatesToFirstUnread ==
            unreadPillNavigatesToFirstUnread;
  }

  /// 自动贴底配置实例的哈希码。
  ///
  /// Hash code derived from all configuration fields.
  @override
  int get hashCode => Object.hash(
    nearBottomThreshold,
    scrollDuration,
    scrollCurve,
    compensateViewportShrink,
    followBottomItemGrowth,
    unreadPillNavigatesToFirstUnread,
  );
}
