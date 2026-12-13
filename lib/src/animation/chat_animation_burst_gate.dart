import '../config/chat_item_animation_config.dart';

/// 滑动时间窗高频消息洪峰检测与批量操作动画静默门控器。
///
/// Sliding-window burst detector and batch suppression gate that automatically
/// skips item animations during message floods to lock 60/120fps frame rates.
class ChatAnimationBurstGate {
  /// 创建动画洪峰降级门控器实例。
  ///
  /// Creates a [ChatAnimationBurstGate] instance.
  ///
  /// 参数说明 / Parameters:
  /// - [clock]：可注入的当前时间提供器（便于自动化测试精确模拟滑动时间窗） /
  ///   Injectable clock function for deterministic burst-window testing.
  ChatAnimationBurstGate({DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final DateTime Function() _clock;
  final List<DateTime> _recentInsertionTimes = <DateTime>[];
  int _batchSuppressionDepth = 0;
  bool _isInBurstCooldown = false;

  /// 当前是否正处于高频洪峰熔断或批量静默降级状态。
  ///
  /// Whether animations are currently suppressed by a flood burst or batch scope.
  bool get isSuppressingAnimations =>
      _batchSuppressionDepth > 0 || _isInBurstCooldown;

  /// 在强制静默作用域内执行批量结构操作（如初始化、双向分页、批量插入与快照同步）。
  ///
  /// Executes [action] inside a zero-animation batch suppression scope.
  ///
  /// 参数说明 / Parameters:
  /// - [action]：需要跳过逐条动画执行的同步回调 / Synchronous mutation callback.
  ///
  /// 返回值 / Returns:
  /// - `R`：[action] 的原始返回值 / Return value produced by [action].
  R runBatchSuppressed<R>(R Function() action) {
    _batchSuppressionDepth += 1;
    try {
      return action();
    } finally {
      _batchSuppressionDepth -= 1;
    }
  }

  /// 记录一次单条实时插入事件并判定本次插入是否允许播放入场动画。
  ///
  /// Records a single live insertion timestamp and determines whether its entry
  /// animation is permitted under [config].
  ///
  /// 参数说明 / Parameters:
  /// - [config]：条目动画与洪峰窗口阈值配置 / Item animation and burst configuration.
  ///
  /// 返回值 / Returns:
  /// - `bool`：未处于批量静默且滑动窗口速率未超阈值时返回 `true` /
  ///   `true` if entry animation is allowed, or `false` if gated by burst flood.
  bool registerSingleInsertAndCheckAnimation(ChatItemAnimationConfig config) {
    if (!config.enableInsertAnimation || _batchSuppressionDepth > 0) {
      return false;
    }
    final DateTime now = _clock();
    final DateTime cutoff = now.subtract(config.burstWindow);
    _recentInsertionTimes.removeWhere((DateTime t) => t.isBefore(cutoff));
    _recentInsertionTimes.add(now);

    if (_recentInsertionTimes.length > config.burstMaxItems) {
      _isInBurstCooldown = true;
      return false;
    }
    _isInBurstCooldown = false;
    return true;
  }

  /// 重置所有滑动时间窗采样记录与洪峰熔断状态（在切换会话时调用）。
  ///
  /// Resets recorded timestamps and burst cooldown state on conversation reset.
  void reset() {
    _recentInsertionTimes.clear();
    _isInBurstCooldown = false;
  }
}
