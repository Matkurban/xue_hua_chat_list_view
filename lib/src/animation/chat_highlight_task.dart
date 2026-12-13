import 'package:flutter/foundation.dart';

/// 单条消息落点高亮脉冲的内部帧进度追踪任务模型。
///
/// Internal frame-progress task model driving a single slot's highlight pulse.
class ChatHighlightTask {
  /// 创建高亮脉冲进度任务。
  ///
  /// Creates a [ChatHighlightTask] instance.
  ///
  /// 参数说明 / Parameters:
  /// - [totalMicros]：脉冲总持续微秒数 / Total pulse duration in microseconds.
  /// - [onProgress]：每帧更新归一化高亮强度的回调 / Per-frame progress callback.
  /// - [onComplete]：脉冲结束或取消时的复位回调 / Completion cleanup callback.
  ChatHighlightTask({
    required this.totalMicros,
    required this.onProgress,
    required this.onComplete,
  });

  /// 脉冲总持续时间（微秒）。
  ///
  /// Total pulse duration in microseconds.
  final int totalMicros;

  /// 每帧写入当前归一化高亮强度（`0.0..1.0`）的回调。
  ///
  /// Callback receiving normalized highlight intensity (`0.0..1.0`) each frame.
  final ValueChanged<double> onProgress;

  /// 脉冲完成或提前中止时的清理回调。
  ///
  /// Callback invoked when the highlight pulse completes or cancels.
  final VoidCallback onComplete;

  /// 已累计消耗的动画微秒数。
  ///
  /// Accumulated elapsed time in microseconds.
  int elapsedMicros = 0;
}
