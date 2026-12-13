import 'package:flutter/animation.dart';
import 'package:flutter/foundation.dart';

/// 单条消息入场、折叠退场、原地形态过渡、高亮脉冲及洪峰熔断阈值的不可变配置。
///
/// Immutable configuration controlling per-item entry, collapse removal,
/// in-place morphing, landing highlight pulse, and burst-gate degradation.
@immutable
class ChatItemAnimationConfig {
  /// 创建条目动画与洪峰降级门控配置实例。
  ///
  /// Creates a [ChatItemAnimationConfig] instance.
  ///
  /// 参数说明 / Parameters:
  /// - [enableInsertAnimation]：是否开启单条实时新消息上滑渐显入场动画 /
  ///   Whether single live message insertions play a slide-and-fade entry animation.
  /// - [insertDuration]：单条新消息入场动画时长 / Entry animation duration.
  /// - [insertCurve]：单条新消息入场插值曲线 / Entry animation easing curve.
  /// - [enableRemoveAnimation]：是否开启删除或阅后即焚时的高度折叠退场动画 /
  ///   Whether item deletion plays a smooth height-collapse and fade animation.
  /// - [removeDuration]：删除折叠退场动画时长 / Removal collapse duration.
  /// - [removeCurve]：删除折叠退场动画曲线 / Removal collapse curve.
  /// - [enableMorphAnimation]：是否开启撤回或展开译文时的原地尺寸平滑过渡 /
  ///   Whether in-place item updates animate size transitions smoothly.
  /// - [morphDuration]：原地尺寸过渡动画时长 / In-place morphing duration.
  /// - [morphCurve]：原地尺寸过渡插值曲线 / In-place morphing curve.
  /// - [highlightDuration]：跳转落点高亮脉冲总时长 / Total highlight pulse duration.
  /// - [burstWindow]：洪峰检测滑动时间窗口（默认 `150ms`） /
  ///   Sliding time window for high-frequency burst detection (`150ms`).
  /// - [burstMaxItems]：单窗口内允许播放入场动画的最大单条插入数（超过即触发熔断稳帧） /
  ///   Maximum animated single insertions permitted within [burstWindow].
  const ChatItemAnimationConfig({
    this.enableInsertAnimation = true,
    this.insertDuration = const Duration(milliseconds: 200),
    this.insertCurve = Curves.easeOutCubic,
    this.enableRemoveAnimation = true,
    this.removeDuration = const Duration(milliseconds: 220),
    this.removeCurve = Curves.easeInOutCubic,
    this.enableMorphAnimation = true,
    this.morphDuration = const Duration(milliseconds: 180),
    this.morphCurve = Curves.easeOutCubic,
    this.highlightDuration = const Duration(milliseconds: 1100),
    this.burstWindow = const Duration(milliseconds: 150),
    this.burstMaxItems = 3,
  }) : assert(burstMaxItems >= 1);

  /// 是否启用单条新消息实时入场动画。
  ///
  /// Whether single live bottom insertions play an entry transition.
  final bool enableInsertAnimation;

  /// 单条新消息入场动画持续时间。
  ///
  /// Duration of the single-item entry transition.
  final Duration insertDuration;

  /// 单条新消息入场动画插值曲线。
  ///
  /// Easing curve of the single-item entry transition.
  final Curve insertCurve;

  /// 是否启用删除消息或阅后即焚销毁时的平滑折叠退场动画。
  ///
  /// Whether item deletion animates height collapse before physical removal.
  final bool enableRemoveAnimation;

  /// 消息折叠退场动画持续时间。
  ///
  /// Duration of the height-collapse removal transition.
  final Duration removeDuration;

  /// 消息折叠退场动画插值曲线。
  ///
  /// Easing curve of the height-collapse removal transition.
  final Curve removeCurve;

  /// 是否启用同一消息撤回或展开译文时的原地平滑形变过渡。
  ///
  /// Whether in-place content height changes morph smoothly.
  final bool enableMorphAnimation;

  /// 原地平滑形变过渡持续时间。
  ///
  /// Duration of in-place size morphing transitions.
  final Duration morphDuration;

  /// 原地平滑形变插值曲线。
  ///
  /// Easing curve of in-place size morphing transitions.
  final Curve morphCurve;

  /// 目标消息定位落点后的高亮脉冲总持续时长。
  ///
  /// Total duration of the landing highlight pulse animation.
  final Duration highlightDuration;

  /// 高频刷屏洪峰检测的滑动时间窗口长度（默认 `150ms`）。
  ///
  /// Sliding window length for message flood detection (`150ms`).
  final Duration burstWindow;

  /// 单个滑动窗口内允许播放动画的插入上限（默认 `3` 条，超出后自动降级为 `0ms` 瞬时布局）。
  ///
  /// Maximum single insertions allowed within [burstWindow] before skipping animations.
  final int burstMaxItems;

  /// 复制并按需替换指定字段后返回新的条目动画配置实例。
  ///
  /// Returns a copy of this [ChatItemAnimationConfig] with updated fields.
  ///
  /// 参数说明 / Parameters:
  /// - [enableInsertAnimation]：入场动画开关 / Entry animation toggle.
  /// - [insertDuration]：入场动画时长 / Entry duration.
  /// - [insertCurve]：入场动画曲线 / Entry curve.
  /// - [enableRemoveAnimation]：删除折叠动画开关 / Removal animation toggle.
  /// - [removeDuration]：删除折叠动画时长 / Removal duration.
  /// - [removeCurve]：删除折叠动画曲线 / Removal curve.
  /// - [enableMorphAnimation]：原地尺寸过渡开关 / Morph animation toggle.
  /// - [morphDuration]：原地尺寸过渡时长 / Morph duration.
  /// - [morphCurve]：原地尺寸过渡曲线 / Morph curve.
  /// - [highlightDuration]：高亮脉冲时长 / Highlight pulse duration.
  /// - [burstWindow]：洪峰滑动时间窗口 / Burst detection window.
  /// - [burstMaxItems]：窗口内最大动画条数 / Maximum animated items per window.
  ///
  /// 返回值 / Returns:
  /// - `ChatItemAnimationConfig`：更新后的动画配置实例 / Updated config instance.
  ChatItemAnimationConfig copyWith({
    bool? enableInsertAnimation,
    Duration? insertDuration,
    Curve? insertCurve,
    bool? enableRemoveAnimation,
    Duration? removeDuration,
    Curve? removeCurve,
    bool? enableMorphAnimation,
    Duration? morphDuration,
    Curve? morphCurve,
    Duration? highlightDuration,
    Duration? burstWindow,
    int? burstMaxItems,
  }) {
    return ChatItemAnimationConfig(
      enableInsertAnimation:
          enableInsertAnimation ?? this.enableInsertAnimation,
      insertDuration: insertDuration ?? this.insertDuration,
      insertCurve: insertCurve ?? this.insertCurve,
      enableRemoveAnimation:
          enableRemoveAnimation ?? this.enableRemoveAnimation,
      removeDuration: removeDuration ?? this.removeDuration,
      removeCurve: removeCurve ?? this.removeCurve,
      enableMorphAnimation: enableMorphAnimation ?? this.enableMorphAnimation,
      morphDuration: morphDuration ?? this.morphDuration,
      morphCurve: morphCurve ?? this.morphCurve,
      highlightDuration: highlightDuration ?? this.highlightDuration,
      burstWindow: burstWindow ?? this.burstWindow,
      burstMaxItems: burstMaxItems ?? this.burstMaxItems,
    );
  }
}
