import 'package:flutter/rendering.dart';

/// 扩展 `SliverMultiBoxAdaptorParentData`，为每个子项携带 `slotId` 与前帧/当帧尺寸快照。
///
/// Extended [SliverMultiBoxAdaptorParentData] attaching each box child's
/// [slotId] alongside previous and current measured main-axis extents.
class ChatSliverChildParentData extends SliverMultiBoxAdaptorParentData {
  /// 创建聊天列表子项布局父数据实例。
  ///
  /// Creates a [ChatSliverChildParentData] instance.
  ChatSliverChildParentData();

  /// 当前 `RenderBox` 绑定的消息插槽唯一标识。
  ///
  /// Unique slot identifier associated with this child [RenderBox].
  String? slotId;

  /// 上一次布局周期记录的主轴像素尺寸（用于检测图片异步撑开或撤回变矮）。
  ///
  /// Main-axis extent measured in the previous layout pass for mutation tracking.
  double? previousExtent;

  /// 本次布局周期最新测量得到的主轴像素尺寸。
  ///
  /// Latest main-axis extent measured in the current layout pass.
  double? measuredExtent;

  /// 输出包含 `slotId` 与尺寸快照的调试描述字符串。
  ///
  /// Formats debug diagnostics including [slotId] and [measuredExtent].
  ///
  /// 返回值 / Returns:
  /// - `String`：调试用父数据字符串 / Diagnostic string representation.
  @override
  String toString() =>
      'slotId=$slotId; extent=$measuredExtent; ${super.toString()}';
}
