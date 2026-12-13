import 'package:flutter/animation.dart';
import 'package:flutter/foundation.dart';

import '../enums/chat_pagination_status.dart';
import '../enums/chat_window_mode.dart';
import '../models/chat_unread_state.dart';
import '../models/chat_visibility_report.dart';
import 'chat_list_controller_base.dart';

/// 为 `ChatListController` 提供精准跳转、未读/提及导航、双向分页与历史切片窗口切换能力的混入。
///
/// Mixin providing `O(1)` jumping, smooth navigation, unread/mention shortcuts,
/// directional pagination, and `Live`/`Detached` window switching.
mixin ChatListNavigationMixin<T> on ChatListControllerBase<T> {
  /// 未读计数与近底状态只读监听句柄。
  ///
  /// Read-only listenable publishing [ChatUnreadState] snapshots.
  ValueListenable<ChatUnreadState> get unreadStateListenable =>
      unreadTracker.stateNotifier;

  /// 待处理 `@我` 消息 ID 队列只读监听句柄。
  ///
  /// Read-only listenable publishing pending `@mention` item IDs.
  ValueListenable<List<String>> get mentionIdsListenable =>
      unreadTracker.mentionIdsNotifier;

  /// 会话窗口模式（`live` / `detached`）只读监听句柄。
  ///
  /// Read-only listenable publishing the active [ChatWindowMode].
  ValueListenable<ChatWindowMode> get windowModeListenable =>
      pagination.windowModeNotifier;

  /// 历史侧分页加载状态只读监听句柄。
  ///
  /// Read-only listenable publishing older-history [ChatPaginationStatus].
  ValueListenable<ChatPaginationStatus> get olderPaginationListenable =>
      pagination.olderStatusNotifier;

  /// 最新侧分页加载状态只读监听句柄。
  ///
  /// Read-only listenable publishing newer-direction [ChatPaginationStatus].
  ValueListenable<ChatPaginationStatus> get newerPaginationListenable =>
      pagination.newerStatusNotifier;

  /// 可视区几何与曝光报告只读监听句柄。
  ///
  /// Read-only listenable publishing [ChatVisibilityReport] updates.
  ValueListenable<ChatVisibilityReport> get visibilityReportListenable =>
      exposureTracker.reportNotifier;

  /// 初始化或重置当前会话的首屏消息列表（`0ms` 瞬时布局不播放入场动画）。
  ///
  /// Initializes or replaces current items in `0ms` burst-suppressed mode.
  ///
  /// 参数说明 / Parameters:
  /// - [initialItems]：按最新到最旧排序的消息列表 / Items ordered newest to oldest.
  void setInitialItems(List<T> initialItems) {
    mutations.cancelPendingRemovalTimers();
    viewportBridge.anchorRetainer.reset();
    burstGate.runBatchSuppressed<void>(() => store.replaceAll(initialItems));
    if (store.isNotEmpty) {
      navigator.jumpToExistingId(store.table.newestId!, alignment: 0.0);
    }
  }

  /// 根据消息唯一标识定位并在单帧内 `O(1)` 瞬时精准跳转到目标位置。
  ///
  /// Locates and instantly jumps to [id] at [alignment] in a single `O(1)`
  /// layout frame, optionally resolving an off-window slice if missing.
  ///
  /// 参数说明 / Parameters:
  /// - [id]：目标消息唯一业务标识 / Unique business identifier of target item.
  /// - [alignment]：目标在视口主轴内的对齐比例（`0.0` 贴底，`0.5` 居中，`1.0` 贴顶） /
  ///   Target alignment ratio (`0.0` bottom, `0.5` center, `1.0` top).
  /// - [highlight]：落点后是否触发高亮脉冲动画 / Whether to pulse highlight.
  ///
  /// 返回值 / Returns:
  /// - `Future<bool>`：命中并完成定位返回 `true`，不存在返回 `false` /
  ///   Completes with `true` if positioned, or `false` otherwise.
  Future<bool> jumpToId(
    String id, {
    double alignment = 0.5,
    bool highlight = false,
  }) async {
    if (navigator.jumpToExistingId(
      id,
      alignment: alignment,
      highlight: highlight,
    )) {
      return true;
    }
    if (onResolveMissingItemWindow != null) {
      final List<T>? slice = await onResolveMissingItemWindow!(id);
      if (!isDisposed && slice != null && slice.isNotEmpty) {
        enterDetachedWindow(
          items: slice,
          anchorId: id,
          alignment: alignment,
          highlight: highlight,
        );
        return store.table.slotById.containsKey(id);
      }
    }
    return false;
  }

  /// 平滑滚动定位到目标消息（近距走真实像素动画，远距走仿 Telegram 两阶段跨段桥接）。
  ///
  /// Smoothly animates to [id] at [alignment] using direct pixel scrolling for
  /// nearby targets and a two-stage visual bridge across large distances.
  ///
  /// 参数说明 / Parameters:
  /// - [id]：目标消息唯一业务标识 / Unique business identifier of target item.
  /// - [alignment]：视口落点对齐比例（`0.0..1.0`） / Viewport alignment (`0.0..1.0`).
  /// - [duration]：总滚动动画时长 / Total scroll animation duration.
  /// - [curve]：减速停靠插值曲线 / Deceleration easing curve.
  /// - [highlight]：落点后是否触发高亮脉冲 / Whether to highlight after landing.
  ///
  /// 返回值 / Returns:
  /// - `Future<bool>`：抵达目标返回 `true`，目标不存在返回 `false` /
  ///   Completes with `true` upon arrival, or `false` if not found.
  Future<bool> animateToId(
    String id, {
    double alignment = 0.5,
    Duration duration = const Duration(milliseconds: 360),
    Curve curve = Curves.easeOutCubic,
    bool highlight = true,
  }) async {
    if (!store.table.slotById.containsKey(id) &&
        onResolveMissingItemWindow != null) {
      return jumpToId(id, alignment: alignment, highlight: highlight);
    }
    return navigator.animateToExistingId(
      id,
      alignment: alignment,
      duration: duration,
      curve: curve,
      highlight: highlight,
    );
  }

  /// 滚动或瞬时回到列表底部最新消息边缘并自动清零未读计数。
  ///
  /// Scrolls smoothly or jumps instantly to the newest bottom edge and clears
  /// unread counters.
  ///
  /// 参数说明 / Parameters:
  /// - [animate]：是否执行平滑过渡动画 / Whether to animate smoothly.
  ///
  /// 返回值 / Returns:
  /// - `Future<void>`：贴底完成句柄 / Future completing once at bottom.
  Future<void> scrollToBottom({bool animate = true}) {
    unreadTracker.clearUnread();
    return navigator.scrollToBottom(
      animate: animate,
      autoConfig: config.autoScrollConfig,
    );
  }

  /// 跳转到离底期间锁定的首条未读消息 `firstUnreadId`（无首条未读时自动回到底部）。
  ///
  /// Navigates to `firstUnreadId`, or falls back to scrolling to bottom.
  ///
  /// 参数说明 / Parameters:
  /// - [animate]：是否平滑滚动前往 / Whether to animate smoothly.
  /// - [highlight]：落点后是否高亮首条未读 / Whether to highlight on landing.
  ///
  /// 返回值 / Returns:
  /// - `Future<bool>`：成功命中首条未读返回 `true` / `true` if navigated to unread.
  Future<bool> jumpToFirstUnread({bool animate = true, bool highlight = true}) {
    final String? target = unreadTracker.stateNotifier.value.firstUnreadId;
    if (target == null || !store.table.slotById.containsKey(target)) {
      scrollToBottom(animate: animate);
      return Future<bool>.value(false);
    }
    return animate
        ? animateToId(target, alignment: 0.85, highlight: highlight)
        : jumpToId(target, alignment: 0.85, highlight: highlight);
  }

  /// 消费 `@我` 队列中的下一条消息 ID 并平滑定位至该消息。
  ///
  /// Dequeues the next `@mention` item ID and navigates to it.
  ///
  /// 参数说明 / Parameters:
  /// - [animate]：是否使用平滑滚动 / Whether to animate smoothly.
  /// - [highlight]：落点后是否触发高亮脉冲 / Whether to highlight after landing.
  ///
  /// 返回值 / Returns:
  /// - `Future<bool>`：成功跳转返回 `true`，队列为空返回 `false` /
  ///   `true` if navigated to a mention, or `false` when empty.
  Future<bool> jumpToNextMention({bool animate = true, bool highlight = true}) {
    final String? next = unreadTracker.consumeNextMentionId();
    if (next == null) return Future<bool>.value(false);
    return animate
        ? animateToId(next, alignment: 0.5, highlight: highlight)
        : jumpToId(next, alignment: 0.5, highlight: highlight);
  }

  /// 手动触发向顶部历史侧的分页加载请求。
  ///
  /// Manually triggers older-history pagination loading.
  ///
  /// 返回值 / Returns:
  /// - `Future<void>`：分页加载完成句柄 / Future completing after page load.
  Future<void> loadOlder() => pagination.loadOlder();

  /// 手动触发向底部最新侧的分页加载请求（用于 `detached` 历史切片窗口）。
  ///
  /// Manually triggers newer-direction pagination loading in detached mode.
  ///
  /// 返回值 / Returns:
  /// - `Future<void>`：分页加载完成句柄 / Future completing after page load.
  Future<void> loadNewer() => pagination.loadNewer();

  /// 进入围绕目标锚点展开的历史独立切片模式（`ChatWindowMode.detached`）。
  ///
  /// Enters `ChatWindowMode.detached` centered around [anchorId] in 1 frame.
  ///
  /// 参数说明 / Parameters:
  /// - [items]：历史上下文切片列表（`0` 为切片最新项） / Context slice items.
  /// - [anchorId]：直达定位的目标消息 ID / Target anchor message ID.
  /// - [alignment]：落点视口对齐比例 / Viewport alignment ratio.
  /// - [highlight]：是否触发落点高亮脉冲 / Whether to trigger highlight pulse.
  void enterDetachedWindow({
    required List<T> items,
    required String anchorId,
    double alignment = 0.5,
    bool highlight = true,
  }) => mutations.enterDetachedWindow(
    items: items,
    anchorId: anchorId,
    alignment: alignment,
    highlight: highlight,
  );

  /// 从历史独立切片模式一键返回最新实时消息流窗口（`ChatWindowMode.live`）。
  ///
  /// Returns from detached slice mode back to `ChatWindowMode.live`.
  ///
  /// 参数说明 / Parameters:
  /// - [latestItems]：可选替换的最新实时窗口消息页 / Optional latest page items.
  /// - [highlightNewest]：回到最新流后是否高亮最新消息 / Highlight newest item.
  void returnToLiveWindow({
    List<T>? latestItems,
    bool highlightNewest = false,
  }) {
    mutations.cancelPendingRemovalTimers();
    pagination.bumpEpochAndReset(mode: ChatWindowMode.live);
    unreadTracker.clearUnread();
    if (latestItems != null) {
      burstGate.runBatchSuppressed<void>(() => store.replaceAll(latestItems));
    }
    if (store.isNotEmpty) {
      navigator.jumpToExistingId(
        store.table.newestId!,
        alignment: 0.0,
        highlight: highlightNewest,
      );
    }
  }

  /// 切换到全新会话（自增世代令牌号以丢弃旧会话在途异步分页结果，重置全部状态）。
  ///
  /// Resets all state for a new conversation and increments the session epoch.
  ///
  /// 参数说明 / Parameters:
  /// - [initialItems]：新会话的首屏消息列表 / Initial items of new conversation.
  void resetForNewConversation({List<T> initialItems = const []}) {
    mutations.cancelPendingRemovalTimers();
    highlightDriver.cancelAll();
    burstGate.reset();
    pagination.bumpEpochAndReset(mode: ChatWindowMode.live);
    unreadTracker.resetAll();
    exposureTracker.reset();
    viewportBridge.anchorRetainer.reset();
    topVisibleDateNotifier.value = null;
    setInitialItems(initialItems);
  }
}
