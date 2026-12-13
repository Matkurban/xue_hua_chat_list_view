import 'package:flutter/widgets.dart';

/// 自定义 `@我` 提及锚点队列快捷跳转悬浮胶囊的构建器签名。
///
/// Builder signature constructing a custom `@mention` shortcut floating pill.
///
/// 参数说明 / Parameters:
/// - [context]：当前构建上下文 / Active build context.
/// - [mentionIds]：当前尚未滚入可视区消费的待处理 `@我` 消息 ID 队列 /
///   Ordered queue of unconsumed `@mention` message IDs.
/// - [onTapNext]：点击依次平滑跳转到下一条 `@我` 消息的回调 /
///   Callback navigating smoothly to the next pending `@mention` message.
///
/// 返回值 / Returns:
/// - `Widget`：自定义 `@我` 悬浮提示组件 / Custom `@mention` floating widget.
typedef ChatMentionOverlayBuilder = Widget Function(
  BuildContext context,
  List<String> mentionIds,
  VoidCallback onTapNext,
);
