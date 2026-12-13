/// 单侧分页加载器的运行状态枚举。
///
/// Execution status of a directional pagination loader.
enum ChatPaginationStatus {
  /// 空闲就绪态，满足触边阈值时可发起下一次分页请求。
  ///
  /// Idle and ready to trigger the next pagination request when reaching edge
  /// threshold.
  idle,

  /// 正在异步请求加载中（同方向并发锁生效）。
  ///
  /// Currently fetching data asynchronously with in-flight concurrency lock
  /// engaged.
  loading,

  /// 已到达该方向的数据尽头，无更多消息可加载。
  ///
  /// Reached the boundary of available messages in this direction with no more
  /// pages remaining.
  noMore,

  /// 最近一次分页请求发生异常失败，等待重试。
  ///
  /// The most recent pagination request failed with an error and awaits retry.
  error,
}
