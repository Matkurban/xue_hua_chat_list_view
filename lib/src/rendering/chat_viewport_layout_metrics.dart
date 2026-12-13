import 'package:flutter/foundation.dart';

import '../models/chat_visible_item_metric.dart';

/// `RenderChatViewport` 在每次布局完成后向控制器上报的不可变几何快照。
///
/// Immutable post-layout viewport geometry snapshot reported from
/// `RenderChatViewport` to the controller layer.
@immutable
class ChatViewportLayoutMetrics {
  /// 创建视口布局度量快照实例。
  ///
  /// Creates a [ChatViewportLayoutMetrics] snapshot.
  ///
  /// 参数说明 / Parameters:
  /// - [pixels]：当前视口滚动偏移量 / Current scroll offset in pixels.
  /// - [minScrollExtent]：最新消息底部边界对应的最小滚动偏移 /
  ///   Minimum scroll extent corresponding to the bottom newest boundary.
  /// - [maxScrollExtent]：最旧历史顶部边界对应的最大滚动偏移 /
  ///   Maximum scroll extent corresponding to the top oldest boundary.
  /// - [viewportDimension]：当前视口主轴可用像素高度 /
  ///   Available main-axis viewport dimension in pixels.
  /// - [isShortList]：当前所有条目总高度是否小于视口高度 /
  ///   Whether total content extent is smaller than [viewportDimension].
  /// - [visibleMetrics]：当前视口内所有可见条目的几何指标（自顶向下排序） /
  ///   Ordered visible item metrics from viewport top to bottom.
  const ChatViewportLayoutMetrics({
    required this.pixels,
    required this.minScrollExtent,
    required this.maxScrollExtent,
    required this.viewportDimension,
    required this.isShortList,
    required this.visibleMetrics,
  });

  /// 当前已收敛的滚动偏移像素值。
  ///
  /// Current converged scroll offset in logical pixels.
  final double pixels;

  /// 贴紧最新消息底边时的最小滚动边界。
  ///
  /// Scroll offset boundary at the newest bottom edge.
  final double minScrollExtent;

  /// 贴紧最旧历史顶边时的最大滚动边界。
  ///
  /// Scroll offset boundary at the oldest top edge.
  final double maxScrollExtent;

  /// 当前视口主轴可用尺寸。
  ///
  /// Current viewport main-axis extent in pixels.
  final double viewportDimension;

  /// 内容总高度是否不足一屏（处于零 `shrinkWrap` 短列表原生引力排布态）。
  ///
  /// Whether total content fits inside one screen in short-list gravity mode.
  final bool isShortList;

  /// 当前视口内可见子项几何指标列表（按 `leadingEdge` 升序排列）。
  ///
  /// Visible item metrics ordered from top (`leadingEdge` ascending) to bottom.
  final List<ChatVisibleItemMetric> visibleMetrics;

  /// 当前视口距离底部最新消息侧的精确像素差值。
  ///
  /// Exact pixel distance from the current scroll offset to the bottom edge.
  double get distanceFromBottom => isShortList
      ? 0.0
      : (pixels - minScrollExtent).clamp(0.0, double.infinity);

  /// 当前视口距离顶部最旧历史侧的精确像素差值。
  ///
  /// Exact pixel distance from the current scroll offset to the top edge.
  double get distanceFromTop => isShortList
      ? 0.0
      : (maxScrollExtent - pixels).clamp(0.0, double.infinity);
}
