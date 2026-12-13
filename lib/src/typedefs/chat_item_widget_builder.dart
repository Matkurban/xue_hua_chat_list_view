import 'package:flutter/widgets.dart';

import '../models/chat_item_build_meta.dart';

/// 构建单条聊天消息气泡或节点组件的构建器函数签名。
///
/// Widget builder signature constructing a single chat message item widget.
///
/// 参数说明 / Parameters:
/// - [context]：当前消息插槽隔离宿主的构建上下文 / Build context of the item host.
/// - [item]：当前插槽对应的业务消息模型实例 / Domain message payload for this slot.
/// - [meta]：由列表引擎自动注入的构建元信息（索引、时间分隔标记、高亮态等） /
///   Build metadata injected automatically by the chat list engine.
///
/// 返回值 / Returns:
/// - `Widget`：渲染该条消息的独立组件子树 / Widget subtree representing the item.
typedef ChatItemWidgetBuilder<T> = Widget Function(
  BuildContext context,
  T item,
  ChatItemBuildMeta meta,
);
