import 'package:flutter/foundation.dart';

/// 自动时间分组分隔条与顶部悬浮吸顶日期胶囊的不可变配置。
///
/// Immutable configuration for automatic inline time grouping dividers and the
/// floating sticky top date capsule.
@immutable
class ChatTimeGroupingConfig {
  /// 创建时间分组与悬浮日期胶囊配置实例。
  ///
  /// Creates a [ChatTimeGroupingConfig] instance.
  ///
  /// 参数说明 / Parameters:
  /// - [enableAutoTimeDivider]：提供 `timestampMapper` 时是否自动在超阈值相邻消息间插入时间条 /
  ///   Whether to automatically render time dividers between spaced messages.
  /// - [dividerInterval]：触发显示自动时间分隔条的相邻消息最小时间差（默认 5 分钟） /
  ///   Minimum timestamp difference between neighbors to insert a divider (5 min).
  /// - [enableFloatingDateCapsule]：滚动期间是否在视口顶部浮现当前可见消息的日期胶囊 /
  ///   Whether to display a floating date capsule near the top while scrolling.
  /// - [floatingCapsuleHideDelay]：停止滚动后顶部悬浮日期胶囊自动淡出的延迟时长 /
  ///   Idle delay after scrolling stops before fading out the date capsule.
  const ChatTimeGroupingConfig({
    this.enableAutoTimeDivider = true,
    this.dividerInterval = const Duration(minutes: 5),
    this.enableFloatingDateCapsule = true,
    this.floatingCapsuleHideDelay = const Duration(milliseconds: 1200),
  });

  /// 是否启用相邻消息自动时间分隔条渲染。
  ///
  /// Whether automatic inline time dividers are enabled.
  final bool enableAutoTimeDivider;

  /// 相邻两条消息之间触发时间分隔条的时间间隔阈值（默认 `5` 分钟）。
  ///
  /// Minimum duration gap between adjacent messages to show a time divider.
  final Duration dividerInterval;

  /// 是否启用滚动时的视口顶部悬浮吸顶日期胶囊。
  ///
  /// Whether the top floating date capsule is enabled during scrolling.
  final bool enableFloatingDateCapsule;

  /// 滚动静止后悬浮日期胶囊保持可见再自动淡出的延时时长。
  ///
  /// Delay before automatically hiding the floating date capsule once idle.
  final Duration floatingCapsuleHideDelay;

  /// 复制并替换指定属性以返回新的时间分组配置实例。
  ///
  /// Returns a copy of this [ChatTimeGroupingConfig] with updated fields.
  ///
  /// 参数说明 / Parameters:
  /// - [enableAutoTimeDivider]：自动时间分隔条开关 / Auto divider toggle.
  /// - [dividerInterval]：时间分隔间隔阈值 / Divider interval threshold.
  /// - [enableFloatingDateCapsule]：悬浮日期胶囊开关 / Floating capsule toggle.
  /// - [floatingCapsuleHideDelay]：悬浮胶囊隐藏延迟 / Capsule hide delay.
  ///
  /// 返回值 / Returns:
  /// - `ChatTimeGroupingConfig`：更新后的不可变配置 / Updated immutable config.
  ChatTimeGroupingConfig copyWith({
    bool? enableAutoTimeDivider,
    Duration? dividerInterval,
    bool? enableFloatingDateCapsule,
    Duration? floatingCapsuleHideDelay,
  }) {
    return ChatTimeGroupingConfig(
      enableAutoTimeDivider:
          enableAutoTimeDivider ?? this.enableAutoTimeDivider,
      dividerInterval: dividerInterval ?? this.dividerInterval,
      enableFloatingDateCapsule:
          enableFloatingDateCapsule ?? this.enableFloatingDateCapsule,
      floatingCapsuleHideDelay:
          floatingCapsuleHideDelay ?? this.floatingCapsuleHideDelay,
    );
  }

  /// 判断两个时间分组配置在值语义上是否相等。
  ///
  /// Checks value equality between two [ChatTimeGroupingConfig] instances.
  ///
  /// 参数说明 / Parameters:
  /// - [other]：待比较对象 / Object to compare against.
  ///
  /// 返回值 / Returns:
  /// - `bool`：属性完全一致时返回 `true` / `true` when all fields match.
  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is ChatTimeGroupingConfig &&
        other.enableAutoTimeDivider == enableAutoTimeDivider &&
        other.dividerInterval == dividerInterval &&
        other.enableFloatingDateCapsule == enableFloatingDateCapsule &&
        other.floatingCapsuleHideDelay == floatingCapsuleHideDelay;
  }

  /// 时间分组配置的哈希值。
  ///
  /// Hash code derived from all time grouping properties.
  @override
  int get hashCode => Object.hash(
    enableAutoTimeDivider,
    dividerInterval,
    enableFloatingDateCapsule,
    floatingCapsuleHideDelay,
  );
}
