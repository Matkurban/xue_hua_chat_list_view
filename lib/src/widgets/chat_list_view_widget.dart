import 'package:flutter/widgets.dart';

import '../config/chat_list_config.dart';
import '../controller/chat_list_controller.dart';
import '../typedefs/chat_date_capsule_builder.dart';
import '../typedefs/chat_detached_overlay_builder.dart';
import '../typedefs/chat_highlight_builder.dart';
import '../typedefs/chat_item_timestamp_mapper.dart';
import '../typedefs/chat_item_transition_builder.dart';
import '../typedefs/chat_item_widget_builder.dart';
import '../typedefs/chat_items_exposed_callback.dart';
import '../typedefs/chat_mention_overlay_builder.dart';
import '../typedefs/chat_page_loader.dart';
import '../typedefs/chat_time_divider_builder.dart';
import '../typedefs/chat_unread_overlay_builder.dart';
import 'chat_overlay_stack.dart';
import 'chat_scrollable_viewport_host.dart';

/// 企业级零第三方依赖高性能通用聊天消息列表顶层主组件。
///
/// Enterprise-grade, zero-dependency bidirectional chat message list widget
/// featuring per-item slot isolation, zero-`shrinkWrap` short-list gravity,
/// `O(1)` target jumping, and same-frame visual anchor retention.
class ChatListView<T> extends StatefulWidget {
  /// 创建企业级聊天消息列表组件实例。
  ///
  /// Creates a [ChatListView] widget.
  ///
  /// 参数说明 / Parameters:
  /// - [key]：组件标识键 / Optional widget key.
  /// - [controller]：聊天列表主控制器 / Chat list controller instance.
  /// - [itemBuilder]：单条消息气泡构建器 / Per-item message widget builder.
  /// - [config]：列表聚合总配置 / Top-level chat list configuration.
  /// - [bottomInset]：外部软键盘或底部面板弹起高度 / Keyboard or panel inset height.
  /// - [timestampMapper]：可选消息时间戳提取函数 / Optional timestamp extractor.
  /// - [onLoadOlder]：向历史侧分页加载回调 / Older-history pagination loader.
  /// - [onLoadNewer]：向最新侧分页加载回调 / Newer-direction pagination loader.
  /// - [onItemsExposed]：驻留防抖曝光回执批量回调 / Batched exposed IDs callback.
  /// - [onUserScrollTowardHistory]：真实用户向历史方向拖拽时的回调 /
  ///   Callback fired strictly when user drags toward older history.
  /// - [onReturnToLiveRequested]：点击历史切片横幅回到最新流的回调 /
  ///   Optional callback overriding default return-to-live behavior.
  /// - [showOverlays]：是否展示内置悬浮层套件 / Whether to render overlay stack.
  /// - [emptyPlaceholder]：空列表占位组件 / Optional widget shown when empty.
  /// - [highlightBuilder]：自定义落点高亮构建器 / Custom highlight builder.
  /// - [insertTransitionBuilder]：自定义入场动画构建器 / Custom entry builder.
  /// - [removeTransitionBuilder]：自定义退场动画构建器 / Custom removal builder.
  /// - [dateCapsuleBuilder]：自定义悬浮日期胶囊构建器 / Custom date capsule builder.
  /// - [timeDividerBuilder]：自定义时间分隔条构建器 / Custom time divider builder.
  /// - [unreadOverlayBuilder]：自定义未读气泡构建器 / Custom unread pill builder.
  /// - [mentionOverlayBuilder]：自定义 `@我` 胶囊构建器 / Custom mention builder.
  /// - [detachedOverlayBuilder]：自定义历史切片横幅构建器 / Custom detached builder.
  const ChatListView({
    super.key,
    required this.controller,
    required this.itemBuilder,
    this.config = const ChatListConfig(),
    this.bottomInset = 0.0,
    this.timestampMapper,
    this.onLoadOlder,
    this.onLoadNewer,
    this.onItemsExposed,
    this.onUserScrollTowardHistory,
    this.onReturnToLiveRequested,
    this.showOverlays = true,
    this.emptyPlaceholder,
    this.highlightBuilder,
    this.insertTransitionBuilder,
    this.removeTransitionBuilder,
    this.dateCapsuleBuilder,
    this.timeDividerBuilder,
    this.unreadOverlayBuilder,
    this.mentionOverlayBuilder,
    this.detachedOverlayBuilder,
  }) : assert(bottomInset >= 0.0);

  /// 聊天消息列表核心控制器 / Core chat list controller.
  final ChatListController<T> controller;

  /// 单条消息节点构建器 / Per-item message widget builder.
  final ChatItemWidgetBuilder<T> itemBuilder;

  /// 聊天列表聚合配置 / Aggregated chat list configuration.
  final ChatListConfig config;

  /// 外部软键盘或底部面板占据高度（像素） / External bottom inset in pixels.
  final double bottomInset;

  /// 可选消息时间戳提取函数 / Optional item timestamp extractor.
  final ChatItemTimestampMapper<T>? timestampMapper;

  /// 向历史侧分页拉取回调 / Optional older-history page loader.
  final ChatPageLoader<T>? onLoadOlder;

  /// 向最新侧分页拉取回调 / Optional newer-direction page loader.
  final ChatPageLoader<T>? onLoadNewer;

  /// 驻留防抖批量曝光回调 / Optional batched dwell exposure callback.
  final ChatItemsExposedCallback? onItemsExposed;

  /// 真实用户手指或指针向历史侧拖拽回调 / Real user drag-toward-history callback.
  final VoidCallback? onUserScrollTowardHistory;

  /// 点击历史切片横幅的可选回调 / Optional detached-banner return callback.
  final VoidCallback? onReturnToLiveRequested;

  /// 是否渲染内置悬浮层套件 / Whether to render the floating overlay stack.
  final bool showOverlays;

  /// 列表为空时展示的可选占位组件 / Optional empty-state placeholder widget.
  final Widget? emptyPlaceholder;

  /// 可选自定义高亮脉冲构建器 / Optional custom landing highlight builder.
  final ChatHighlightBuilder? highlightBuilder;

  /// 可选自定义入场过渡构建器 / Optional custom entry transition builder.
  final ChatItemTransitionBuilder? insertTransitionBuilder;

  /// 可选自定义退场过渡构建器 / Optional custom removal transition builder.
  final ChatItemTransitionBuilder? removeTransitionBuilder;

  /// 可选自定义悬浮日期胶囊构建器 / Optional custom date capsule builder.
  final ChatDateCapsuleBuilder? dateCapsuleBuilder;

  /// 可选自定义时间分隔条构建器 / Optional custom time divider builder.
  final ChatTimeDividerBuilder? timeDividerBuilder;

  /// 可选自定义未读气泡构建器 / Optional custom unread overlay builder.
  final ChatUnreadOverlayBuilder? unreadOverlayBuilder;

  /// 可选自定义 `@我` 气泡构建器 / Optional custom mention overlay builder.
  final ChatMentionOverlayBuilder? mentionOverlayBuilder;

  /// 可选自定义历史切片横幅构建器 / Optional custom detached banner builder.
  final ChatDetachedOverlayBuilder? detachedOverlayBuilder;

  /// 创建 `ChatListView` 内部状态对象。
  ///
  /// Creates the mutable [State] for [ChatListView].
  ///
  /// 返回值 / Returns:
  /// - `State<ChatListView<T>>`：组件状态实例 / Widget state instance.
  @override
  State<ChatListView<T>> createState() => _ChatListViewState<T>();
}

/// `ChatListView` 的内部状态类（维护控制器属性绑定与底部高度收缩同步）。
///
/// State class synchronizing widget bindings with [ChatListController] and
/// composing viewport host plus floating overlays.
class _ChatListViewState<T> extends State<ChatListView<T>> {
  final ValueNotifier<bool> _isScrollingNotifier = ValueNotifier<bool>(false);

  /// 挂载时同步控制器配置与回调绑定。
  ///
  /// Synchronizes widget bindings onto [ChatListView.controller] on mount.
  @override
  void initState() {
    super.initState();
    _syncBindings();
  }

  /// 属性变更时同步更新控制器配置与回调绑定。
  ///
  /// Updates controller bindings when widget configuration changes.
  ///
  /// 参数说明 / Parameters:
  /// - [oldWidget]：更新前旧组件 / Previous widget configuration.
  @override
  void didUpdateWidget(ChatListView<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncBindings();
  }

  /// 释放内部滚动活跃态通知器。
  ///
  /// Disposes internal [_isScrollingNotifier].
  @override
  void dispose() {
    _isScrollingNotifier.dispose();
    super.dispose();
  }

  /// 将组件属性注入 `ChatListController`。
  ///
  /// Pushes current widget configuration and callbacks into the controller.
  void _syncBindings() {
    widget.controller.attachWidgetBindings(
      newConfig: widget.config,
      timestampMapper: widget.timestampMapper,
      onLoadOlder: widget.onLoadOlder,
      onLoadNewer: widget.onLoadNewer,
      onItemsExposed: widget.onItemsExposed,
    );
  }

  /// 构建带内边距差值收缩保护的可滚动视口宿主与外围悬浮挂件栈。
  ///
  /// Builds the inset-padded viewport host stacked with optional overlays.
  ///
  /// 参数说明 / Parameters:
  /// - [context]：构建上下文 / Active build context.
  ///
  /// 返回值 / Returns:
  /// - `Widget`：完整聊天消息列表组件树 / Complete chat list widget tree.
  @override
  Widget build(BuildContext context) {
    final EdgeInsets pad = widget.config.padding.copyWith(
      bottom: widget.config.padding.bottom + widget.bottomInset,
    );

    return Padding(
      padding: pad,
      child: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          ChatScrollableViewportHost<T>(
            controller: widget.controller,
            itemBuilder: widget.itemBuilder,
            config: widget.config,
            scrollingNotifier: _isScrollingNotifier,
            onUserScrollTowardHistory: widget.onUserScrollTowardHistory,
            emptyPlaceholder: widget.emptyPlaceholder,
            highlightBuilder: widget.highlightBuilder,
            insertTransitionBuilder: widget.insertTransitionBuilder,
            removeTransitionBuilder: widget.removeTransitionBuilder,
            timeDividerBuilder: widget.timeDividerBuilder,
          ),
          if (widget.showOverlays)
            ChatOverlayStack<T>(
              controller: widget.controller,
              scrollingListenable: _isScrollingNotifier,
              onReturnToLive:
                  widget.onReturnToLiveRequested ??
                  widget.controller.returnToLiveWindow,
              dateCapsuleBuilder: widget.dateCapsuleBuilder,
              unreadOverlayBuilder: widget.unreadOverlayBuilder,
              mentionOverlayBuilder: widget.mentionOverlayBuilder,
              detachedOverlayBuilder: widget.detachedOverlayBuilder,
            ),
        ],
      ),
    );
  }
}
