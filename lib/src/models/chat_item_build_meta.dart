import 'package:flutter/foundation.dart';

/// 单条聊天消息构建时传入的上下文元信息模型。
///
/// Immutable build metadata provided when constructing an individual chat item
/// widget.
@immutable
class ChatItemBuildMeta {
  /// 创建消息条目构建元信息实例。
  ///
  /// Creates a [ChatItemBuildMeta] instance.
  ///
  /// 参数说明 / Parameters:
  /// - [index]：当前消息在有序仓库中的时序索引（`0` 为最新消息） /
  ///   Current chronological index in the store (`0` represents the newest item).
  /// - [showTimeDivider]：该消息上方是否应展示自动时间分隔条 /
  ///   Whether an automatic time divider should be displayed above this item.
  /// - [formattedTime]：经默认或自定义格式化后的时间字符串 /
  ///   Formatted timestamp label for this message, if a timestamp is available.
  /// - [isHighlighted]：该消息当前是否处于落点高亮脉冲状态 /
  ///   Whether this message is currently playing a target highlight pulse.
  const ChatItemBuildMeta({
    required this.index,
    this.showTimeDivider = false,
    this.formattedTime,
    this.isHighlighted = false,
  });

  /// 当前消息在列表仓库中的时序索引（`0` 为最新消息，`length - 1` 为最旧消息）。
  ///
  /// Current chronological index in the slot store (`0` is newest, `length - 1`
  /// is oldest).
  final int index;

  /// 该条消息顶部是否需要展示时间分组分隔条。
  ///
  /// Whether a time grouping divider should be rendered above this message.
  final bool showTimeDivider;

  /// 关联时间戳对应的友好格式化字符串（未提供时间戳时为 `null`）。
  ///
  /// Human-readable formatted timestamp string, or `null` when unavailable.
  final String? formattedTime;

  /// 当前条目是否正处于跳转落点高亮脉冲动画周期内。
  ///
  /// Whether the item is currently undergoing a landing highlight pulse.
  final bool isHighlighted;

  /// 复制并按需替换指定字段后返回新的构建元信息实例。
  ///
  /// Returns a copy of this [ChatItemBuildMeta] with the specified fields
  /// replaced.
  ///
  /// 参数说明 / Parameters:
  /// - [index]：替换后的索引 / Updated index value.
  /// - [showTimeDivider]：替换后的时间分隔条标记 / Updated time divider flag.
  /// - [formattedTime]：替换后的格式化时间文本 / Updated formatted time text.
  /// - [isHighlighted]：替换后的高亮标记 / Updated highlight state flag.
  ///
  /// 返回值 / Returns:
  /// - `ChatItemBuildMeta`：更新字段后的新不可变实例 / A new immutable instance.
  ChatItemBuildMeta copyWith({
    int? index,
    bool? showTimeDivider,
    String? formattedTime,
    bool? isHighlighted,
  }) {
    return ChatItemBuildMeta(
      index: index ?? this.index,
      showTimeDivider: showTimeDivider ?? this.showTimeDivider,
      formattedTime: formattedTime ?? this.formattedTime,
      isHighlighted: isHighlighted ?? this.isHighlighted,
    );
  }

  /// 判断两个构建元信息对象在值语义上是否相等。
  ///
  /// Checks value equality between two [ChatItemBuildMeta] instances.
  ///
  /// 参数说明 / Parameters:
  /// - [other]：待比较的另一对象 / The other object to compare against.
  ///
  /// 返回值 / Returns:
  /// - `bool`：所有字段均相等时返回 `true` / `true` when all fields match.
  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is ChatItemBuildMeta &&
        other.index == index &&
        other.showTimeDivider == showTimeDivider &&
        other.formattedTime == formattedTime &&
        other.isHighlighted == isHighlighted;
  }

  /// 当前构建元信息对象的哈希码。
  ///
  /// Hash code derived from all metadata properties.
  @override
  int get hashCode =>
      Object.hash(index, showTimeDivider, formattedTime, isHighlighted);
}
