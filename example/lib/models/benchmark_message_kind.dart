/// 示例压测工作台中支持的异构动态高度聊天消息业务类型枚举。
///
/// Enumeration of heterogeneous dynamic-height chat message kinds supported in
/// the benchmark playground.
enum BenchmarkMessageKind {
  /// 单行或短文本普通对话气泡。
  ///
  /// Short conversational text message bubble.
  shortText,

  /// 多行富文本长段落消息（支持点击展开/收起 AI 译文卡片）。
  ///
  /// Multi-line long paragraph message supporting expandable AI translation.
  richLongText,

  /// 携带历史引用摘要的回复消息（点击引用条可跨百条平滑跳转并脉冲高亮原消息）。
  ///
  /// Quote-reply message linking to an earlier message for jump & highlight.
  quoteReply,

  /// 无预知宽高、模拟异步延迟加载撑开高度的网络图片消息。
  ///
  /// Simulated uncached network image resolving asynchronously to taller height.
  asyncImage,

  /// 模拟上传/发送进度 `0% -> 100%` 高频局部刷新的媒体文件消息。
  ///
  /// Media upload item demonstrating `0% -> 100%` isolated single-slot updates.
  uploadProgress,

  /// 曝光或点击后触发 `5` 秒倒计时并折叠销毁的阅后即焚消息。
  ///
  /// Burn-after-reading message counting down `5s` before smooth collapse exit.
  burnAfterReading,

  /// 模拟大模型逐字流式追加长文本并自动贴底跟随的 AI 回复消息。
  ///
  /// Streaming AI response growing line-by-line with automatic bottom following.
  aiStreaming,

  /// 原地撤回后形变为单行提示的系统撤回态消息。
  ///
  /// Recalled message morphed in-place into a compact recall notice.
  recalled,
}
