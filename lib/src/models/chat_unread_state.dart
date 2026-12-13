import 'package:flutter/foundation.dart';

/// 聊天列表未读消息与近底状态的不可变快照模型。
///
/// Immutable snapshot representing unread message counter, anchor, and
/// near-bottom viewport state.
@immutable
class ChatUnreadState {
  /// 创建未读状态快照实例。
  ///
  /// Creates a [ChatUnreadState] snapshot.
  ///
  /// 参数说明 / Parameters:
  /// - [unreadCount]：离底阅读期间累计的未读新消息总数 /
  ///   Total count of unread incoming messages accumulated while off-bottom.
  /// - [firstUnreadId]：离底期间首条产生的未读消息唯一标识 /
  ///   Unique identifier of the first unread message received while off-bottom.
  /// - [isNearBottom]：当前视口是否处于近底判定阈值内 /
  ///   Whether the viewport is currently within the near-bottom threshold.
  const ChatUnreadState({
    this.unreadCount = 0,
    this.firstUnreadId,
    this.isNearBottom = true,
  });

  /// 当前累计尚未曝光消费的未读新消息数量。
  ///
  /// Current number of unread incoming messages not yet consumed by visibility.
  final int unreadCount;

  /// 首次进入未读状态时锁定的第一条未读消息 ID（无未读时为 `null`）。
  ///
  /// Unique identifier locked on the earliest unread message, or `null` if none.
  final String? firstUnreadId;

  /// 当前视口滚动位置是否位于底部最新侧阈值范围内。
  ///
  /// Whether the viewport scroll offset lies within the near-bottom threshold.
  final bool isNearBottom;

  /// 复制并替换部分字段以生成新的未读状态快照。
  ///
  /// Creates a copy of this [ChatUnreadState] with selected fields updated.
  ///
  /// 参数说明 / Parameters:
  /// - [unreadCount]：新的未读数量 / Updated unread message count.
  /// - [firstUnreadId]：新的首条未读 ID / Updated first unread item ID.
  /// - [clearFirstUnread]：是否显式清空 [firstUnreadId] 为 `null` /
  ///   Whether to explicitly clear [firstUnreadId] to `null`.
  /// - [isNearBottom]：新的近底布尔标记 / Updated near-bottom status flag.
  ///
  /// 返回值 / Returns:
  /// - `ChatUnreadState`：更新后的未读状态快照 / The updated state snapshot.
  ChatUnreadState copyWith({
    int? unreadCount,
    String? firstUnreadId,
    bool clearFirstUnread = false,
    bool? isNearBottom,
  }) {
    return ChatUnreadState(
      unreadCount: unreadCount ?? this.unreadCount,
      firstUnreadId: clearFirstUnread
          ? null
          : (firstUnreadId ?? this.firstUnreadId),
      isNearBottom: isNearBottom ?? this.isNearBottom,
    );
  }

  /// 判断两个未读状态快照在值语义上是否相等。
  ///
  /// Checks value equality between two [ChatUnreadState] instances.
  ///
  /// 参数说明 / Parameters:
  /// - [other]：待比较的另一对象 / The other object to compare against.
  ///
  /// 返回值 / Returns:
  /// - `bool`：字段完全一致时返回 `true` / `true` when all fields are equal.
  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is ChatUnreadState &&
        other.unreadCount == unreadCount &&
        other.firstUnreadId == firstUnreadId &&
        other.isNearBottom == isNearBottom;
  }

  /// 未读状态快照的哈希值。
  ///
  /// Hash code derived from unread count, first unread ID, and near-bottom flag.
  @override
  int get hashCode => Object.hash(unreadCount, firstUnreadId, isNearBottom);
}
