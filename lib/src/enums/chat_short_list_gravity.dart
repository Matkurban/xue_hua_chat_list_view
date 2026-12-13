/// 聊天短列表（内容总高度小于视口高度时）的排布对齐引力方向。
///
/// Layout alignment gravity for a short chat list when total content extent is
/// smaller than the viewport dimension.
enum ChatShortListGravity {
  /// 顶部对齐（仿微信默认风格：消息不足一屏时从视口顶部向下依次排布）。
  ///
  /// Top-aligned (WeChat style: items flow downward from the top of the
  /// viewport when content does not fill one screen).
  top,

  /// 底部对齐（仿 Telegram 风格：消息不足一屏时贴紧视口底部输入框上方排布）。
  ///
  /// Bottom-aligned (Telegram style: items stick above the bottom composer area
  /// even when content does not fill one screen).
  bottom,
}
