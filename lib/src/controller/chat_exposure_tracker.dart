import 'dart:async';

import 'package:flutter/foundation.dart';

import '../config/chat_visibility_config.dart';
import '../models/chat_visibility_report.dart';
import '../models/chat_visible_item_metric.dart';
import '../typedefs/chat_items_exposed_callback.dart';

/// 基于渲染层几何回调的可视比例与驻留防抖曝光统计器（支撑已读回执与阅后即焚）。
///
/// Dwell-debounced item exposure tracker powered directly by rendering geometry
/// snapshots for batched read receipts and burn-after-reading triggers.
class ChatExposureTracker {
  /// 创建可视区驻留防抖曝光追踪器实例。
  ///
  /// Creates a [ChatExposureTracker] instance.
  ///
  /// 参数说明 / Parameters:
  /// - [config]：可见面积比例与驻留防抖时长配置 / Visibility & dwell config.
  /// - [onItemsExposed]：批量曝光完成回调 / Batched exposed item IDs callback.
  ChatExposureTracker({
    this.config = const ChatVisibilityConfig(),
    this.onItemsExposed,
  });

  /// 对外暴露的最新可视区几何与新增曝光报告通知器。
  ///
  /// Notifier publishing the latest [ChatVisibilityReport].
  final ValueNotifier<ChatVisibilityReport> reportNotifier =
      ValueNotifier<ChatVisibilityReport>(const ChatVisibilityReport());

  /// 可见面积比例与驻留防抖阈值配置。
  ///
  /// Visibility fraction and dwell duration threshold configuration.
  ChatVisibilityConfig config;

  /// 新增有效曝光消息 ID 的批量上报回调。
  ///
  /// Optional callback invoked with batches of newly dwell-exposed item IDs.
  ChatItemsExposedCallback? onItemsExposed;

  final Set<String> _exposedIds = <String>{};
  final Map<String, Timer> _dwellTimers = <String, Timer>{};
  final List<String> _pendingBatch = <String>[];
  List<ChatVisibleItemMetric> _latestMetrics = const <ChatVisibleItemMetric>[];
  Timer? _batchFlushTimer;
  bool _isDisposed = false;

  /// 当前会话世代内已完成有效驻留曝光的全部消息 ID 只读集合。
  ///
  /// Unmodifiable set of all item IDs confirmed exposed in the current session.
  Set<String> get exposedIds => Set<String>.unmodifiable(_exposedIds);

  /// 接收渲染层最新一帧的可见条目几何指标并维护驻留防抖定时器。
  ///
  /// Processes the latest frame's [metrics] and manages per-item dwell timers.
  ///
  /// 参数说明 / Parameters:
  /// - [metrics]：自顶向下排序的当前在屏条目几何列表 / Current visible metrics.
  ///
  /// 返回值 / Returns:
  /// - `Set<String>`：当前满足最小可见比例阈值的消息 ID 集合 /
  ///   Set of item IDs currently meeting [ChatVisibilityConfig.minVisibleFraction].
  Set<String> processVisibleMetrics(List<ChatVisibleItemMetric> metrics) {
    if (_isDisposed) return const <String>{};
    _latestMetrics = metrics;

    final qualifying = <String>{
      for (final ChatVisibleItemMetric m in metrics)
        if (m.visibleFraction >= config.minVisibleFraction) m.id,
    };

    if (!config.enabled) {
      _cancelAllTimers();
      reportNotifier.value = ChatVisibilityReport(visibleMetrics: metrics);
      return qualifying;
    }

    final exitedIds = <String>[
      for (final String activeId in _dwellTimers.keys)
        if (!qualifying.contains(activeId)) activeId,
    ];
    for (final String exited in exitedIds) {
      _dwellTimers.remove(exited)?.cancel();
    }

    for (final String id in qualifying) {
      if (_exposedIds.contains(id) || _dwellTimers.containsKey(id)) {
        continue;
      }
      if (config.dwellDuration <= Duration.zero) {
        _markConfirmed(id);
      } else {
        _dwellTimers[id] = Timer(config.dwellDuration, () {
          _dwellTimers.remove(id);
          _markConfirmed(id);
        });
      }
    }

    reportNotifier.value = ChatVisibilityReport(
      visibleMetrics: metrics,
      newlyExposedIds: const <String>[],
    );
    return qualifying;
  }

  /// 清空所有已曝光历史与在途驻留计时器（切换会话时调用）。
  ///
  /// Clears exposed ID history and cancels all pending dwell timers.
  void reset() {
    if (_isDisposed) return;
    _cancelAllTimers();
    _exposedIds.clear();
    _pendingBatch.clear();
    _latestMetrics = const <ChatVisibleItemMetric>[];
    reportNotifier.value = const ChatVisibilityReport();
  }

  /// 销毁曝光追踪器并取消所有未决计时器。
  ///
  /// Disposes the tracker and cancels all active dwell timers.
  void dispose() {
    if (_isDisposed) return;
    _isDisposed = true;
    _cancelAllTimers();
    reportNotifier.dispose();
  }

  /// 取消并清空所有在途驻留计时器。
  ///
  /// Cancels and clears every active dwell timer.
  void _cancelAllTimers() {
    _batchFlushTimer?.cancel();
    _batchFlushTimer = null;
    for (final Timer timer in _dwellTimers.values) {
      timer.cancel();
    }
    _dwellTimers.clear();
  }

  /// 将驻留达标的条目加入待批量分发缓冲队列，并在同一事件循环帧末合并上报。
  ///
  /// Marks [id] as exposed and schedules a zero-delay timer batch emission.
  ///
  /// 参数说明 / Parameters:
  /// - [id]：达到驻留时长阈值的消息唯一 ID / Dwell-confirmed message ID.
  void _markConfirmed(String id) {
    if (_isDisposed || !_exposedIds.add(id)) return;
    _pendingBatch.add(id);
    _batchFlushTimer ??= Timer(Duration.zero, _flushBatch);
  }

  /// 批量分发合并后的新增曝光消息 ID 列表。
  ///
  /// Flushes the coalesced batch of newly exposed item IDs to listeners.
  void _flushBatch() {
    _batchFlushTimer = null;
    if (_isDisposed || _pendingBatch.isEmpty) return;
    final List<String> batch = List<String>.unmodifiable(_pendingBatch);
    _pendingBatch.clear();
    reportNotifier.value = ChatVisibilityReport(
      visibleMetrics: _latestMetrics,
      newlyExposedIds: batch,
    );
    onItemsExposed?.call(batch);
  }
}
