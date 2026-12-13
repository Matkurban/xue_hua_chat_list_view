import 'package:flutter/foundation.dart';

/// 视口内单条可见消息在当前帧的精确几何布局指标。
///
/// Precise geometric layout metrics for a single visible chat item within the
/// viewport during the current frame.
@immutable
class ChatVisibleItemMetric {
  /// 创建可见消息条目的几何指标快照。
  ///
  /// Creates a [ChatVisibleItemMetric] geometric snapshot.
  ///
  /// 参数说明 / Parameters:
  /// - [id]：消息条目的唯一标识 / Unique business identifier of the item.
  /// - [visibleFraction]：在视口主轴内的可见面积比例（范围 `0.0..1.0`） /
  ///   Visible main-axis fraction within the viewport (`0.0..1.0`).
  /// - [leadingEdge]：条目上边缘（历史侧边缘）相对视口顶部原点的像素偏移 /
  ///   Top/leading pixel coordinate relative to the viewport top edge (`0.0`).
  /// - [trailingEdge]：条目下边缘（最新侧边缘）相对视口顶部原点的像素偏移 /
  ///   Bottom/trailing pixel coordinate relative to the viewport top edge.
  const ChatVisibleItemMetric({
    required this.id,
    required this.visibleFraction,
    required this.leadingEdge,
    required this.trailingEdge,
  });

  /// 消息条目的唯一标识。
  ///
  /// Unique business identifier of the visible item.
  final String id;

  /// 条目当前暴露在视口内的主轴可见比例（`0.0` 到 `1.0`）。
  ///
  /// Ratio of the item's main-axis extent currently visible (`0.0` to `1.0`).
  final double visibleFraction;

  /// 条目顶部相对视口顶边（`0.0`）的像素偏移坐标。
  ///
  /// Pixel offset of the item's top edge relative to the viewport top (`0.0`).
  final double leadingEdge;

  /// 条目底部相对视口顶边（`0.0`）的像素偏移坐标。
  ///
  /// Pixel offset of the item's bottom edge relative to the viewport top (`0.0`).
  final double trailingEdge;

  /// 条目的完整主轴测量像素高度（或宽度）。
  ///
  /// Total measured main-axis pixel extent of this item.
  double get itemExtent => trailingEdge - leadingEdge;

  /// 判断两个可见项几何指标是否在值语义上相等。
  ///
  /// Checks value equality between two [ChatVisibleItemMetric] instances.
  ///
  /// 参数说明 / Parameters:
  /// - [other]：待对比对象 / The other object to compare against.
  ///
  /// 返回值 / Returns:
  /// - `bool`：字段一致时返回 `true` / `true` when all metrics match.
  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is ChatVisibleItemMetric &&
        other.id == id &&
        other.visibleFraction == visibleFraction &&
        other.leadingEdge == leadingEdge &&
        other.trailingEdge == trailingEdge;
  }

  /// 可见项几何指标对象的哈希码。
  ///
  /// Hash code derived from ID, visible fraction, and edge coordinates.
  @override
  int get hashCode =>
      Object.hash(id, visibleFraction, leadingEdge, trailingEdge);
}
