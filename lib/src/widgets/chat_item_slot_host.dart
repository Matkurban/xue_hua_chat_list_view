import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import '../config/chat_item_animation_config.dart';
import '../data/chat_item_slot.dart';
import '../typedefs/chat_highlight_builder.dart';
import '../typedefs/chat_item_transition_builder.dart';
import '../typedefs/chat_item_widget_builder.dart';
import '../typedefs/chat_time_divider_builder.dart';
import 'chat_auto_time_divider.dart';
import 'chat_slot_content_scope.dart';
import 'chat_slot_highlight_wrapper.dart';

/// 单条消息隔离渲染宿主（独立驱动入场、高度折叠退场、原地变形、落点高亮与自动时间分隔条）。
///
/// Isolated per-item host managing entry slide/fade, collapse removal, in-place
/// size morphing, landing highlight pulses, and inline time dividers.
class ChatItemSlotHost<T> extends StatefulWidget {
  /// 创建单条消息隔离宿主组件实例。
  ///
  /// Creates a [ChatItemSlotHost] widget.
  ///
  /// 参数说明 / Parameters:
  /// - [key]：绑定 `slot.id` 的稳定键值 / Stable key bound to `slot.id`.
  /// - [slot]：所属单条消息响应式插槽 / Associated reactive message slot.
  /// - [itemBuilder]：业务消息组件构建器 / Domain item widget builder.
  /// - [indexResolver]：`O(1)` 时序下标查询器 / `O(1)` index resolver.
  /// - [animationConfig]：条目动画配置 / Item animation configuration.
  /// - [onRemovalComplete]：折叠退场完成物理销毁回调 / Removal finalize callback.
  /// - [highlightBuilder]：可选自定义高亮构建器 / Custom highlight builder.
  /// - [insertTransitionBuilder]：可选自定义入场构建器 / Custom entry builder.
  /// - [removeTransitionBuilder]：可选自定义退场构建器 / Custom removal builder.
  /// - [timeDividerBuilder]：可选自定义时间分隔构建器 / Custom divider builder.
  const ChatItemSlotHost({
    super.key,
    required this.slot,
    required this.itemBuilder,
    required this.indexResolver,
    required this.animationConfig,
    required this.onRemovalComplete,
    this.highlightBuilder,
    this.insertTransitionBuilder,
    this.removeTransitionBuilder,
    this.timeDividerBuilder,
  });

  /// 当前宿主绑定的单条响应式插槽 / Reactive slot hosted by this widget.
  final ChatItemSlot<T> slot;

  /// 业务消息组件构建器 / Builder constructing the domain item widget.
  final ChatItemWidgetBuilder<T> itemBuilder;

  /// 按 `slot.id` 查询时序索引的函数 / `O(1)` chronological index resolver.
  final int Function(String slotId) indexResolver;

  /// 入场、退场与原地变形动画配置 / Item transition timing configuration.
  final ChatItemAnimationConfig animationConfig;

  /// 折叠退场完成后物理销毁插槽的回调 / Callback finalizing slot removal.
  final ValueChanged<String> onRemovalComplete;

  /// 可选自定义落点高亮构建器 / Optional custom landing highlight builder.
  final ChatHighlightBuilder? highlightBuilder;

  /// 可选自定义入场过渡构建器 / Optional custom entry transition builder.
  final ChatItemTransitionBuilder? insertTransitionBuilder;

  /// 可选自定义退场过渡构建器 / Optional custom removal transition builder.
  final ChatItemTransitionBuilder? removeTransitionBuilder;

  /// 可选自定义时间分隔条构建器 / Optional custom inline time divider builder.
  final ChatTimeDividerBuilder? timeDividerBuilder;

  /// 创建宿主内部动画状态对象。
  ///
  /// Creates the mutable [State] for [ChatItemSlotHost].
  ///
  /// 返回值 / Returns:
  /// - `State<ChatItemSlotHost<T>>`：宿主状态实例 / Host state object.
  @override
  State<ChatItemSlotHost<T>> createState() => _ChatItemSlotHostState<T>();
}

/// `ChatItemSlotHost` 的状态类（隔离管理入场与折叠退场双控制器，零外部连带重建）。
///
/// State class driving isolated entry and collapse-exit controllers per slot.
class _ChatItemSlotHostState<T> extends State<ChatItemSlotHost<T>>
    with TickerProviderStateMixin {
  late final AnimationController _entryCtrl;
  late final AnimationController _exitCtrl;
  late Animation<double> _entryCurved;
  late Animation<double> _exitCurved;

  /// 初始化插槽在屏挂载标志并按需触发单次入场动画。
  ///
  /// Marks slot as mounted and triggers one-shot entry animation if flagged.
  @override
  void initState() {
    super.initState();
    widget.slot.isMounted = true;
    final bool playEntry =
        widget.slot.consumeEntryAnimationFlag() &&
        widget.animationConfig.enableInsertAnimation;
    _entryCtrl = AnimationController(
      vsync: this,
      duration: widget.animationConfig.insertDuration,
      value: playEntry ? 0.0 : 1.0,
    );
    _exitCtrl = AnimationController(
      vsync: this,
      duration: widget.animationConfig.removeDuration,
      value: 1.0,
    );
    _bindCurves();
    widget.slot.isRemovingNotifier.addListener(_onRemovingChanged);
    if (playEntry) _entryCtrl.forward();
    if (widget.slot.isRemovingNotifier.value) _startCollapse();
    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (mounted && !widget.slot.isDisposed) {
        widget.slot.allowMorphTransition = true;
      }
    });
  }

  /// 更新动画配置或重新绑定插槽退场监听器。
  ///
  /// Updates animation durations/curves and rebinds removal listeners.
  ///
  /// 参数说明 / Parameters:
  /// - [oldWidget]：更新前的旧宿主配置 / Previous host widget configuration.
  @override
  void didUpdateWidget(ChatItemSlotHost<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.slot != widget.slot) {
      oldWidget.slot.isMounted = false;
      oldWidget.slot.isRemovingNotifier.removeListener(_onRemovingChanged);
      widget.slot.isMounted = true;
      widget.slot.isRemovingNotifier.addListener(_onRemovingChanged);
    }
    _entryCtrl.duration = widget.animationConfig.insertDuration;
    _exitCtrl.duration = widget.animationConfig.removeDuration;
    _bindCurves();
  }

  /// 复位插槽挂载标记并释放本地动画控制器。
  ///
  /// Clears slot mount flag and disposes local [AnimationController]s.
  @override
  void dispose() {
    widget.slot.isMounted = false;
    if (!widget.slot.isDisposed) {
      widget.slot.isRemovingNotifier.removeListener(_onRemovingChanged);
    }
    _entryCtrl.dispose();
    _exitCtrl.dispose();
    super.dispose();
  }

  /// 绑定入场与折叠退场动画曲线。
  ///
  /// Configures curved animations for entry and exit controllers.
  void _bindCurves() {
    _entryCurved = CurvedAnimation(
      parent: _entryCtrl,
      curve: widget.animationConfig.insertCurve,
    );
    _exitCurved = CurvedAnimation(
      parent: _exitCtrl,
      curve: widget.animationConfig.removeCurve,
    );
  }

  /// 监听到删除信号时启动高度折叠与渐隐退场动画。
  ///
  /// Starts height-collapse exit animation when slot enters removing state.
  void _onRemovingChanged() {
    if (mounted && widget.slot.isRemovingNotifier.value) _startCollapse();
  }

  /// 反向运行退场动画并在完成后通知控制器物理移除插槽。
  ///
  /// Reverses [_exitCtrl] and invokes [ChatItemSlotHost.onRemovalComplete].
  void _startCollapse() {
    if (_exitCtrl.status == AnimationStatus.reverse ||
        _exitCtrl.status == AnimationStatus.dismissed) {
      return;
    }
    _exitCtrl.reverse().whenComplete(() {
      if (mounted && !widget.slot.isDisposed) {
        widget.onRemovalComplete(widget.slot.id);
      }
    });
  }

  /// 构建包含重绘边界、时间分隔条、原地变形、高亮遮罩及入退场过渡的完整插槽宿主树。
  ///
  /// Builds the isolated repaint, morphing, highlight, and transition subtree.
  ///
  /// 参数说明 / Parameters:
  /// - [context]：构建上下文 / Active build context.
  ///
  /// 返回值 / Returns:
  /// - `Widget`：隔离封装后的消息宿主节点 / Isolated slot host widget.
  @override
  Widget build(BuildContext context) {
    final Widget highlightedContent = ChatSlotHighlightWrapper(
      highlightListenable: widget.slot.highlightNotifier,
      highlightBuilder: widget.highlightBuilder,
      child: ChatSlotContentScope<T>(
        slot: widget.slot,
        itemBuilder: widget.itemBuilder,
        indexResolver: widget.indexResolver,
      ),
    );

    final Widget withTimeDivider = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        ValueListenableBuilder<bool>(
          valueListenable: widget.slot.showTimeDividerNotifier,
          builder: (BuildContext ctx, bool show, _) {
            if (!show) return const SizedBox.shrink();
            final DateTime? ts = widget.slot.timestamp;
            if (widget.timeDividerBuilder != null && ts != null) {
              return widget.timeDividerBuilder!(ctx, ts);
            }
            final String? label = widget.slot.formattedTime;
            return label == null
                ? const SizedBox.shrink()
                : ChatAutoTimeDivider(label: label);
          },
        ),
        AnimatedSize(
          duration:
              (widget.animationConfig.enableMorphAnimation &&
                  widget.slot.allowMorphTransition)
              ? widget.animationConfig.morphDuration
              : Duration.zero,
          curve: widget.animationConfig.morphCurve,
          alignment: Alignment.topCenter,
          child: highlightedContent,
        ),
      ],
    );

    final Widget entryWrapped = widget.insertTransitionBuilder != null
        ? widget.insertTransitionBuilder!(
            context,
            _entryCurved,
            withTimeDivider,
          )
        : FadeTransition(
            opacity: _entryCurved,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0.0, 0.14),
                end: Offset.zero,
              ).animate(_entryCurved),
              child: withTimeDivider,
            ),
          );

    final Widget exitWrapped = widget.removeTransitionBuilder != null
        ? widget.removeTransitionBuilder!(context, _exitCurved, entryWrapped)
        : SizeTransition(
            sizeFactor: _exitCurved,
            alignment: Alignment.topCenter,
            child: FadeTransition(opacity: _exitCurved, child: entryWrapped),
          );

    return RepaintBoundary(child: exitWrapped);
  }
}
