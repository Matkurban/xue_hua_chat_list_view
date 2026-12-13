import 'package:flutter/foundation.dart';

/// 渲染层可视区域消息曝光比例与驻留防抖时长的不可变配置。
///
/// Immutable configuration defining visible area fraction and dwell debounce
/// duration for read-receipt and burn-after-reading exposure reporting.
@immutable
class ChatVisibilityConfig {
  /// 创建可视区驻留曝光检测配置实例。
  ///
  /// Creates a [ChatVisibilityConfig] instance.
  ///
  /// 参数说明 / Parameters:
  /// - [enabled]：是否启用渲染层可视指标采集与驻留曝光统计 /
  ///   Whether visibility metric extraction and dwell exposure tracking are active.
  /// - [minVisibleFraction]：判定单条消息有效可见的最小主轴面积比例（默认 `0.5`） /
  ///   Minimum visible main-axis ratio (`0.0..1.0`) required to qualify (`0.5`).
  /// - [dwellDuration]：消息连续保持可见达到有效曝光所需的最短驻留时间（默认 `200ms`） /
  ///   Minimum continuous dwell duration before confirming item exposure (`200ms`).
  const ChatVisibilityConfig({
    this.enabled = true,
    this.minVisibleFraction = 0.5,
    this.dwellDuration = const Duration(milliseconds: 200),
  }) : assert(minVisibleFraction > 0.0 && minVisibleFraction <= 1.0);

  /// 是否开启可视区曝光追踪器。
  ///
  /// Whether visibility and dwell exposure tracking are enabled.
  final bool enabled;

  /// 触发曝光计时的最小可见比例阈值（取值 `0.0..1.0`，默认 `0.5`）。
  ///
  /// Minimum visible fraction (`0.0..1.0`) required to start the dwell timer.
  final double minVisibleFraction;

  /// 防抖驻留时长阈值（快速划过视口不足该时长的条目不会误触发已读曝光，默认 `200ms`）。
  ///
  /// Continuous dwell time required before firing `onItemsExposed` (`200ms`).
  final Duration dwellDuration;

  /// 复制并更新指定字段后返回新的曝光配置实例。
  ///
  /// Returns a copy of this [ChatVisibilityConfig] with selected fields updated.
  ///
  /// 参数说明 / Parameters:
  /// - [enabled]：是否开启曝光检测 / Updated enabled flag.
  /// - [minVisibleFraction]：新的最小可见比例 / Updated minimum visible fraction.
  /// - [dwellDuration]：新的驻留防抖时长 / Updated dwell duration.
  ///
  /// 返回值 / Returns:
  /// - `ChatVisibilityConfig`：更新后的不可变配置实例 / Updated config instance.
  ChatVisibilityConfig copyWith({
    bool? enabled,
    double? minVisibleFraction,
    Duration? dwellDuration,
  }) {
    return ChatVisibilityConfig(
      enabled: enabled ?? this.enabled,
      minVisibleFraction: minVisibleFraction ?? this.minVisibleFraction,
      dwellDuration: dwellDuration ?? this.dwellDuration,
    );
  }

  /// 判断两个曝光配置实例在值语义上是否相等。
  ///
  /// Checks value equality between two [ChatVisibilityConfig] instances.
  ///
  /// 参数说明 / Parameters:
  /// - [other]：待比较对象 / Object to compare against.
  ///
  /// 返回值 / Returns:
  /// - `bool`：字段全部一致时返回 `true` / `true` when all fields match.
  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is ChatVisibilityConfig &&
        other.enabled == enabled &&
        other.minVisibleFraction == minVisibleFraction &&
        other.dwellDuration == dwellDuration;
  }

  /// 曝光配置实例的哈希码。
  ///
  /// Hash code derived from enabled flag, visible fraction, and dwell duration.
  @override
  int get hashCode => Object.hash(enabled, minVisibleFraction, dwellDuration);
}
