/// 聊天双向分页加载的方向定义。
///
/// Pagination loading direction for bidirectional chat message fetching.
enum ChatPaginationDirection {
  /// 向更早的历史消息侧（视口顶部方向）加载。
  ///
  /// Loads older historical messages toward the top edge of the viewport.
  older,

  /// 向更新的近期消息侧（视口底部方向，常用于历史独立切片模式）加载。
  ///
  /// Loads newer messages toward the bottom edge of the viewport (typically in
  /// detached window mode).
  newer,
}
