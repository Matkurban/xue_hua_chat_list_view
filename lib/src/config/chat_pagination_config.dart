import 'package:flutter/foundation.dart';

/// 双向分页预加载触边距离与软空页自动退避重试策略的不可变配置。
///
/// Immutable configuration governing edge preload trigger distance and
/// soft-empty page automatic retry behavior.
@immutable
class ChatPaginationConfig {
  /// 创建双向分页策略配置实例。
  ///
  /// Creates a [ChatPaginationConfig] instance.
  ///
  /// 参数说明 / Parameters:
  /// - [preloadTriggerDistance]：距离顶部或底部边界多少像素内自动触发预加载（默认 `240.0`） /
  ///   Remaining pixel distance to scroll boundary that triggers pagination (`240.0`).
  /// - [maxSoftEmptyRetries]：收到空列表但 `hasMore == true` 时的最大自动重试次数（默认 `3` 次） /
  ///   Maximum automatic retries when receiving an empty page with `hasMore: true` (`3`).
  /// - [softEmptyRetryDelay]：软空页每次自动重试之间的退避等待时长 /
  ///   Delay interval between consecutive soft-empty page retry attempts.
  const ChatPaginationConfig({
    this.preloadTriggerDistance = 240.0,
    this.maxSoftEmptyRetries = 3,
    this.softEmptyRetryDelay = const Duration(milliseconds: 120),
  }) : assert(preloadTriggerDistance >= 0.0),
       assert(maxSoftEmptyRetries >= 0);

  /// 距离对应滚动边界小于等于该像素跨度时触发静默预加载（默认 `240.0`）。
  ///
  /// Pixel threshold from the scroll edge at which directional preloading starts.
  final double preloadTriggerDistance;

  /// 单次分页请求遇到软空页（`items.isEmpty && hasMore == true`）时的最大重试上限（默认 `3`）。
  ///
  /// Maximum retry attempts for a soft-empty page response before yielding.
  final int maxSoftEmptyRetries;

  /// 软空页自动重试之间的等待间隔时长。
  ///
  /// Backoff delay duration between consecutive soft-empty retry attempts.
  final Duration softEmptyRetryDelay;

  /// 复制并替换指定属性后返回新的分页配置实例。
  ///
  /// Returns a copy of this [ChatPaginationConfig] with updated fields.
  ///
  /// 参数说明 / Parameters:
  /// - [preloadTriggerDistance]：新的触边预加载距离 / Updated preload trigger distance.
  /// - [maxSoftEmptyRetries]：新的软空页最大重试次数 / Updated max soft-empty retries.
  /// - [softEmptyRetryDelay]：新的软空页重试间隔 / Updated soft-empty retry delay.
  ///
  /// 返回值 / Returns:
  /// - `ChatPaginationConfig`：更新后的分页配置实例 / Updated pagination config.
  ChatPaginationConfig copyWith({
    double? preloadTriggerDistance,
    int? maxSoftEmptyRetries,
    Duration? softEmptyRetryDelay,
  }) {
    return ChatPaginationConfig(
      preloadTriggerDistance:
          preloadTriggerDistance ?? this.preloadTriggerDistance,
      maxSoftEmptyRetries: maxSoftEmptyRetries ?? this.maxSoftEmptyRetries,
      softEmptyRetryDelay: softEmptyRetryDelay ?? this.softEmptyRetryDelay,
    );
  }

  /// 判断两个分页配置在值语义上是否相等。
  ///
  /// Checks value equality between two [ChatPaginationConfig] instances.
  ///
  /// 参数说明 / Parameters:
  /// - [other]：待比较对象 / Object to compare against.
  ///
  /// 返回值 / Returns:
  /// - `bool`：所有属性相等时返回 `true` / `true` when all fields match.
  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is ChatPaginationConfig &&
        other.preloadTriggerDistance == preloadTriggerDistance &&
        other.maxSoftEmptyRetries == maxSoftEmptyRetries &&
        other.softEmptyRetryDelay == softEmptyRetryDelay;
  }

  /// 分页配置对象的哈希码。
  ///
  /// Hash code derived from preload distance and soft-empty retry parameters.
  @override
  int get hashCode => Object.hash(
    preloadTriggerDistance,
    maxSoftEmptyRetries,
    softEmptyRetryDelay,
  );
}
