import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import '../config/chat_list_config.dart';
import '../controller/chat_list_controller.dart';
import '../enums/chat_scroll_source.dart';
import '../physics/chat_scroll_physics.dart';
import '../typedefs/chat_highlight_builder.dart';
import '../typedefs/chat_item_transition_builder.dart';
import '../typedefs/chat_item_widget_builder.dart';
import '../typedefs/chat_time_divider_builder.dart';
import 'chat_slice_sliver.dart';
import 'chat_viewport_widget.dart';

/// 封装真实用户手势识别、双侧动态锚点 `ChatViewportWidget` 与可选滚动条的内部视口宿主。
///
/// Internal scrollable viewport host wiring pointer gesture tracking,
/// bidirectional [ChatViewportWidget] slices, and optional scrollbar.
class ChatScrollableViewportHost<T> extends StatefulWidget {
  /// 创建内部可滚动双向视口宿主实例。
  ///
  /// Creates a [ChatScrollableViewportHost] widget.
  ///
  /// 参数说明 / Parameters:
  /// - [key]：组件标识键 / Optional widget key.
  /// - [controller]：聊天列表主控制器 / Chat list controller.
  /// - [itemBuilder]：单条消息构建器 / Per-item widget builder.
  /// - [config]：列表聚合配置 / Top-level list configuration.
  /// - [scrollingNotifier]：对外同步是否正在滚动的通知器 / Active scroll notifier.
  /// - [onUserScrollTowardHistory]：用户向历史拖拽回调 / History drag callback.
  /// - [emptyPlaceholder]：空列表占位组件 / Optional empty state placeholder.
  /// - [highlightBuilder]：自定义高亮构建器 / Custom highlight builder.
  /// - [insertTransitionBuilder]：自定义入场构建器 / Custom entry builder.
  /// - [removeTransitionBuilder]：自定义退场构建器 / Custom removal builder.
  /// - [timeDividerBuilder]：自定义时间分隔条构建器 / Custom divider builder.
  const ChatScrollableViewportHost({
    super.key,
    required this.controller,
    required this.itemBuilder,
    required this.config,
    required this.scrollingNotifier,
    this.onUserScrollTowardHistory,
    this.emptyPlaceholder,
    this.highlightBuilder,
    this.insertTransitionBuilder,
    this.removeTransitionBuilder,
    this.timeDividerBuilder,
  });

  /// 聊天列表控制器 / Chat list controller.
  final ChatListController<T> controller;

  /// 单条消息构建器 / Domain item widget builder.
  final ChatItemWidgetBuilder<T> itemBuilder;

  /// 聚合配置 / Chat list configuration.
  final ChatListConfig config;

  /// 正在滚动状态通知器 / Notifier updated during active scrolling.
  final ValueNotifier<bool> scrollingNotifier;

  /// 真实用户向历史侧拖拽回调 / Callback on real user drag toward history.
  final VoidCallback? onUserScrollTowardHistory;

  /// 空列表占位组件 / Optional empty-state widget.
  final Widget? emptyPlaceholder;

  /// 自定义高亮构建器 / Custom highlight builder.
  final ChatHighlightBuilder? highlightBuilder;

  /// 自定义入场构建器 / Custom entry transition builder.
  final ChatItemTransitionBuilder? insertTransitionBuilder;

  /// 自定义退场构建器 / Custom removal transition builder.
  final ChatItemTransitionBuilder? removeTransitionBuilder;

  /// 自定义时间分隔条构建器 / Custom inline time divider builder.
  final ChatTimeDividerBuilder? timeDividerBuilder;

  /// 创建可滚动视口宿主状态对象。
  ///
  /// Creates the mutable [State] for [ChatScrollableViewportHost].
  ///
  /// 返回值 / Returns:
  /// - `State<ChatScrollableViewportHost<T>>`：状态实例 / State object.
  @override
  State<ChatScrollableViewportHost<T>> createState() =>
      _ChatScrollableViewportHostState<T>();
}

/// `ChatScrollableViewportHost` 状态类（追踪活动触点以严格区分手势拖拽与程序化滚动）。
///
/// State class tracking active pointers to discriminate user history drags from
/// programmatic and anchor-retention scroll changes.
class _ChatScrollableViewportHostState<T>
    extends State<ChatScrollableViewportHost<T>> {
  static const ValueKey<String> _newerKey = ValueKey<String>(
    'chat_list_newer_slice',
  );
  static const ValueKey<String> _olderCenterKey = ValueKey<String>(
    'chat_list_older_center_slice',
  );

  int _activePointers = 0;
  int _activePanZooms = 0;
  bool _firedHistoryDragInGesture = false;

  /// 处理底层滚动通知并精确识别真实用户手指、鼠标或触控板向历史方向拖拽。
  ///
  /// Handles [ScrollNotification]s and detects real user drags toward history.
  ///
  /// 参数说明 / Parameters:
  /// - [notification]：滚动通知事件 / Incoming scroll notification.
  ///
  /// 返回值 / Returns:
  /// - `bool`：返回 `false` 允许继续冒泡 / `false` to allow bubbling.
  bool _onScrollNotification(ScrollNotification notification) {
    if (notification.depth != 0) return false;
    final bool hasUserContact = _activePointers > 0 || _activePanZooms > 0;
    if (notification is ScrollStartNotification) {
      widget.scrollingNotifier.value = true;
      if (notification.dragDetails != null) _firedHistoryDragInGesture = false;
    } else if (notification is ScrollUpdateNotification) {
      final double delta = notification.scrollDelta ?? 0.0;
      if (notification.dragDetails != null &&
          hasUserContact &&
          !widget.controller.navigator.isProgrammaticScrolling) {
        widget.controller.scrollSourceNotifier.value =
            ChatScrollSource.userDrag;
        if (delta > 1.0 && !_firedHistoryDragInGesture) {
          _firedHistoryDragInGesture = true;
          widget.onUserScrollTowardHistory?.call();
        }
      } else if (!widget.controller.navigator.isProgrammaticScrolling &&
          !hasUserContact) {
        widget.controller.scrollSourceNotifier.value =
            ChatScrollSource.userFling;
      }
    } else if (notification is ScrollEndNotification) {
      widget.scrollingNotifier.value = false;
      _firedHistoryDragInGesture = false;
      widget.controller.navigator.normalizeCenterToNewestIfIdleAtBottom();
    }
    return false;
  }

  /// 构建包含指针监听、双侧动态锚点视口及可选滚动条的核心滚动树。
  ///
  /// Builds the pointer-tracked bidirectional scrollable viewport tree.
  ///
  /// 参数说明 / Parameters:
  /// - [context]：构建上下文 / Active build context.
  ///
  /// 返回值 / Returns:
  /// - `Widget`：可滚动双向视口节点 / Scrollable viewport widget.
  @override
  Widget build(BuildContext context) {
    final ScrollPhysics physics =
        widget.config.physics ?? const ChatScrollPhysics();
    final Widget core = Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) {
        _activePointers += 1;
        _firedHistoryDragInGesture = false;
      },
      onPointerUp: (_) => _activePointers = (_activePointers - 1).clamp(0, 32),
      onPointerCancel: (_) =>
          _activePointers = (_activePointers - 1).clamp(0, 32),
      onPointerPanZoomStart: (_) {
        _activePanZooms += 1;
        _firedHistoryDragInGesture = false;
      },
      onPointerPanZoomEnd: (_) =>
          _activePanZooms = (_activePanZooms - 1).clamp(0, 32),
      onPointerSignal: (PointerSignalEvent event) {
        if (event is PointerScrollEvent) {
          widget.controller.scrollSourceNotifier.value =
              ChatScrollSource.pointerWheel;
        }
      },
      child: NotificationListener<ScrollNotification>(
        onNotification: _onScrollNotification,
        child: ListenableBuilder(
          listenable: Listenable.merge(<Listenable>[
            widget.controller.store,
            widget.controller.navigator.jumpRequestNotifier,
          ]),
          builder: (BuildContext ctx, _) {
            if (widget.controller.isEmpty && widget.emptyPlaceholder != null) {
              return widget.emptyPlaceholder!;
            }
            final Widget scrollable = Scrollable(
              axisDirection: AxisDirection.up,
              controller: widget.controller.scrollController,
              physics: physics,
              viewportBuilder: (BuildContext vCtx, ViewportOffset offset) {
                return ChatViewportWidget(
                  axisDirection: AxisDirection.up,
                  offset: offset,
                  center: _olderCenterKey,
                  cachePixels: widget.config.cacheExtent,
                  shortListGravity: widget.config.shortListGravity,
                  behavior: widget.controller.viewportBridge,
                  pendingJumpRequest:
                      widget.controller.navigator.jumpRequestNotifier.value,
                  slivers: <Widget>[
                    ChatSliceSliver<T>(
                      key: _newerKey,
                      controller: widget.controller,
                      isOlderCenterSlice: false,
                      itemBuilder: widget.itemBuilder,
                      highlightBuilder: widget.highlightBuilder,
                      insertTransitionBuilder: widget.insertTransitionBuilder,
                      removeTransitionBuilder: widget.removeTransitionBuilder,
                      timeDividerBuilder: widget.timeDividerBuilder,
                    ),
                    ChatSliceSliver<T>(
                      key: _olderCenterKey,
                      controller: widget.controller,
                      isOlderCenterSlice: true,
                      itemBuilder: widget.itemBuilder,
                      highlightBuilder: widget.highlightBuilder,
                      insertTransitionBuilder: widget.insertTransitionBuilder,
                      removeTransitionBuilder: widget.removeTransitionBuilder,
                      timeDividerBuilder: widget.timeDividerBuilder,
                    ),
                  ],
                );
              },
            );
            if (!widget.config.showScrollbar) return scrollable;
            return RawScrollbar(
              controller: widget.controller.scrollController,
              thumbVisibility: false,
              radius: const Radius.circular(4),
              thickness: 5,
              child: scrollable,
            );
          },
        ),
      ),
    );
    return core;
  }
}
