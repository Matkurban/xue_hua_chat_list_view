/// 触发聊天列表视口滚动偏移变化的来源分类。
///
/// Classification of the source driving a viewport scroll offset change.
enum ChatScrollSource {
  /// 真实用户手指或指针直接拖拽滚动。
  ///
  /// Direct finger or pointer drag gesture initiated by the user.
  userDrag,

  /// 用户拖拽松手后的惯性抛掷（Ballistic Fling）滚动。
  ///
  /// Ballistic inertia fling continuing after a user drag release.
  userFling,

  /// 桌面端鼠标滚轮或触控板指针信号滚动。
  ///
  /// Desktop mouse wheel or trackpad pointer scroll signal.
  pointerWheel,

  /// 控制器发起的程序化滚动或瞬时跳转（如 `jumpToId`、`animateToId`、`scrollToBottom`）。
  ///
  /// Programmatic jump or animated scroll initiated by the controller.
  programmatic,

  /// 渲染层同帧视觉锚点保位或视口尺寸收缩补偿修正。
  ///
  /// Same-frame visual anchor retention or viewport inset delta correction.
  anchorCorrection,
}
