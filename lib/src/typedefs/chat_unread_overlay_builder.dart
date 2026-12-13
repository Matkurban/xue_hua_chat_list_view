import 'package:flutter/widgets.dart';

import '../models/chat_unread_state.dart';

/// 自定义未读新消息计数或回到底部悬浮胶囊的构建器签名。
///
/// Builder signature constructing a custom unread counter or scroll-to-bottom
/// floating overlay pill.
///
/// 参数说明 / Parameters:
/// - [context]：当前构建上下文 / Active build context.
/// - [state]：当前未读数量、首条未读锚点与近底状态的只读快照 /
///   Current unread count, first unread ID, and near-bottom state snapshot.
/// - [onTap]：点击悬浮胶囊触发默认跳转（回到底部或跳至首条未读）的回调 /
///   Action callback navigating to the bottom edge or first unread anchor.
///
/// 返回值 / Returns:
/// - `Widget`：自定义未读悬浮层组件 / Custom unread floating overlay widget.
typedef ChatUnreadOverlayBuilder = Widget Function(
  BuildContext context,
  ChatUnreadState state,
  VoidCallback onTap,
);
