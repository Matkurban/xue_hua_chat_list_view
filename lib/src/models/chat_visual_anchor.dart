import 'package:flutter/foundation.dart';

/// 渲染层用于在布局突变时锁定屏幕像素位置的视觉参考锚点快照。
///
/// Visual reference anchor snapshot used by the rendering layer to retain exact
/// screen pixel position across layout mutations.
@immutable
class ChatVisualAnchor {
  /// 创建渲染层视觉参考锚点快照。
  ///
  /// Creates a [ChatVisualAnchor] snapshot.
  ///
  /// 参数说明 / Parameters:
  /// - [anchorId]：作为视觉保位基准的消息插槽唯一标识 /
  ///   Unique slot identifier of the reference anchor item.
  /// - [viewportRelativeOffset]：锚点上边缘相对视口顶边（`0.0`）的像素偏移 /
  ///   Pixel distance from the viewport top edge (`0.0`) to the anchor's top.
  /// - [itemExtent]：捕获快照时锚点项的主轴像素尺寸 /
  ///   Measured main-axis pixel extent of the anchor item when captured.
  const ChatVisualAnchor({
    required this.anchorId,
    required this.viewportRelativeOffset,
    required this.itemExtent,
  });

  /// 基准消息条目的唯一插槽标识。
  ///
  /// Unique slot identifier of the pinned visual reference item.
  final String anchorId;

  /// 锚点项顶边相对视口顶边（`0.0`）的屏幕像素偏移坐标。
  ///
  /// Leading/top pixel coordinate relative to the viewport top edge (`0.0`).
  final double viewportRelativeOffset;

  /// 捕获锚点时该条目的主轴真实测量像素高度（或宽度）。
  ///
  /// Measured main-axis pixel extent of the item at capture time.
  final double itemExtent;
}
