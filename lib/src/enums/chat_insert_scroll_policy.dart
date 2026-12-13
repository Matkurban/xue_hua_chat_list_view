/// 底部插入新消息时的视口自动滚动决策策略。
///
/// Automatic viewport scrolling policy when inserting new messages at the
/// bottom edge.
enum ChatInsertScrollPolicy {
  /// 强制平滑滚动或贴紧到底部最新消息（常用于当前用户主动发送新消息）。
  ///
  /// Always scrolls to the bottom latest edge and clears unread count
  /// (typically used when the current user sends a message).
  alwaysScrollToBottom,

  /// 仅当视口当前处于近底阈值范围内时自动贴底跟随；若离底阅读则保持锚点不动并累加未读。
  ///
  /// Automatically follows the bottom edge only when currently within the
  /// near-bottom threshold; retains visual anchor and increments unread count
  /// when reading off-bottom.
  autoWhenNearBottom,

  /// 始终保持当前阅读视口位置不主动滚动（无论是否在底部）。
  ///
  /// Always preserves the current reading position without scrolling to bottom.
  keepPosition,
}
