import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../data/chat_slot_store.dart';
import '../models/chat_visible_item_metric.dart';
import '../rendering/chat_viewport_layout_metrics.dart';

/// 为平滑滚动导航器估算近距目标像素偏移与可见项平均尺寸的几何辅助器。
///
/// Geometric helper estimating direct pixel scroll targets and average item
/// extents for nearby animated navigation.
abstract final class ChatScrollTargetEstimator {
  /// 近距离直接像素滚动的最大跨越条目阈值（约 2.5 屏以内）。
  ///
  /// Maximum slot index gap eligible for single-segment direct pixel animation.
  static const int maxNearIndexGap = 22;

  /// 对已在屏或距离可视区不超过 `maxNearIndexGap` 的目标计算直接滚动像素位置。
  ///
  /// Computes direct target scroll pixels for items within [maxNearIndexGap] of
  /// the visible range, or returns `null` when far bridging should be used.
  ///
  /// 参数说明 / Parameters:
  /// - [store]：消息插槽仓库 / Message slot store.
  /// - [metrics]：最近一帧视口几何快照 / Latest viewport layout metrics.
  /// - [targetId]：目标消息唯一 ID / Target item unique ID.
  /// - [targetIdx]：目标消息在仓库中的时序索引 / Target chronological index.
  /// - [alignment]：目标在视口主轴内的对齐比例（`0.0..1.0`） /
  ///   Target viewport alignment (`0.0` bottom, `0.5` center, `1.0` top).
  ///
  /// 返回值 / Returns:
  /// - `double?`：夹紧后的目标滚动偏移像素值，超出近距范围时返回 `null` /
  ///   Clamped target scroll offset, or `null` if beyond near-distance range.
  static double? estimateDirectPixels<T>({
    required ChatSlotStore<T> store,
    required ChatViewportLayoutMetrics metrics,
    required String targetId,
    required int targetIdx,
    required double alignment,
  }) {
    if (metrics.visibleMetrics.isEmpty) {
      return null;
    }
    for (final ChatVisibleItemMetric vis in metrics.visibleMetrics) {
      if (vis.id == targetId) {
        final double desiredTop =
            math.max(0.0, metrics.viewportDimension - vis.itemExtent) *
            (1.0 - alignment);
        return (metrics.pixels + (desiredTop - vis.leadingEdge)).clamp(
          metrics.minScrollExtent,
          metrics.maxScrollExtent,
        );
      }
    }

    final int topVisIdx = store.indexOfId(metrics.visibleMetrics.first.id);
    final int botVisIdx = store.indexOfId(metrics.visibleMetrics.last.id);
    final int minIdx = math.min(topVisIdx, botVisIdx);
    final int maxIdx = math.max(topVisIdx, botVisIdx);
    final double avg = averageVisibleExtent(metrics);

    if (targetIdx < minIdx && (minIdx - targetIdx) <= maxNearIndexGap) {
      final double delta = (minIdx - targetIdx) * avg;
      return (metrics.pixels - delta).clamp(
        metrics.minScrollExtent,
        metrics.maxScrollExtent,
      );
    }
    if (targetIdx > maxIdx && (targetIdx - maxIdx) <= maxNearIndexGap) {
      final double delta = (targetIdx - maxIdx) * avg;
      return (metrics.pixels + delta).clamp(
        metrics.minScrollExtent,
        metrics.maxScrollExtent,
      );
    }
    return null;
  }

  /// 计算当前在屏可见条目的算术平均主轴像素高度。
  ///
  /// Computes the arithmetic mean main-axis extent of currently visible items.
  ///
  /// 参数说明 / Parameters:
  /// - [metrics]：最近一帧视口几何快照 / Latest viewport layout metrics.
  ///
  /// 返回值 / Returns:
  /// - `double`：夹紧在合理区间内的平均条目像素高度 / Clamped average item extent.
  static double averageVisibleExtent(ChatViewportLayoutMetrics metrics) {
    if (metrics.visibleMetrics.isEmpty) {
      return 76.0;
    }
    var sum = 0.0;
    for (final ChatVisibleItemMetric item in metrics.visibleMetrics) {
      sum += item.itemExtent;
    }
    return (sum / metrics.visibleMetrics.length).clamp(24.0, 400.0);
  }

  /// 执行远距离跨百/千条消息的两阶段视觉桥接平滑跳转流程。
  ///
  /// Runs a two-stage bridged smooth scroll across large item distances.
  ///
  /// 参数说明 / Parameters:
  /// - [store]：消息插槽仓库 / Message slot store.
  /// - [scrollController]：原生滚动控制器 / Attached scroll controller.
  /// - [metricsGetter]：实时获取最新视口几何快照的回调 / Latest metrics getter.
  /// - [issueJump]：下发单帧重锚点指令的回调 / Single-frame jump issuer.
  /// - [isCancelled]：检查本次导航是否已被新操作抢占的回调 / Cancellation check.
  /// - [id]：目标消息 ID / Target item ID.
  /// - [targetIdx]：目标时序索引 / Target chronological index.
  /// - [alignment]：目标对齐比例 / Target viewport alignment.
  /// - [duration]：总动画持续时间 / Total animation duration.
  /// - [curve]：减速停靠插值曲线 / Deceleration curve.
  ///
  /// 返回值 / Returns:
  /// - `Future<void>`：两阶段桥接滚动完成句柄 / Future completing on landing.
  static Future<void> runFarBridgedScroll<T>({
    required ChatSlotStore<T> store,
    required ScrollController scrollController,
    required ChatViewportLayoutMetrics? Function() metricsGetter,
    required void Function(String slotId, double alignment) issueJump,
    required bool Function() isCancelled,
    required String id,
    required int targetIdx,
    required double alignment,
    required Duration duration,
    required Curve curve,
  }) async {
    final ChatViewportLayoutMetrics? m = metricsGetter();
    if (m == null) return;
    final int pivot = m.visibleMetrics.isEmpty
        ? store.table.centerIndex
        : store.indexOfId(m.visibleMetrics.first.id);
    final bool goingOlder = targetIdx > pivot;
    final double lead =
        (m.pixels + (goingOlder ? 0.75 : -0.75) * m.viewportDimension).clamp(
          m.minScrollExtent,
          m.maxScrollExtent,
        );
    final int leadMs = (duration.inMilliseconds * 0.3).round().clamp(40, 120);
    final int landMs = math.max(60, duration.inMilliseconds - leadMs);

    if ((lead - m.pixels).abs() > 2.0) {
      await scrollController.animateTo(
        lead,
        duration: Duration(milliseconds: leadMs),
        curve: Curves.easeIn,
      );
    }
    if (isCancelled()) return;

    issueJump(id, goingOlder ? 1.0 : 0.0);
    await Future<void>.delayed(const Duration(milliseconds: 16));
    final ChatViewportLayoutMetrics? mAfter = metricsGetter();
    if (isCancelled() || mAfter == null) return;

    final double? refine = estimateDirectPixels<T>(
      store: store,
      metrics: mAfter,
      targetId: id,
      targetIdx: store.indexOfId(id),
      alignment: alignment,
    );
    if (refine != null &&
        scrollController.hasClients &&
        (refine - scrollController.offset).abs() > 1.0) {
      await scrollController.animateTo(
        refine,
        duration: Duration(milliseconds: landMs),
        curve: curve,
      );
    }
    if (!isCancelled()) {
      issueJump(id, alignment);
    }
  }
}
