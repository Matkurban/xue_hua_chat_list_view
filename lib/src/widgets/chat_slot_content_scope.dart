import 'package:flutter/widgets.dart';

import '../data/chat_item_slot.dart';
import '../models/chat_item_build_meta.dart';
import '../typedefs/chat_item_widget_builder.dart';

/// 单条消息内容零重建隔离作用域（仅当所属 `ChatItemSlot.contentRevisionNotifier` 变化时调用 `itemBuilder`）。
///
/// Per-slot content isolation scope invoking [itemBuilder] exclusively when the
/// bound [ChatItemSlot.contentRevisionNotifier] increments, guaranteeing zero
/// sibling rebuilds across structural or single-item mutations.
class ChatSlotContentScope<T> extends StatefulWidget {
  /// 创建单项内容重建隔离作用域实例。
  ///
  /// Creates a [ChatSlotContentScope] widget.
  ///
  /// 参数说明 / Parameters:
  /// - [key]：组件标识键 / Optional widget key.
  /// - [slot]：当前绑定的单条消息响应式插槽 / Bound reactive message slot.
  /// - [itemBuilder]：业务消息条目组件构建器 / Domain item widget builder.
  /// - [indexResolver]：按插槽 ID 实时查询 `O(1)` 时序下标的函数 /
  ///   Resolver querying current `O(1)` chronological index for [slot].
  const ChatSlotContentScope({
    super.key,
    required this.slot,
    required this.itemBuilder,
    required this.indexResolver,
  });

  /// 当前隔离作用域绑定的消息响应式插槽。
  ///
  /// Reactive message slot exclusively observed by this scope.
  final ChatItemSlot<T> slot;

  /// 外部传入的单条业务消息组件构建器。
  ///
  /// External builder constructing the domain item widget.
  final ChatItemWidgetBuilder<T> itemBuilder;

  /// 按 `slot.id` `O(1)` 查询当前时序索引的函数。
  ///
  /// `O(1)` chronological index resolver for `ChatItemBuildMeta.index`.
  final int Function(String slotId) indexResolver;

  /// 创建隔离作用域状态实例。
  ///
  /// Creates the mutable [State] for [ChatSlotContentScope].
  ///
  /// 返回值 / Returns:
  /// - `State<ChatSlotContentScope<T>>`：状态管理实例 / State object.
  @override
  State<ChatSlotContentScope<T>> createState() =>
      _ChatSlotContentScopeState<T>();
}

/// `ChatSlotContentScope` 的状态类（缓存子树引用，彻底阻断父级结构刷新向业务气泡传导）。
///
/// State class caching the built item widget subtree so parent sliver structural
/// updates never re-invoke [ChatSlotContentScope.itemBuilder].
class _ChatSlotContentScopeState<T> extends State<ChatSlotContentScope<T>> {
  Widget? _cachedSubtree;
  int _builtRevision = -1;

  /// 订阅所属插槽的独立内容修订通知器。
  ///
  /// Subscribes strictly to the bound slot's [ChatItemSlot.contentRevisionNotifier].
  @override
  void initState() {
    super.initState();
    widget.slot.contentRevisionNotifier.addListener(_onSlotContentRevised);
  }

  /// 仅当绑定插槽实例或构建器引用本身发生变化时才使缓存失效。
  ///
  /// Invalidates cached subtree only if [slot] or [itemBuilder] reference changed.
  ///
  /// 参数说明 / Parameters:
  /// - [oldWidget]：更新前的旧作用域配置 / Previous widget configuration.
  @override
  void didUpdateWidget(ChatSlotContentScope<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.slot != widget.slot) {
      oldWidget.slot.contentRevisionNotifier.removeListener(
        _onSlotContentRevised,
      );
      widget.slot.contentRevisionNotifier.addListener(_onSlotContentRevised);
      _cachedSubtree = null;
    }
  }

  /// 解除对插槽内容修订通知器的订阅。
  ///
  /// Unsubscribes from the slot's content revision notifier.
  @override
  void dispose() {
    widget.slot.contentRevisionNotifier.removeListener(_onSlotContentRevised);
    super.dispose();
  }

  /// 当且仅当当前单条插槽业务数据或元信息修订号递增时标记局部重建。
  ///
  /// Invalidates cache and schedules a local rebuild strictly for this slot.
  void _onSlotContentRevised() {
    if (!mounted) return;
    setState(() {
      _cachedSubtree = null;
    });
  }

  /// 返回缓存的业务消息子树，或在首次挂载及内容修订变化时执行 `itemBuilder`。
  ///
  /// Returns the cached item subtree or invokes `itemBuilder` on revision change.
  ///
  /// 参数说明 / Parameters:
  /// - [context]：当前构建上下文 / Active build context.
  ///
  /// 返回值 / Returns:
  /// - `Widget`：隔离保护后的业务消息组件子树 / Isolated item widget subtree.
  @override
  Widget build(BuildContext context) {
    final int currentRev = widget.slot.contentRevisionNotifier.value;
    if (_cachedSubtree != null && _builtRevision == currentRev) {
      return _cachedSubtree!;
    }
    _builtRevision = currentRev;
    final ChatItemBuildMeta meta = ChatItemBuildMeta(
      index: widget.indexResolver(widget.slot.id),
      showTimeDivider: widget.slot.showTimeDividerNotifier.value,
      formattedTime: widget.slot.formattedTime,
      isHighlighted: widget.slot.isHighlighted,
    );
    _cachedSubtree = widget.itemBuilder(context, widget.slot.item, meta);
    return _cachedSubtree!;
  }
}
