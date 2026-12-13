import 'package:flutter/widgets.dart';

import '../enums/chat_short_list_gravity.dart';
import '../models/chat_jump_request.dart';
import '../rendering/chat_viewport_behavior_bridge.dart';
import '../rendering/render_chat_viewport.dart';

/// 桥接自定义 `RenderChatViewport` 的双向动态锚点视口组件（零 `shrinkWrap`、同帧视觉保位）。
///
/// [Viewport] subclass instantiating and updating [RenderChatViewport] for
/// zero-`shrinkWrap` short-list gravity, `O(1)` jumps, and anchor retention.
class ChatViewportWidget extends Viewport {
  /// 创建自定义聊天双向动态锚点视口组件实例。
  ///
  /// Creates a [ChatViewportWidget] instance.
  ///
  /// 参数说明 / Parameters:
  /// - [key]：组件标识键 / Optional widget key.
  /// - [axisDirection]：滚动方向（默认 `AxisDirection.up`） / Main scroll axis.
  /// - [crossAxisDirection]：交叉轴方向 / Optional cross-axis direction.
  /// - [anchor]：零偏移锚点系数 / Zero-offset anchor ratio.
  /// - [offset]：滚动偏移驱动源 / Scroll position viewport offset.
  /// - [center]：正向中心 Sliver 的标识键 / Key of the center forward sliver.
  /// - [cachePixels]：双侧预渲染缓存像素跨度 / Pre-layout cache extent in pixels.
  /// - [clipBehavior]：视口边缘裁切行为 / Viewport clip behavior.
  /// - [shortListGravity]：短列表排布引力 / Short-list alignment gravity.
  /// - [behavior]：保位与回调行为桥接对象 / Anchor & metrics behavior bridge.
  /// - [pendingJumpRequest]：待单帧执行的精准跳转请求 / Pending `O(1)` jump request.
  /// - [slivers]：包含 `Newer` 与 `Older` 的子 Sliver 列表 / Child slivers list.
  ChatViewportWidget({
    super.key,
    super.axisDirection = AxisDirection.up,
    super.crossAxisDirection,
    super.anchor = 0.0,
    required super.offset,
    required super.center,
    this.cachePixels = 300.0,
    super.clipBehavior = Clip.hardEdge,
    required this.shortListGravity,
    required this.behavior,
    this.pendingJumpRequest,
    super.slivers,
  }) : super(scrollCacheExtent: ScrollCacheExtent.pixels(cachePixels));

  /// 双侧预渲染缓存像素跨度。
  ///
  /// Offscreen pre-layout cache extent in logical pixels.
  final double cachePixels;

  /// 消息总高度小于视口高度时的原生对齐引力方向。
  ///
  /// Native alignment gravity when total content is shorter than the viewport.
  final ChatShortListGravity shortListGravity;

  /// 同帧视觉锚点保位与几何指标回调桥接对象。
  ///
  /// Bridge supplying anchor retention state and post-layout callbacks.
  final ChatViewportBehaviorBridge behavior;

  /// 待单帧执行的 `O(1)` 精准跳转请求。
  ///
  /// Optional pending single-frame `O(1)` jump request.
  final ChatJumpRequest? pendingJumpRequest;

  /// 创建自定义 `RenderChatViewport` 渲染对象。
  ///
  /// Creates the underlying [RenderChatViewport] render object.
  ///
  /// 参数说明 / Parameters:
  /// - [context]：当前构建上下文 / Active build context.
  ///
  /// 返回值 / Returns:
  /// - `RenderChatViewport`：自定义聊天视口渲染对象 / Custom render viewport.
  @override
  RenderChatViewport createRenderObject(BuildContext context) {
    return RenderChatViewport(
      axisDirection: axisDirection,
      crossAxisDirection:
          crossAxisDirection ??
          Viewport.getDefaultCrossAxisDirection(context, axisDirection),
      anchor: anchor,
      offset: offset,
      cachePixels: cachePixels,
      clipBehavior: clipBehavior,
      shortListGravity: shortListGravity,
      behavior: behavior,
      pendingJumpRequest: pendingJumpRequest,
    );
  }

  /// 将最新视口引力、缓存跨度与单帧跳转请求同步至 `RenderChatViewport`。
  ///
  /// Synchronizes updated properties onto the mounted [RenderChatViewport].
  ///
  /// 参数说明 / Parameters:
  /// - [context]：当前构建上下文 / Active build context.
  /// - [renderObject]：待更新的 `RenderChatViewport` / Target render viewport.
  @override
  void updateRenderObject(
    BuildContext context,
    covariant RenderChatViewport renderObject,
  ) {
    renderObject
      ..axisDirection = axisDirection
      ..crossAxisDirection =
          crossAxisDirection ??
          Viewport.getDefaultCrossAxisDirection(context, axisDirection)
      ..anchor = anchor
      ..offset = offset
      ..cachePixels = cachePixels
      ..clipBehavior = clipBehavior
      ..shortListGravity = shortListGravity
      ..behavior = behavior
      ..pendingJumpRequest = pendingJumpRequest;
  }
}
