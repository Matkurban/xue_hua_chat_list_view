import 'dart:async';

import '../animation/chat_animation_burst_gate.dart';
import '../config/chat_list_config.dart';
import '../data/chat_item_slot.dart';
import '../data/chat_keyed_differ.dart';
import '../data/chat_slot_store.dart';
import '../enums/chat_insert_scroll_policy.dart';
import '../enums/chat_window_mode.dart';
import '../models/chat_diff_patch.dart';
import '../pagination/chat_pagination_coordinator.dart';
import '../rendering/chat_viewport_behavior_bridge.dart';
import 'chat_exposure_tracker.dart';
import 'chat_scroll_navigator.dart';
import 'chat_unread_tracker.dart';

/// 协同处理数据增删改、快照同步、折叠退场定时器以及 `Live` / `Detached` 窗口切换的内部委托器。
///
/// Internal delegate coordinating slot mutations, snapshot diffing, animated
/// removal timers, and `Live`/`Detached` window transitions.
class ChatControllerMutationDelegate<T> {
  /// 创建控制器数据与窗口变更委托器实例。
  ///
  /// Creates a [ChatControllerMutationDelegate] instance.
  ///
  /// 参数说明 / Parameters:
  /// - [store]：消息插槽仓库 / Message slot store.
  /// - [differ]：键值差异比对器 / Keyed snapshot differ.
  /// - [burstGate]：动画洪峰门控 / Animation burst gate.
  /// - [unreadTracker]：未读与提及追踪器 / Unread and mention tracker.
  /// - [exposureTracker]：驻留曝光追踪器 / Dwell exposure tracker.
  /// - [pagination]：双向分页协调器 / Pagination coordinator.
  /// - [navigator]：滚动跳转导航器 / Scroll navigator.
  /// - [viewportBridge]：渲染视口桥接器 / Viewport behavior bridge.
  ChatControllerMutationDelegate({
    required this.store,
    required this.differ,
    required this.burstGate,
    required this.unreadTracker,
    required this.exposureTracker,
    required this.pagination,
    required this.navigator,
    required this.viewportBridge,
  });

  /// 消息插槽仓库 / Message slot store.
  final ChatSlotStore<T> store;

  /// `O(N)` 快照差异比对器 / `O(N)` keyed snapshot differ.
  final ChatKeyedDiffer<T> differ;

  /// 高频洪峰降级门控器 / High-frequency burst suppression gate.
  final ChatAnimationBurstGate burstGate;

  /// 未读计数与 `@我` 队列追踪器 / Unread counter and `@mention` queue tracker.
  final ChatUnreadTracker unreadTracker;

  /// 可视区驻留曝光追踪器 / Viewport dwell exposure tracker.
  final ChatExposureTracker exposureTracker;

  /// 双向分页与窗口模式协调器 / Bidirectional pagination and window coordinator.
  final ChatPaginationCoordinator<T> pagination;

  /// 滚动定位导航器 / Scroll and jump navigator.
  final ChatScrollNavigator<T> navigator;

  /// 渲染视口保位桥接器 / Viewport behavior bridge.
  final ChatViewportBehaviorBridge viewportBridge;

  final Map<String, Timer> _removalFallbackTimers = <String, Timer>{};

  /// 在底部插入单条新消息并根据贴底策略、洪峰门控自动决策滚动或未读累加。
  ///
  /// Inserts a single message at `index 0` and applies scroll policy, burst
  /// gating, and unread/mention tracking.
  ///
  /// 参数说明 / Parameters:
  /// - [item]：新到达或新发送的消息对象 / Incoming or outgoing message item.
  /// - [config]：当前列表聚合配置 / Active chat list configuration.
  /// - [isSelf]：是否为当前用户自己发送的消息 / Whether sent by the local user.
  /// - [policy]：可选显式滚动策略覆盖 / Optional explicit scroll policy override.
  /// - [isMention]：是否为 `@我` 提及消息 / Whether this message mentions local user.
  void insertBottom(
    T item, {
    required ChatListConfig config,
    bool isSelf = false,
    ChatInsertScrollPolicy? policy,
    bool isMention = false,
  }) {
    final ChatInsertScrollPolicy effective =
        policy ??
        (isSelf
            ? ChatInsertScrollPolicy.alwaysScrollToBottom
            : ChatInsertScrollPolicy.autoWhenNearBottom);
    final bool wasNear = unreadTracker.isNearBottom;
    final bool shouldScroll =
        effective == ChatInsertScrollPolicy.alwaysScrollToBottom ||
        (effective == ChatInsertScrollPolicy.autoWhenNearBottom && wasNear);
    final bool canAnimate = burstGate.registerSingleInsertAndCheckAnimation(
      config.animationConfig,
    );

    if (shouldScroll) {
      unreadTracker.clearUnread();
      final bool smooth =
          canAnimate &&
          navigator.scrollController.hasClients &&
          navigator.latestMetrics != null &&
          !navigator.latestMetrics!.isShortList &&
          config.autoScrollConfig.scrollDuration > Duration.zero;
      viewportBridge.deferBottomSnap = smooth;
      final List<String> inserted = store.prependNewest(<T>[
        item,
      ], animateSingle: canAnimate);
      if (inserted.isEmpty) {
        viewportBridge.deferBottomSnap = false;
        return;
      }
      if (smooth) {
        scheduleMicrotask(() {
          navigator.scrollToBottom(
            animate: true,
            autoConfig: config.autoScrollConfig,
          );
        });
      } else {
        navigator.jumpToExistingId(store.table.newestId!, alignment: 0.0);
      }
      return;
    }

    viewportBridge.deferBottomSnap = false;
    final List<String> inserted = store.prependNewest(<T>[
      item,
    ], animateSingle: false);
    if (!isSelf && inserted.isNotEmpty) {
      unreadTracker.recordUnreadIncoming(inserted);
      if (isMention) unreadTracker.addMentions(inserted);
    }
  }

  /// 在底部批量插入多条消息（强制跳过逐条动画稳帧，按策略合并贴底或批量记入未读）。
  ///
  /// Inserts a batch of messages at `index 0` in `0ms` burst-suppressed mode.
  ///
  /// 参数说明 / Parameters:
  /// - [items]：按最新到最旧排列的批量新消息 / Batch ordered newest to oldest.
  /// - [config]：当前列表聚合配置 / Active chat list configuration.
  /// - [policy]：滚动策略 / Scroll policy.
  /// - [mentionIds]：其中包含的 `@我` 消息 ID 列表 / Mentioned item IDs in batch.
  void insertBatchBottom(
    List<T> items, {
    required ChatListConfig config,
    ChatInsertScrollPolicy policy = ChatInsertScrollPolicy.autoWhenNearBottom,
    List<String> mentionIds = const <String>[],
  }) {
    if (items.isEmpty) return;
    if (items.length == 1) {
      insertBottom(
        items.first,
        config: config,
        policy: policy,
        isMention: mentionIds.contains(store.idMapper(items.first)),
      );
      return;
    }
    final bool wasNear = unreadTracker.isNearBottom;
    final bool shouldScroll =
        policy == ChatInsertScrollPolicy.alwaysScrollToBottom ||
        (policy == ChatInsertScrollPolicy.autoWhenNearBottom && wasNear);
    final List<String> inserted = burstGate.runBatchSuppressed<List<String>>(
      () => store.prependNewest(items),
    );
    if (inserted.isEmpty) return;
    if (shouldScroll) {
      unreadTracker.clearUnread();
      navigator.jumpToExistingId(store.table.newestId!, alignment: 0.0);
    } else {
      unreadTracker.recordUnreadIncoming(inserted);
      if (mentionIds.isNotEmpty) unreadTracker.addMentions(mentionIds);
    }
  }

  /// 按 ID 删除消息（在屏消息默认先执行高度平滑折叠退场动画，离屏消息立即物理移除）。
  ///
  /// Removes [id], playing a smooth collapse exit animation when mounted and
  /// [animate] is `true`, or removing immediately when offscreen.
  ///
  /// 参数说明 / Parameters:
  /// - [id]：目标消息唯一 ID / Target item ID.
  /// - [config]：当前列表配置 / Active list configuration.
  /// - [animate]：是否执行折叠退场动画 / Whether to animate collapse.
  ///
  /// 返回值 / Returns:
  /// - `bool`：命中并启动或完成移除时返回 `true` / `true` if found.
  bool removeById(
    String id, {
    required ChatListConfig config,
    bool animate = true,
  }) {
    final ChatItemSlot<T>? slot = store.slotById(id);
    if (slot == null) return false;
    unreadTracker.removeDeletedId(id);

    if (animate &&
        config.animationConfig.enableRemoveAnimation &&
        slot.isMounted &&
        !burstGate.isSuppressingAnimations) {
      if (!slot.isRemovingNotifier.value) {
        slot.isRemovingNotifier.value = true;
        _removalFallbackTimers[id]?.cancel();
        _removalFallbackTimers[id] = Timer(
          config.animationConfig.removeDuration +
              const Duration(milliseconds: 80),
          () => finalizeRemoval(id),
        );
      }
      return true;
    }
    return finalizeRemoval(id);
  }

  /// 在折叠退场动画结束时物理移除对应插槽并清理保底定时器。
  ///
  /// Physically removes [id] from [store] once its collapse animation finishes.
  ///
  /// 参数说明 / Parameters:
  /// - [id]：完成折叠的消息唯一 ID / Unique ID of the collapsed item.
  ///
  /// 返回值 / Returns:
  /// - `bool`：物理移除成功返回 `true` / `true` if removed from store.
  bool finalizeRemoval(String id) {
    _removalFallbackTimers.remove(id)?.cancel();
    return store.removeById(id);
  }

  /// 执行 `O(N)` 声明式快照同步（仅单条更新时 0 结构通知，结构变化时复用全部存活插槽）。
  ///
  /// Synchronizes [store] with [snapshot] in `O(N)` via [ChatKeyedDiffer].
  ///
  /// 参数说明 / Parameters:
  /// - [snapshot]：目标完整有序快照列表（`0` 为最新） / Target snapshot (`0` newest).
  void syncSnapshot(List<T> snapshot) {
    final ChatDiffPatch<T> patch = differ.diff(
      currentSlots: store.table.unmodifiableSlots,
      currentSlotMap: store.table.unmodifiableSlotMap,
      targetSnapshot: snapshot,
    );
    for (final String removed in patch.removedIds) {
      _removalFallbackTimers.remove(removed)?.cancel();
      unreadTracker.removeDeletedId(removed);
    }
    burstGate.runBatchSuppressed<void>(() => store.applyDiffPatch(patch));
  }

  /// 切换到围绕目标锚点展开的历史独立切片模式（`ChatWindowMode.detached`）。
  ///
  /// Enters `ChatWindowMode.detached` centered around [anchorId] in 1 frame.
  ///
  /// 参数说明 / Parameters:
  /// - [items]：围绕锚点的历史上下文切片列表 / Context slice around [anchorId].
  /// - [anchorId]：目标直达消息唯一 ID / Target anchor message ID.
  /// - [alignment]：视口落点对齐比例 / Viewport alignment ratio.
  /// - [highlight]：是否触发落点脉冲高亮 / Whether to trigger highlight pulse.
  void enterDetachedWindow({
    required List<T> items,
    required String anchorId,
    double alignment = 0.5,
    bool highlight = true,
  }) {
    cancelPendingRemovalTimers();
    pagination.bumpEpochAndReset(mode: ChatWindowMode.detached);
    unreadTracker.clearUnread();
    burstGate.runBatchSuppressed<void>(
      () => store.replaceAll(items, anchorId: anchorId),
    );
    navigator.jumpToExistingId(
      anchorId,
      alignment: alignment,
      highlight: highlight,
    );
  }

  /// 取消所有在途的删除折叠保底定时器。
  ///
  /// Cancels all active removal fallback timers.
  void cancelPendingRemovalTimers() {
    for (final Timer t in _removalFallbackTimers.values) {
      t.cancel();
    }
    _removalFallbackTimers.clear();
  }
}
