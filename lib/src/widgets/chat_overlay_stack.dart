import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../controller/chat_list_controller.dart';
import '../enums/chat_window_mode.dart';
import '../models/chat_unread_state.dart';
import '../typedefs/chat_date_capsule_builder.dart';
import '../typedefs/chat_detached_overlay_builder.dart';
import '../typedefs/chat_mention_overlay_builder.dart';
import '../typedefs/chat_unread_overlay_builder.dart';
import 'chat_floating_date_capsule.dart';
import 'overlays/chat_detached_banner.dart';
import 'overlays/chat_edge_loading_indicator.dart';
import 'overlays/chat_mention_floating_pill.dart';
import 'overlays/chat_unread_floating_pill.dart';

/// 统一承载双向分页指示器、顶部悬浮日期胶囊、历史切片横幅、`@我` 与未读气泡的浮层栈。
///
/// Composite overlay layer positioning edge pagination indicators, floating
/// date capsule, detached-mode banner, `@mention` pill, and unread pill.
class ChatOverlayStack<T> extends StatelessWidget {
  /// 创建聊天视口外围悬浮挂件栈实例。
  ///
  /// Creates a [ChatOverlayStack] widget.
  ///
  /// 参数说明 / Parameters:
  /// - [key]：组件标识键 / Optional widget key.
  /// - [controller]：聊天列表主控制器 / Chat list controller.
  /// - [scrollingListenable]：当前是否滚动中的监听源 / Active scroll listenable.
  /// - [onReturnToLive]：历史切片模式回到最新流的回调 / Return-to-live callback.
  /// - [dateCapsuleBuilder]：可选自定义悬浮日期胶囊构建器 / Date capsule builder.
  /// - [unreadOverlayBuilder]：可选自定义未读气泡构建器 / Unread overlay builder.
  /// - [mentionOverlayBuilder]：可选自定义 `@我` 气泡构建器 / Mention pill builder.
  /// - [detachedOverlayBuilder]：可选自定义切片横幅构建器 / Detached banner builder.
  const ChatOverlayStack({
    super.key,
    required this.controller,
    required this.scrollingListenable,
    required this.onReturnToLive,
    this.dateCapsuleBuilder,
    this.unreadOverlayBuilder,
    this.mentionOverlayBuilder,
    this.detachedOverlayBuilder,
  });

  /// 聊天列表主控制器。
  ///
  /// Bound chat list controller.
  final ChatListController<T> controller;

  /// 滚动运动活跃态监听源。
  ///
  /// Listenable tracking active scroll motion.
  final ValueListenable<bool> scrollingListenable;

  /// 点击历史切片横幅返回最新实时流的回调。
  ///
  /// Callback triggered when returning from detached window to live stream.
  final VoidCallback onReturnToLive;

  /// 可选自定义悬浮日期胶囊构建器。
  ///
  /// Optional custom floating date capsule builder.
  final ChatDateCapsuleBuilder? dateCapsuleBuilder;

  /// 可选自定义未读胶囊构建器。
  ///
  /// Optional custom unread floating pill builder.
  final ChatUnreadOverlayBuilder? unreadOverlayBuilder;

  /// 可选自定义 `@我` 胶囊构建器。
  ///
  /// Optional custom `@mention` floating pill builder.
  final ChatMentionOverlayBuilder? mentionOverlayBuilder;

  /// 可选自定义历史切片提示横幅构建器。
  ///
  /// Optional custom detached-window banner builder.
  final ChatDetachedOverlayBuilder? detachedOverlayBuilder;

  /// 构建互不干扰且支持局部响应式刷新的悬浮层叠布局。
  ///
  /// Builds the positioned overlay stack without blocking underlying scroll hits.
  ///
  /// 参数说明 / Parameters:
  /// - [context]：当前构建上下文 / Active build context.
  ///
  /// 返回值 / Returns:
  /// - `Widget`：完整悬浮挂件层 / Positioned overlay stack widget.
  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        Positioned(
          top: 8,
          left: 0,
          right: 0,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              ChatEdgeLoadingIndicator(
                statusListenable: controller.olderPaginationListenable,
                onRetry: controller.loadOlder,
              ),
              const SizedBox(height: 4),
              ChatFloatingDateCapsule(
                dateListenable: controller.topVisibleDateNotifier,
                scrollingListenable: scrollingListenable,
                config: controller.config.timeGroupingConfig,
                capsuleBuilder: dateCapsuleBuilder,
              ),
            ],
          ),
        ),
        Positioned(
          bottom: 8,
          left: 0,
          right: 0,
          child: Center(
            child: ChatEdgeLoadingIndicator(
              statusListenable: controller.newerPaginationListenable,
              onRetry: controller.loadNewer,
            ),
          ),
        ),
        Positioned(
          top: 40,
          left: 16,
          right: 16,
          child: ValueListenableBuilder<ChatWindowMode>(
            valueListenable: controller.windowModeListenable,
            builder: (BuildContext ctx, ChatWindowMode mode, _) {
              if (mode != ChatWindowMode.detached) {
                return const SizedBox.shrink();
              }
              return Center(
                child: detachedOverlayBuilder != null
                    ? detachedOverlayBuilder!(ctx, onReturnToLive)
                    : ChatDetachedBanner(onReturnToLive: onReturnToLive),
              );
            },
          ),
        ),
        Positioned(
          right: 14,
          bottom: 16,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: <Widget>[
              ValueListenableBuilder<List<String>>(
                valueListenable: controller.mentionIdsListenable,
                builder: (BuildContext ctx, List<String> mentions, _) {
                  if (mentions.isEmpty) return const SizedBox.shrink();
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: mentionOverlayBuilder != null
                        ? mentionOverlayBuilder!(
                            ctx,
                            mentions,
                            controller.jumpToNextMention,
                          )
                        : ChatMentionFloatingPill(
                            mentionIds: mentions,
                            onTapNext: controller.jumpToNextMention,
                          ),
                  );
                },
              ),
              ValueListenableBuilder<ChatUnreadState>(
                valueListenable: controller.unreadStateListenable,
                builder: (BuildContext ctx, ChatUnreadState unread, _) {
                  void handleTap() {
                    if (controller
                            .config
                            .autoScrollConfig
                            .unreadPillNavigatesToFirstUnread &&
                        unread.firstUnreadId != null) {
                      controller.jumpToFirstUnread();
                    } else {
                      controller.scrollToBottom();
                    }
                  }

                  return unreadOverlayBuilder != null
                      ? unreadOverlayBuilder!(ctx, unread, handleTap)
                      : ChatUnreadFloatingPill(state: unread, onTap: handleTap);
                },
              ),
            ],
          ),
        ),
      ],
    );
  }
}
