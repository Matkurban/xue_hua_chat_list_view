import 'package:flutter/foundation.dart';

/// 渲染层单帧精准跳转（`O(1)` 落点对齐）的内部定位请求模型。
///
/// Immutable internal request instructing the viewport render object to align a
/// specific center slot within a single layout pass.
@immutable
class ChatJumpRequest {
  /// 创建单帧精准跳转请求。
  ///
  /// Creates a [ChatJumpRequest] instance.
  ///
  /// 参数说明 / Parameters:
  /// - [slotId]：目标消息插槽的唯一标识 / Unique identifier of the target slot.
  /// - [alignment]：目标在视口主轴内的对齐比例（`0.0` 贴底，`0.5` 居中，`1.0` 贴顶） /
  ///   Target alignment ratio (`0.0` bottom edge, `0.5` center, `1.0` top edge).
  /// - [token]：单调递增请求令牌，用于区分连续发起的相同目标跳转请求 /
  ///   Monotonically increasing request token distinguishing repeated jumps.
  const ChatJumpRequest({
    required this.slotId,
    required this.alignment,
    required this.token,
  });

  /// 目标消息插槽 ID。
  ///
  /// Unique slot identifier of the target item.
  final String slotId;

  /// 目标在视口中的主轴对齐系数（`0.0..1.0`）。
  ///
  /// Viewport main-axis alignment ratio (`0.0..1.0`).
  final double alignment;

  /// 请求唯一递增序号令牌。
  ///
  /// Monotonically increasing sequence token for idempotent consumption.
  final int token;
}
