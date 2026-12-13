import 'dart:math' as math;

import 'package:flutter/rendering.dart';

import '../models/chat_visible_item_metric.dart';
import '../models/chat_visual_anchor.dart';
import 'chat_sliver_child_parent_data.dart';

/// 自定义聊天消息列表 `RenderSliverList`（支持插槽 ID 注入、边界触达判定与零遍历可视项采集）。
///
/// Custom [RenderSliverList] supporting slot ID tagging, exact boundary reach
/// detection, `O(visible)` target measurement, and visibility metric extraction.
class RenderChatSliverList extends RenderSliverList {
  /// 创建聊天列表渲染 Sliver 实例。
  ///
  /// Creates a [RenderChatSliverList] instance.
  ///
  /// 参数说明 / Parameters:
  /// - [childManager]：子项惰性构建与回收管理器 / Sliver box child manager.
  /// - [slotIdResolver]：按局部下标映射消息唯一 `slotId` 的函数 /
  ///   Resolver mapping local child index to unique `slotId`.
  /// - [childCountResolver]：查询当前切片总条目数的函数 /
  ///   Resolver returning total item count in this sliver slice.
  RenderChatSliverList({
    required super.childManager,
    this.slotIdResolver,
    this.childCountResolver,
  });

  /// 按局部索引解析插槽唯一 ID 的映射回调。
  ///
  /// Callback resolving a local child index to its unique slot ID.
  String? Function(int localIndex)? slotIdResolver;

  /// 查询当前 Sliver 切片总条目数的回调。
  ///
  /// Callback returning the total item count of this sliver slice.
  int Function()? childCountResolver;

  bool _didReachEnd = true;

  /// 本次布局中该 Sliver 是否已真实测量到切片末尾最后一条消息。
  ///
  /// Whether all items up to the end of this slice were laid out in this pass.
  bool get didReachEnd => _didReachEnd;

  /// 为挂载的子 `RenderBox` 安装携带 `slotId` 与高度快照的 `ChatSliverChildParentData`。
  ///
  /// Installs [ChatSliverChildParentData] on each adopted box [child].
  ///
  /// 参数说明 / Parameters:
  /// - [child]：待初始化父数据的子渲染节点 / Child render object to configure.
  @override
  void setupParentData(RenderObject child) {
    if (child.parentData is! ChatSliverChildParentData) {
      child.parentData = ChatSliverChildParentData();
    }
  }

  /// 执行标准惰性布局并同步记录所有在场子项的 `slotId`、尺寸快照与边界触达标志。
  ///
  /// Performs lazy sliver layout and records `slotId`, measured extents, and
  /// slice end-reach status across mounted children.
  @override
  void performLayout() {
    super.performLayout();
    final int totalCount = childCountResolver?.call() ?? 0;
    if (firstChild == null || totalCount == 0) {
      _didReachEnd = totalCount == 0;
      return;
    }
    RenderBox? child = firstChild;
    var maxIndex = -1;
    while (child != null) {
      final pd = child.parentData! as ChatSliverChildParentData;
      final int idx = indexOf(child);
      if (idx > maxIndex) {
        maxIndex = idx;
      }
      pd.slotId = slotIdResolver?.call(idx);
      pd.previousExtent = pd.measuredExtent;
      if (child.hasSize) {
        pd.measuredExtent = paintExtentOf(child);
      }
      child = childAfter(child);
    }
    _didReachEnd = maxIndex >= totalCount - 1;
  }

  /// 在已挂载子项中按 `slotId` `O(visible)` 查找并返回其真实测量主轴尺寸。
  ///
  /// Finds a mounted child by [slotId] in `O(visible)` time and returns its
  /// measured main-axis extent, or `null` if not currently mounted.
  ///
  /// 参数说明 / Parameters:
  /// - [slotId]：目标消息插槽唯一 ID / Unique identifier of the target slot.
  ///
  /// 返回值 / Returns:
  /// - `double?`：主轴真实像素高度，未挂载时为 `null` / Measured extent or `null`.
  double? findMeasuredExtentBySlotId(String slotId) {
    RenderBox? child = firstChild;
    while (child != null) {
      final pd = child.parentData! as ChatSliverChildParentData;
      if (pd.slotId == slotId && pd.measuredExtent != null) {
        return pd.measuredExtent;
      }
      child = childAfter(child);
    }
    return null;
  }

  /// 提取当前在视口 `[0, viewportExtent]` 内可见的所有子项几何指标与视觉保位锚点。
  ///
  /// Extracts [ChatVisibleItemMetric]s and [ChatVisualAnchor]s for all mounted
  /// children intersecting `[0, viewportExtent]` with zero extra tree walks.
  ///
  /// 参数说明 / Parameters:
  /// - [viewportExtent]：视口主轴总高度 / Viewport main-axis pixel height.
  /// - [sliverPaintOffset]：当前 Sliver 在视口内的最终绘制起点偏移 /
  ///   Final paint offset of this sliver inside the viewport.
  /// - [outMetrics]：输出可见指标接收列表 / Output list for visibility metrics.
  /// - [outAnchors]：输出视觉锚点接收列表 / Output list for visual anchors.
  void collectVisibleItems({
    required double viewportExtent,
    required Offset sliverPaintOffset,
    required List<ChatVisibleItemMetric> outMetrics,
    required List<ChatVisualAnchor> outAnchors,
  }) {
    final SliverGeometry? geo = geometry;
    if (firstChild == null || geo == null || geo.paintExtent <= 0.0) {
      return;
    }
    final AxisDirection effectiveDir = applyGrowthDirectionToAxisDirection(
      constraints.axisDirection,
      constraints.growthDirection,
    );

    RenderBox? child = firstChild;
    while (child != null) {
      final pd = child.parentData! as ChatSliverChildParentData;
      final double? measured = pd.measuredExtent;
      if (paintsChild(child) && measured != null && pd.slotId != null) {
        final double extent = measured;
        final double delta = childMainAxisPosition(child);
        final double top = switch (effectiveDir) {
          AxisDirection.up || AxisDirection.left =>
            (effectiveDir == AxisDirection.up
                    ? sliverPaintOffset.dy
                    : sliverPaintOffset.dx) +
                geo.paintExtent -
                delta -
                extent,
          AxisDirection.down || AxisDirection.right =>
            (effectiveDir == AxisDirection.down
                    ? sliverPaintOffset.dy
                    : sliverPaintOffset.dx) +
                delta,
        };
        final double bottom = top + extent;
        if (bottom > 0.0 && top < viewportExtent && extent > 0.0) {
          final double visTop = math.max(0.0, top);
          final double visBottom = math.min(viewportExtent, bottom);
          final double fraction = ((visBottom - visTop) / extent).clamp(
            0.0,
            1.0,
          );
          if (fraction > 0.0) {
            outMetrics.add(
              ChatVisibleItemMetric(
                id: pd.slotId!,
                visibleFraction: fraction,
                leadingEdge: top,
                trailingEdge: bottom,
              ),
            );
            outAnchors.add(
              ChatVisualAnchor(
                anchorId: pd.slotId!,
                viewportRelativeOffset: top,
                itemExtent: extent,
              ),
            );
          }
        }
      }
      child = childAfter(child);
    }
  }
}
