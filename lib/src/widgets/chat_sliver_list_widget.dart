import 'package:flutter/widgets.dart';

import '../rendering/render_chat_sliver_list.dart';

/// 桥接 `RenderChatSliverList` 的惰性多子项组件（支撑双侧切片 `O(1)` 映射与可见项几何提取）。
///
/// [SliverMultiBoxAdaptorWidget] bridging `SliverChildDelegate` to
/// [RenderChatSliverList] with `O(1)` slot ID tagging and end-reach tracking.
class ChatSliverListWidget extends SliverMultiBoxAdaptorWidget {
  /// 创建聊天列表单侧 Sliver 组件实例。
  ///
  /// Creates a [ChatSliverListWidget] instance.
  ///
  /// 参数说明 / Parameters:
  /// - [key]：Sliver 唯一键（`Older Sliver` 使用该键作为视口 `center`） /
  ///   Sliver key (`Older Sliver` uses this key as the viewport `center`).
  /// - [delegate]：惰性子项构建代理 / Lazy child builder delegate.
  /// - [slotIdResolver]：按局部下标映射消息唯一 `slotId` 的函数 /
  ///   Resolver mapping local child index to unique `slotId`.
  /// - [childCountResolver]：返回当前切片总条目数的函数 /
  ///   Resolver returning total item count in this sliver slice.
  const ChatSliverListWidget({
    super.key,
    required super.delegate,
    required this.slotIdResolver,
    required this.childCountResolver,
  });

  /// 按局部子项下标解析对应插槽唯一 ID 的映射函数。
  ///
  /// Function mapping a local child index to its unique slot ID.
  final String? Function(int localIndex) slotIdResolver;

  /// 查询当前 Sliver 切片总条目数的函数。
  ///
  /// Function returning total item count in this sliver slice.
  final int Function() childCountResolver;

  /// 创建自定义 `RenderChatSliverList` 渲染对象。
  ///
  /// Creates the underlying [RenderChatSliverList] render object.
  ///
  /// 参数说明 / Parameters:
  /// - [context]：挂载的 `SliverMultiBoxAdaptorElement` 上下文 /
  ///   Build context castable to [SliverMultiBoxAdaptorElement].
  ///
  /// 返回值 / Returns:
  /// - `RenderChatSliverList`：自定义聊天 Sliver 渲染对象 / Custom render sliver.
  @override
  RenderChatSliverList createRenderObject(BuildContext context) {
    final element = context as SliverMultiBoxAdaptorElement;
    return RenderChatSliverList(
      childManager: element,
      slotIdResolver: slotIdResolver,
      childCountResolver: childCountResolver,
    );
  }

  /// 同步最新插槽映射与条目数回调到底层渲染对象。
  ///
  /// Updates [slotIdResolver] and [childCountResolver] on [renderObject].
  ///
  /// 参数说明 / Parameters:
  /// - [context]：当前构建上下文 / Active build context.
  /// - [renderObject]：待更新的 `RenderChatSliverList` / Target render object.
  @override
  void updateRenderObject(
    BuildContext context,
    covariant RenderChatSliverList renderObject,
  ) {
    renderObject
      ..slotIdResolver = slotIdResolver
      ..childCountResolver = childCountResolver;
  }
}
