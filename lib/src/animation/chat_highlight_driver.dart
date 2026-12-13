import 'package:flutter/scheduler.dart';

import '../data/chat_item_slot.dart';
import 'chat_highlight_task.dart';

/// 目标消息落点高亮脉冲驱动器（仅通知目标插槽，零列表级与兄弟节点重建）。
///
/// Frame-synchronized landing highlight pulse driver updating exclusively the
/// target [ChatItemSlot] without rebuilding the list or sibling slots.
class ChatHighlightDriver {
  /// 创建目标消息落点高亮驱动器实例。
  ///
  /// Creates a [ChatHighlightDriver] instance.
  ChatHighlightDriver();

  final Map<String, ChatHighlightTask> _tasks = <String, ChatHighlightTask>{};
  int? _scheduledFrameCallbackId;
  Duration? _lastFrameTimestamp;
  bool _isDisposed = false;

  /// 当前是否存在正在运行的高亮脉冲动画任务。
  ///
  /// Whether at least one highlight pulse task is currently active.
  bool get hasActiveHighlights => _tasks.isNotEmpty;

  /// 对指定插槽触发一次完整的柔和脉冲高亮动画（快速点亮后平滑衰减至 `0.0`）。
  ///
  /// Triggers a smooth attack-and-decay highlight pulse on the target [slot].
  ///
  /// 参数说明 / Parameters:
  /// - [slot]：需要播放高亮脉冲的目标消息插槽 / Target item slot to highlight.
  /// - [duration]：脉冲动画总持续时长 / Total duration of the highlight pulse.
  void trigger<T>(ChatItemSlot<T> slot, Duration duration) {
    if (_isDisposed || slot.isDisposed) {
      return;
    }
    if (duration <= Duration.zero) {
      slot.highlightNotifier.value = 0.0;
      slot.setHighlighted(false);
      return;
    }
    slot.setHighlighted(true);
    slot.highlightNotifier.value = 1.0;
    _tasks[slot.id] = ChatHighlightTask(
      totalMicros: duration.inMicroseconds,
      onProgress: (double value) {
        if (!slot.isDisposed) {
          slot.highlightNotifier.value = value;
        }
      },
      onComplete: () {
        if (!slot.isDisposed) {
          slot.highlightNotifier.value = 0.0;
          slot.setHighlighted(false);
        }
      },
    );
    _ensureFrameLoopScheduled();
  }

  /// 立即取消所有正在进行的高亮脉冲并将对应插槽复位到非高亮状态。
  ///
  /// Cancels all active highlight pulses and resets their slots immediately.
  void cancelAll() {
    if (_scheduledFrameCallbackId != null) {
      SchedulerBinding.instance.cancelFrameCallbackWithId(
        _scheduledFrameCallbackId!,
      );
      _scheduledFrameCallbackId = null;
    }
    _lastFrameTimestamp = null;
    final List<ChatHighlightTask> active = _tasks.values.toList();
    _tasks.clear();
    for (final ChatHighlightTask task in active) {
      task.onComplete();
    }
  }

  /// 销毁驱动器并清理所有在途帧回调。
  ///
  /// Disposes the driver and cancels all pending frame callbacks.
  void dispose() {
    if (_isDisposed) {
      return;
    }
    _isDisposed = true;
    cancelAll();
  }

  /// 确保已向 `SchedulerBinding` 注册下一帧推进回调。
  ///
  /// Schedules a frame callback on [SchedulerBinding] if not already queued.
  void _ensureFrameLoopScheduled() {
    if (_isDisposed || _scheduledFrameCallbackId != null || _tasks.isEmpty) {
      return;
    }
    _scheduledFrameCallbackId = SchedulerBinding.instance.scheduleFrameCallback(
      _onFrame,
    );
  }

  /// 帧同步推进所有活动插槽的高亮衰减曲线。
  ///
  /// Advances highlight progress for all active slot tasks on each vsync frame.
  ///
  /// 参数说明 / Parameters:
  /// - [timestamp]：引擎传入的当前帧时间戳 / Frame vsync timestamp.
  void _onFrame(Duration timestamp) {
    _scheduledFrameCallbackId = null;
    if (_isDisposed || _tasks.isEmpty) {
      _lastFrameTimestamp = null;
      return;
    }
    final int deltaMicros = _lastFrameTimestamp == null
        ? 16667
        : (timestamp - _lastFrameTimestamp!).inMicroseconds.clamp(0, 250000);
    _lastFrameTimestamp = timestamp;

    final completedIds = <String>[];
    _tasks.forEach((String id, ChatHighlightTask task) {
      task.elapsedMicros += deltaMicros;
      if (task.elapsedMicros >= task.totalMicros) {
        completedIds.add(id);
      } else {
        final double t = task.elapsedMicros / task.totalMicros;
        final double decay = 1.0 - ((t - 0.18) / 0.82);
        final double intensity = t < 0.18
            ? (0.4 + 0.6 * (t / 0.18))
            : (decay * decay);
        task.onProgress(intensity.clamp(0.0, 1.0));
      }
    });

    for (final String id in completedIds) {
      final ChatHighlightTask? finished = _tasks.remove(id);
      finished?.onComplete();
    }

    if (_tasks.isNotEmpty) {
      _ensureFrameLoopScheduled();
    } else {
      _lastFrameTimestamp = null;
    }
  }
}
