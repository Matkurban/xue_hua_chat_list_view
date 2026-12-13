import 'package:flutter/widgets.dart';

import '../config/chat_auto_scroll_config.dart';
import '../data/chat_slot_store.dart';
import '../models/chat_jump_request.dart';
import '../pagination/chat_pagination_coordinator.dart';
import '../rendering/chat_viewport_behavior_bridge.dart';
import '../rendering/chat_viewport_layout_metrics.dart';
import 'chat_scroll_target_estimator.dart';

/// 执行 `O(1)` 动态重锚点瞬时跳转、近距像素平滑滚动与远距跨段视觉桥接的导航执行器。
///
/// Scroll navigator executing `O(1)` center-reanchored instant jumps,
/// near-range smooth scrolling, and far-range bridged animated transitions.
class ChatScrollNavigator<T> {
  /// 创建聊天列表滚动导航执行器实例。
  ///
  /// Creates a [ChatScrollNavigator] instance.
  ///
  /// 参数说明 / Parameters:
  /// - [store]：消息插槽仓库 / Reactive message slot store.
  /// - [pagination]：双向分页协调器 / Pagination coordinator.
  /// - [viewportBridge]：视口行为桥接器 / Viewport behavior bridge.
  /// - [onHighlightRequested]：触发目标落点高亮的回调 / Highlight trigger callback.
  ChatScrollNavigator({
    required this.store,
    required this.pagination,
    required this.viewportBridge,
    required this.onHighlightRequested,
  });

  /// 关联的消息插槽仓库。
  ///
  /// Associated message slot store.
  final ChatSlotStore<T> store;

  /// 双向分页状态协调器。
  ///
  /// Bidirectional pagination coordinator.
  final ChatPaginationCoordinator<T> pagination;

  /// 渲染视口行为桥接器。
  ///
  /// Viewport behavior and anchor retention bridge.
  final ChatViewportBehaviorBridge viewportBridge;

  /// 触发目标消息落点高亮的回调。
  ///
  /// Callback firing a highlight pulse on a target item ID.
  final ValueChanged<String> onHighlightRequested;

  /// 绑定到底层 `Scrollable` 的原生滚动控制器。
  ///
  /// Underlying [ScrollController] attached to the chat [Scrollable].
  final ScrollController scrollController = ScrollController();

  /// 向视口下发单帧 `O(1)` 精准跳转请求的通知器。
  ///
  /// Notifier delivering single-frame [ChatJumpRequest]s to the viewport.
  final ValueNotifier<ChatJumpRequest?> jumpRequestNotifier =
      ValueNotifier<ChatJumpRequest?>(null);

  /// 最近一次布局收敛后的几何快照。
  ///
  /// Most recent converged viewport layout metrics snapshot.
  ChatViewportLayoutMetrics? latestMetrics;

  int _jumpTokenCounter = 0;
  int _activeNavigationId = 0;
  bool _isDisposed = false;

  /// 当前是否处于程序化跳转或平滑定位动画执行期间。
  ///
  /// Whether a programmatic jump or animated scroll is currently running.
  bool get isProgrammaticScrolling =>
      pagination.isSuspendedByProgrammaticScroll;

  /// 在单次布局帧内 `O(1)` 瞬时定位到已存在于仓库中的目标消息。
  ///
  /// Positions [id] at [alignment] within a single `O(1)` layout pass.
  ///
  /// 参数说明 / Parameters:
  /// - [id]：目标消息唯一 ID / Target message unique ID.
  /// - [alignment]：视口主轴对齐比例（`0.0` 贴底，`0.5` 居中，`1.0` 贴顶） /
  ///   Target viewport alignment (`0.0` bottom, `0.5` center, `1.0` top).
  /// - [highlight]：落点后是否触发高亮脉冲 / Whether to pulse highlight.
  ///
  /// 返回值 / Returns:
  /// - `bool`：命中并已下发单帧跳转请求时返回 `true` / `true` if found and issued.
  bool jumpToExistingId(
    String id, {
    double alignment = 0.5,
    bool highlight = false,
  }) {
    if (_isDisposed || !store.table.slotById.containsKey(id)) return false;
    _activeNavigationId += 1;
    viewportBridge.deferBottomSnap = false;
    _haltActiveBallistic();
    _issueSingleFrameJump(id, alignment.clamp(0.0, 1.0));
    if (highlight) onHighlightRequested(id);
    return true;
  }

  /// 平滑滚动定位到目标消息（近距走真实像素滚动，远距走两阶段跨段视觉桥接）。
  ///
  /// Smoothly animates to [id] at [alignment] via direct pixel animation or a
  /// two-stage visual bridge for long-distance jumps.
  ///
  /// 参数说明 / Parameters:
  /// - [id]：目标消息唯一 ID / Target message unique ID.
  /// - [alignment]：目标对齐系数（`0.0..1.0`） / Target alignment (`0.0..1.0`).
  /// - [duration]：总动画时长 / Total animation duration.
  /// - [curve]：减速停靠插值曲线 / Deceleration curve.
  /// - [highlight]：落点后是否高亮目标消息 / Whether to highlight after landing.
  ///
  /// 返回值 / Returns:
  /// - `Future<bool>`：成功停靠返回 `true`，目标不存在返回 `false` /
  ///   Completes with `true` upon arrival, or `false` if absent.
  Future<bool> animateToExistingId(
    String id, {
    double alignment = 0.5,
    Duration duration = const Duration(milliseconds: 360),
    Curve curve = Curves.easeOutCubic,
    bool highlight = true,
  }) async {
    final int targetIdx = store.indexOfId(id);
    if (_isDisposed || targetIdx < 0) return false;
    final double clamped = alignment.clamp(0.0, 1.0);
    if (!scrollController.hasClients ||
        latestMetrics == null ||
        duration <= Duration.zero) {
      return jumpToExistingId(id, alignment: clamped, highlight: highlight);
    }

    final int navToken = ++_activeNavigationId;
    pagination.isSuspendedByProgrammaticScroll = true;
    try {
      final double? direct = ChatScrollTargetEstimator.estimateDirectPixels<T>(
        store: store,
        metrics: latestMetrics!,
        targetId: id,
        targetIdx: targetIdx,
        alignment: clamped,
      );
      if (direct != null) {
        await scrollController.animateTo(
          direct,
          duration: duration,
          curve: curve,
        );
        if (_isDisposed || navToken != _activeNavigationId) return false;
        _issueSingleFrameJump(id, clamped);
      } else {
        await ChatScrollTargetEstimator.runFarBridgedScroll<T>(
          store: store,
          scrollController: scrollController,
          metricsGetter: () => latestMetrics,
          issueJump: _issueSingleFrameJump,
          isCancelled: () => _isDisposed || navToken != _activeNavigationId,
          id: id,
          targetIdx: targetIdx,
          alignment: clamped,
          duration: duration,
          curve: curve,
        );
        if (_isDisposed || navToken != _activeNavigationId) return false;
      }
      if (highlight) onHighlightRequested(id);
      return true;
    } finally {
      if (navToken == _activeNavigationId) {
        pagination.isSuspendedByProgrammaticScroll = false;
      }
    }
  }

  /// 平滑或瞬时滚动到底部最新消息边缘。
  ///
  /// Scrolls smoothly or jumps instantly to the newest bottom edge.
  ///
  /// 参数说明 / Parameters:
  /// - [animate]：是否启用平滑过渡动画 / Whether to animate smoothly.
  /// - [autoConfig]：自动滚动时长与曲线配置 / Auto-scroll timing configuration.
  ///
  /// 返回值 / Returns:
  /// - `Future<void>`：贴底滚动完成句柄 / Future completing once at bottom.
  Future<void> scrollToBottom({
    required bool animate,
    required ChatAutoScrollConfig autoConfig,
  }) async {
    if (_isDisposed || store.isEmpty) return;
    if (!animate ||
        !scrollController.hasClients ||
        latestMetrics == null ||
        latestMetrics!.isShortList ||
        store.table.centerIndex > 28) {
      jumpToExistingId(store.table.newestId!, alignment: 0.0);
      return;
    }
    final int navToken = ++_activeNavigationId;
    pagination.isSuspendedByProgrammaticScroll = true;
    try {
      final double minExt = scrollController.position.minScrollExtent;
      if ((scrollController.offset - minExt).abs() > 0.5) {
        await scrollController.animateTo(
          minExt,
          duration: autoConfig.scrollDuration,
          curve: autoConfig.scrollCurve,
        );
      }
      if (!_isDisposed && navToken == _activeNavigationId) {
        normalizeCenterToNewestIfIdleAtBottom();
      }
    } finally {
      viewportBridge.deferBottomSnap = false;
      if (navToken == _activeNavigationId) {
        pagination.isSuspendedByProgrammaticScroll = false;
      }
    }
  }

  /// 当静止停留在底部最新侧且 `center` 偏离索引 `0` 时，无感归一化 `center` 回索引 `0`。
  ///
  /// Seamlessly normalizes `centerSlotId` back to `index 0` when idle at bottom.
  void normalizeCenterToNewestIfIdleAtBottom() {
    if (_isDisposed || store.isEmpty || store.table.centerIndex == 0) return;
    final ChatViewportLayoutMetrics? m = latestMetrics;
    if (m == null || m.distanceFromBottom > 0.5) return;
    if (scrollController.hasClients &&
        scrollController.position.isScrollingNotifier.value) {
      return;
    }
    _issueSingleFrameJump(store.table.newestId!, 0.0);
  }

  /// 释放滚动控制器与跳转通知器资源。
  ///
  /// Disposes [scrollController] and [jumpRequestNotifier].
  void dispose() {
    if (_isDisposed) return;
    _isDisposed = true;
    scrollController.dispose();
    jumpRequestNotifier.dispose();
  }

  /// 下发单帧 `center` 重锚点与对齐请求。
  ///
  /// Issues a single-frame center re-anchor and alignment request.
  ///
  /// 参数说明 / Parameters:
  /// - [slotId]：目标消息 ID / Target slot ID.
  /// - [alignment]：目标对齐比例 / Target viewport alignment.
  void _issueSingleFrameJump(String slotId, double alignment) {
    _jumpTokenCounter += 1;
    jumpRequestNotifier.value = ChatJumpRequest(
      slotId: slotId,
      alignment: alignment,
      token: _jumpTokenCounter,
    );
    store.setCenterSlotId(slotId, forceNotify: true);
  }

  /// 立即中止已挂载 `ScrollPosition` 上的惯性抛掷活动。
  ///
  /// Halts active ballistic inertia on the attached scroll position.
  void _haltActiveBallistic() {
    if (scrollController.hasClients) {
      final ScrollPosition pos = scrollController.position;
      if (pos.isScrollingNotifier.value) pos.jumpTo(pos.pixels);
    }
  }
}
