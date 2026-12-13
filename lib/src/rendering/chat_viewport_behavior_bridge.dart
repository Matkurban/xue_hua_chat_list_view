import 'package:flutter/foundation.dart';

import 'chat_anchor_retainer.dart';
import 'chat_viewport_layout_metrics.dart';

/// 桥接控制器与 `RenderChatViewport` 之间的实时保位配置、平滑贴底门控与几何回调对象。
///
/// Mutable bridge carrying anchor retention state, auto-scroll flags, and
/// post-layout metrics callbacks between the controller and `RenderChatViewport`.
class ChatViewportBehaviorBridge {
  /// 创建视口行为桥接配置实例。
  ///
  /// Creates a [ChatViewportBehaviorBridge] instance.
  ///
  /// 参数说明 / Parameters:
  /// - [anchorRetainer]：同帧视觉锚点保位计算器 / Visual anchor retainer.
  /// - [nearBottomThreshold]：近底判定像素阈值 / Near-bottom pixel threshold.
  /// - [compensateViewportShrink]：视口收缩同帧补偿开关 / Shrink compensation flag.
  /// - [followBottomGrowth]：近底流式增高跟随开关 / Bottom growth follow flag.
  /// - [deferBottomSnap]：是否暂缓瞬时贴底以交由动画滚动 / Defer bottom snap flag.
  /// - [onLayoutMetrics]：布局收敛完成后的几何指标回调 / Post-layout metrics callback.
  ChatViewportBehaviorBridge({
    required this.anchorRetainer,
    this.nearBottomThreshold = 50.0,
    this.compensateViewportShrink = true,
    this.followBottomGrowth = true,
    this.deferBottomSnap = false,
    this.onLayoutMetrics,
  });

  /// 同帧视觉锚点保位计算器。
  ///
  /// Visual anchor retainer tracking reading references across layout frames.
  final ChatAnchorRetainer anchorRetainer;

  /// 近底判定像素距离阈值。
  ///
  /// Pixel distance threshold from bottom considered near-bottom.
  double nearBottomThreshold;

  /// 软键盘或底部面板弹起收缩视口时是否同帧补偿滚动偏移。
  ///
  /// Whether same-frame scroll offset compensation is active on viewport shrink.
  bool compensateViewportShrink;

  /// 近底态下底部最新消息持续增高时是否自动保持贴底跟随。
  ///
  /// Whether bottom-most item height growth automatically stays pinned.
  bool followBottomGrowth;

  /// 本帧是否暂缓瞬时贴底修正以便平滑动画接管滚动。
  ///
  /// Whether instant bottom snapping is temporarily deferred for smooth scroll.
  bool deferBottomSnap;

  /// 每次布局收敛完成后的视口几何快照上报回调。
  ///
  /// Callback invoked after each converged layout with viewport metrics.
  ValueChanged<ChatViewportLayoutMetrics>? onLayoutMetrics;
}
