import 'package:flutter/foundation.dart';

import '../models/chat_unread_state.dart';

/// 追踪离底阅读时的未读消息计数、`firstUnreadId` 锁定以及 `@我` 提及锚点队列的状态器。
///
/// Reactive tracker managing unread message counts, locked `firstUnreadId`, and
/// the ordered `@mention` anchor queue.
class ChatUnreadTracker {
  /// 创建未读消息与提及锚点追踪器实例。
  ///
  /// Creates a [ChatUnreadTracker] instance.
  ChatUnreadTracker();

  /// 对外暴露的未读计数与近底状态快照通知器。
  ///
  /// Notifier publishing immutable [ChatUnreadState] snapshots.
  final ValueNotifier<ChatUnreadState> stateNotifier =
      ValueNotifier<ChatUnreadState>(const ChatUnreadState());

  /// 对外暴露的待处理 `@我` 消息 ID 队列通知器（按到达先后排列）。
  ///
  /// Notifier publishing the ordered list of unconsumed `@mention` item IDs.
  final ValueNotifier<List<String>> mentionIdsNotifier =
      ValueNotifier<List<String>>(const <String>[]);

  final List<String> _unreadQueue = <String>[];
  final Set<String> _unreadSet = <String>{};
  final List<String> _mentionQueue = <String>[];
  bool _isDisposed = false;

  /// 当前视口是否处于近底判定区域内。
  ///
  /// Whether the viewport is currently within the near-bottom threshold.
  bool get isNearBottom => stateNotifier.value.isNearBottom;

  /// 在离底态收到他人新消息时记录未读 ID（首次未读自动锁定 `firstUnreadId`）。
  ///
  /// Records newly arrived incoming message IDs (ordered newest to oldest) into
  /// the unread queue and locks `firstUnreadId` on the earliest item.
  ///
  /// 参数说明 / Parameters:
  /// - [incomingIdsNewestFirst]：新插入的消息 ID 列表（`0` 为最新） /
  ///   Inserted item IDs ordered from newest (`0`) to oldest.
  void recordUnreadIncoming(List<String> incomingIdsNewestFirst) {
    if (_isDisposed || incomingIdsNewestFirst.isEmpty) return;
    var added = false;
    for (int i = incomingIdsNewestFirst.length - 1; i >= 0; i--) {
      final String id = incomingIdsNewestFirst[i];
      if (_unreadSet.add(id)) {
        _unreadQueue.add(id);
        added = true;
      }
    }
    if (added) {
      _publishUnreadState(isNearBottom: stateNotifier.value.isNearBottom);
    }
  }

  /// 向 `@我` 提及队列追加一条或多条待跳转消息 ID（自动去重）。
  ///
  /// Appends one or more deduplicated `@mention` item IDs to the queue.
  ///
  /// 参数说明 / Parameters:
  /// - [ids]：待加入队列的提及消息 ID 列表 / Mentioned message IDs to enqueue.
  void addMentions(List<String> ids) {
    if (_isDisposed || ids.isEmpty) return;
    var changed = false;
    for (final String id in ids) {
      if (!_mentionQueue.contains(id)) {
        _mentionQueue.add(id);
        changed = true;
      }
    }
    if (changed) {
      mentionIdsNotifier.value = List<String>.unmodifiable(_mentionQueue);
    }
  }

  /// 消费并返回队列中最早的一条待跳转 `@我` 消息 ID（队列为空返回 `null`）。
  ///
  /// Dequeues and returns the next pending `@mention` message ID, or `null`.
  ///
  /// 返回值 / Returns:
  /// - `String?`：下一条待定位的提及消息 ID 或 `null` / Next mention ID or `null`.
  String? consumeNextMentionId() {
    if (_isDisposed || _mentionQueue.isEmpty) return null;
    final String next = _mentionQueue.removeAt(0);
    mentionIdsNotifier.value = List<String>.unmodifiable(_mentionQueue);
    return next;
  }

  /// 根据渲染层最新可见消息集合自动更新近底状态、递减已滚入视口的未读数并消掉已读 `@我`。
  ///
  /// Updates near-bottom status and automatically consumes unread and `@mention`
  /// items that have scrolled into the visible viewport area.
  ///
  /// 参数说明 / Parameters:
  /// - [nearBottom]：当帧测算的近底布尔值 / Current near-bottom status.
  /// - [visibleQualifyingIds]：满足可见比例阈值的在屏消息 ID 集合 /
  ///   IDs currently visible above the configured visibility fraction.
  void onViewportVisibilityChanged({
    required bool nearBottom,
    required Set<String> visibleQualifyingIds,
  }) {
    if (_isDisposed) return;
    var unreadChanged = nearBottom != stateNotifier.value.isNearBottom;
    if (nearBottom) {
      if (_unreadQueue.isNotEmpty) {
        _unreadQueue.clear();
        _unreadSet.clear();
        unreadChanged = true;
      }
    } else if (_unreadQueue.isNotEmpty && visibleQualifyingIds.isNotEmpty) {
      final int before = _unreadQueue.length;
      _unreadQueue.removeWhere(visibleQualifyingIds.contains);
      _unreadSet.removeAll(visibleQualifyingIds);
      if (_unreadQueue.length != before) {
        unreadChanged = true;
      }
    }
    if (unreadChanged) {
      _publishUnreadState(isNearBottom: nearBottom);
    }

    if (_mentionQueue.isNotEmpty && visibleQualifyingIds.isNotEmpty) {
      final int beforeMentions = _mentionQueue.length;
      _mentionQueue.removeWhere(visibleQualifyingIds.contains);
      if (_mentionQueue.length != beforeMentions) {
        mentionIdsNotifier.value = List<String>.unmodifiable(_mentionQueue);
      }
    }
  }

  /// 当某条消息被删除或撤回时同步清理其未读与提及队列占位。
  ///
  /// Removes a deleted item [id] from unread and `@mention` queues if present.
  ///
  /// 参数说明 / Parameters:
  /// - [id]：被删除消息的唯一 ID / Deleted item's unique identifier.
  void removeDeletedId(String id) {
    if (_isDisposed) return;
    if (_unreadSet.remove(id)) {
      _unreadQueue.remove(id);
      _publishUnreadState(isNearBottom: stateNotifier.value.isNearBottom);
    }
    if (_mentionQueue.remove(id)) {
      mentionIdsNotifier.value = List<String>.unmodifiable(_mentionQueue);
    }
  }

  /// 清空所有未读计数与 `firstUnreadId`（用户主动发消息或点击回到底部时调用）。
  ///
  /// Clears all unread counters and resets `firstUnreadId` to `null`.
  void clearUnread() {
    if (_isDisposed ||
        (_unreadQueue.isEmpty && stateNotifier.value.unreadCount == 0)) {
      return;
    }
    _unreadQueue.clear();
    _unreadSet.clear();
    _publishUnreadState(isNearBottom: stateNotifier.value.isNearBottom);
  }

  /// 全量重置未读队列、近底标记与 `@我` 队列（切换会话时调用）。
  ///
  /// Resets unread counters, near-bottom flag, and `@mention` queue completely.
  void resetAll() {
    if (_isDisposed) return;
    _unreadQueue.clear();
    _unreadSet.clear();
    _mentionQueue.clear();
    stateNotifier.value = const ChatUnreadState();
    mentionIdsNotifier.value = const <String>[];
  }

  /// 释放内部持有的全部 `ValueNotifier`。
  ///
  /// Disposes internal [ValueNotifier] instances.
  void dispose() {
    if (_isDisposed) return;
    _isDisposed = true;
    stateNotifier.dispose();
    mentionIdsNotifier.dispose();
  }

  /// 发布最新未读快照至 `stateNotifier`。
  ///
  /// Publishes an updated [ChatUnreadState] snapshot to [stateNotifier].
  ///
  /// 参数说明 / Parameters:
  /// - [isNearBottom]：当前是否处于近底区域 / Current near-bottom status.
  void _publishUnreadState({required bool isNearBottom}) {
    stateNotifier.value = ChatUnreadState(
      unreadCount: _unreadQueue.length,
      firstUnreadId: _unreadQueue.isEmpty ? null : _unreadQueue.first,
      isNearBottom: isNearBottom,
    );
  }
}
