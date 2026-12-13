/// 聊天消息列表所处的会话窗口状态模式。
///
/// Session window mode of the chat message list.
enum ChatWindowMode {
  /// 实时贴底流模式（处于最新消息窗口，支持接收实时新消息与向历史侧分页）。
  ///
  /// Live streaming mode anchored to the latest message window, supporting
  /// real-time incoming messages and older-history pagination.
  live,

  /// 历史独立切片窗口模式（例如从全局搜索或深层引用直达某段历史上下文，支持双向分页）。
  ///
  /// Detached historical slice mode (e.g., jumping directly to an old search
  /// result or deep reply context with bidirectional pagination).
  detached,
}
