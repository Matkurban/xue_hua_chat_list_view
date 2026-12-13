import 'dart:math' as math;

import 'package:flutter/rendering.dart';

import '../models/chat_jump_request.dart';
import '../models/chat_visible_item_metric.dart';
import '../models/chat_visual_anchor.dart';
import 'chat_viewport_behavior_bridge.dart';
import 'chat_viewport_layout_metrics.dart';
import 'render_chat_sliver_list.dart';

/// 协助 `RenderChatViewport` 处理短列表顶部引力绘制偏移与全视口可见项汇总的布局辅助器。
///
/// Internal layout helper assisting `RenderChatViewport` with short-list
/// top-gravity paint shifts, end-reach checks, and visible item collection.
abstract final class ChatViewportLayoutHelper {
  /// 检查视口内挂载的所有 `RenderChatSliverList` 是否均已真实触达各自切片末尾。
  ///
  /// Checks whether every child [RenderChatSliverList] in the viewport has laid
  /// out through its final child index.
  ///
  /// 参数说明 / Parameters:
  /// - [firstSliver]：视口的首个子 Sliver / First child sliver of the viewport.
  /// - [nextSliver]：遍历下一个兄弟 Sliver 的函数 / Sibling traversal callback.
  ///
  /// 返回值 / Returns:
  /// - `bool`：全部子 Sliver 均触达末尾时返回 `true` / `true` when all reached end.
  static bool allSliversReachedEnd(
    RenderSliver? firstSliver,
    RenderSliver? Function(RenderSliver) nextSliver,
  ) {
    RenderSliver? child = firstSliver;
    while (child != null) {
      if (child is RenderChatSliverList && !child.didReachEnd) {
        return false;
      }
      child = nextSliver(child);
    }
    return true;
  }

  /// 在短列表 `ChatShortListGravity.top` 模式下将所有子 Sliver 绘制起点向顶部平移 `gap`。
  ///
  /// Shifts all child slivers' physical paint offsets toward the top/leading
  /// edge by [gap] for zero-`shrinkWrap` top-gravity short lists.
  ///
  /// 参数说明 / Parameters:
  /// - [axis]：视口主轴方向 / Viewport main axis.
  /// - [gap]：视口高度减去总内容高度的空白差值 / Unused viewport main-axis space.
  /// - [firstSliver]：视口首个子 Sliver / First child sliver.
  /// - [nextSliver]：遍历下一个兄弟 Sliver 的函数 / Sibling traversal callback.
  static void shiftSliversToTop({
    required Axis axis,
    required double gap,
    required RenderSliver? firstSliver,
    required RenderSliver? Function(RenderSliver) nextSliver,
  }) {
    if (gap <= 0.0) {
      return;
    }
    RenderSliver? child = firstSliver;
    while (child != null) {
      final pd = child.parentData! as SliverPhysicalParentData;
      pd.paintOffset = switch (axis) {
        Axis.vertical => Offset(pd.paintOffset.dx, pd.paintOffset.dy - gap),
        Axis.horizontal => Offset(pd.paintOffset.dx - gap, pd.paintOffset.dy),
      };
      child = nextSliver(child);
    }
  }

  /// 汇总视口内所有子 `RenderChatSliverList` 的可见消息指标并按自顶向下排序。
  ///
  /// Collects visible item metrics and visual anchors across all child slivers
  /// and sorts them from the viewport top edge (`0.0`) downward.
  ///
  /// 参数说明 / Parameters:
  /// - [viewportExtent]：视口主轴总尺寸 / Viewport main-axis extent.
  /// - [firstSliver]：视口首个子 Sliver / First child sliver.
  /// - [nextSliver]：遍历下一个兄弟 Sliver 的函数 / Sibling traversal callback.
  /// - [outMetrics]：输出可见指标列表 / Output visible metrics list.
  /// - [outAnchors]：输出视觉锚点列表 / Output visual anchors list.
  static void collectAllVisible({
    required double viewportExtent,
    required RenderSliver? firstSliver,
    required RenderSliver? Function(RenderSliver) nextSliver,
    required List<ChatVisibleItemMetric> outMetrics,
    required List<ChatVisualAnchor> outAnchors,
  }) {
    RenderSliver? child = firstSliver;
    while (child != null) {
      if (child is RenderChatSliverList) {
        final pd = child.parentData! as SliverPhysicalParentData;
        child.collectVisibleItems(
          viewportExtent: viewportExtent,
          sliverPaintOffset: pd.paintOffset,
          outMetrics: outMetrics,
          outAnchors: outAnchors,
        );
      }
      child = nextSliver(child);
    }
    outMetrics.sort(
      (ChatVisibleItemMetric a, ChatVisibleItemMetric b) =>
          a.leadingEdge.compareTo(b.leadingEdge),
    );
    outAnchors.sort(
      (ChatVisualAnchor a, ChatVisualAnchor b) =>
          a.viewportRelativeOffset.compareTo(b.viewportRelativeOffset),
    );
  }

  /// 根据 `center` 锚点实测高度与目标对齐系数计算单帧跳转落点滚动偏移。
  ///
  /// Computes the clamped target scroll offset for a single-frame [jump].
  ///
  /// 参数说明 / Parameters:
  /// - [center]：当前中心锚点 Sliver / Center anchor sliver.
  /// - [jump]：单帧跳转请求 / Pending jump request.
  /// - [mainExtent]：视口主轴尺寸 / Viewport main-axis extent.
  /// - [anchor]：视口锚点比例 / Viewport anchor ratio.
  /// - [minExtent]：底部最小滚动边界 / Clamped minimum scroll extent.
  /// - [maxExtent]：顶部最大滚动边界 / Clamped maximum scroll extent.
  ///
  /// 返回值 / Returns:
  /// - `double`：经过首尾无死区夹紧的目标滚动像素值 / Clamped target scroll offset.
  static double computeJumpOffset({
    required RenderSliver center,
    required ChatJumpRequest jump,
    required double mainExtent,
    required double anchor,
    required double minExtent,
    required double maxExtent,
  }) {
    final double h = (center is RenderChatSliverList)
        ? (center.findMeasuredExtentBySlotId(jump.slotId) ?? 0.0)
        : 0.0;
    final double free = math.max(0.0, mainExtent - h);
    return (mainExtent * anchor - free * jump.alignment).clamp(
      minExtent,
      maxExtent,
    );
  }

  /// 提交当帧收敛后的视觉保位快照并向外广播几何度量结果。
  ///
  /// Commits converged frame anchors and emits [ChatViewportLayoutMetrics].
  ///
  /// 参数说明 / Parameters:
  /// - [behavior]：视口行为桥接对象 / Viewport behavior bridge.
  /// - [pixels]：收敛后的滚动偏移 / Converged scroll offset.
  /// - [minExtent]：底部最小滚动边界 / Minimum scroll extent.
  /// - [maxExtent]：顶部最大滚动边界 / Maximum scroll extent.
  /// - [mainExtent]：视口主轴尺寸 / Viewport main-axis extent.
  /// - [isShortList]：是否为短列表 / Whether content fits in one screen.
  /// - [metrics]：可见项几何指标列表 / Visible item metrics.
  /// - [anchors]：可见项视觉保位锚点列表 / Visible visual anchors.
  static void commitAndNotify({
    required ChatViewportBehaviorBridge behavior,
    required double pixels,
    required double minExtent,
    required double maxExtent,
    required double mainExtent,
    required bool isShortList,
    required List<ChatVisibleItemMetric> metrics,
    required List<ChatVisualAnchor> anchors,
  }) {
    behavior.anchorRetainer.commitFrameSnapshot(
      pixels: pixels,
      effectiveMin: minExtent,
      viewportExtent: mainExtent,
      nearBottomThreshold: behavior.nearBottomThreshold,
      isShortList: isShortList,
      anchors: anchors,
    );
    behavior.onLayoutMetrics?.call(
      ChatViewportLayoutMetrics(
        pixels: pixels,
        minScrollExtent: minExtent,
        maxScrollExtent: maxExtent,
        viewportDimension: mainExtent,
        isShortList: isShortList,
        visibleMetrics: metrics,
      ),
    );
  }
}
