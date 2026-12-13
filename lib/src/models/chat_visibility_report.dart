import 'package:flutter/foundation.dart';

import 'chat_visible_item_metric.dart';

/// 可视区域当前可见条目集合与新增驻留曝光条目的批量报告模型。
///
/// Immutable batch report containing currently visible item metrics and newly
/// dwell-qualified exposed item identifiers.
@immutable
class ChatVisibilityReport {
  /// 创建可视区曝光报告实例。
  ///
  /// Creates a [ChatVisibilityReport] snapshot.
  ///
  /// 参数说明 / Parameters:
  /// - [visibleMetrics]：当前视口内所有可见条目的几何指标（按自顶向下排序） /
  ///   Geometric metrics of all items currently intersecting the viewport.
  /// - [newlyExposedIds]：本批次新满足可见面积与驻留时长阈值的消息 ID 列表 /
  ///   Item IDs that newly met visibility fraction and dwell duration thresholds.
  const ChatVisibilityReport({
    this.visibleMetrics = const [],
    this.newlyExposedIds = const [],
  });

  /// 当前视口内全部可见消息条目的几何指标集合。
  ///
  /// Ordered list of geometric metrics for all currently visible items.
  final List<ChatVisibleItemMetric> visibleMetrics;

  /// 本次报告周期内新增触发有效驻留曝光回执的消息 ID 列表。
  ///
  /// List of item IDs newly confirmed as exposed after dwell debouncing.
  final List<String> newlyExposedIds;
}
