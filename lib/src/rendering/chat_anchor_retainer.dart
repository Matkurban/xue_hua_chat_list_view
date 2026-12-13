import '../models/chat_visual_anchor.dart';

/// 同帧视觉锚点保位与软键盘/底部面板高度收缩差值补偿计算器。
///
/// Same-frame visual anchor retainer and keyboard/panel viewport shrink delta
/// compensator ensuring `0.0px` reading drift during off-bottom mutations.
class ChatAnchorRetainer {
  /// 创建视觉锚点保位计算器实例。
  ///
  /// Creates a [ChatAnchorRetainer] instance.
  ChatAnchorRetainer();

  List<ChatVisualAnchor> _savedAnchors = const <ChatVisualAnchor>[];
  double? _lastCommittedPixels;
  double? _lastViewportExtent;
  bool _wasNearBottom = true;
  bool _wasPinnedToBottom = true;
  bool _wasShortList = true;

  /// 上一帧结束时视口是否紧贴底部最新边缘或处于短列表态。
  ///
  /// Whether the viewport was pinned to the exact bottom or short-list in the
  /// previous committed frame.
  bool get wasPinnedToBottom => _wasPinnedToBottom || _wasShortList;

  /// 判断本帧布局是否由内容或视口尺寸突变触发（而非用户拖拽或动画主动修改了 `pixels`）。
  ///
  /// Determines whether this layout pass was triggered by content/inset mutation
  /// rather than an active user or animation change to [currentPixels].
  ///
  /// 参数说明 / Parameters:
  /// - [currentPixels]：本帧进入布局时的 `offset.pixels` / Incoming scroll pixels.
  ///
  /// 返回值 / Returns:
  /// - `bool`：若 `pixels` 未被外部滚动源改动则返回 `true` /
  ///   `true` if [currentPixels] matches the last committed layout offset.
  bool isPassiveLayoutMutation(double currentPixels) {
    if (_lastCommittedPixels == null) {
      return false;
    }
    return (currentPixels - _lastCommittedPixels!).abs() < 0.05;
  }

  /// 计算本帧在同一 `performLayout` 周期内需要施加给 `ViewportOffset.correctBy` 的补偿量。
  ///
  /// Computes the same-frame `correctBy` scroll delta keeping either the bottom
  /// edge or the off-bottom visual reading anchor stationary.
  ///
  /// 参数说明 / Parameters:
  /// - [currentPixels]：当前布局尝试使用的滚动偏移 / Current layout offset.
  /// - [effectiveMin]：当帧最新计算出的底部最小滚动边界 / Current bottom bound.
  /// - [effectiveMax]：当帧最新计算出的顶部最大滚动边界 / Current top bound.
  /// - [viewportExtent]：当帧视口主轴尺寸 / Current viewport main-axis size.
  /// - [currentAnchors]：当帧布局测得的可见项锚点集合 / Current visible anchors.
  /// - [compensateShrink]：是否开启视口收缩贴底补偿 / Shrink compensation flag.
  /// - [followBottomGrowth]：是否开启近底流式增高跟随 / Bottom growth follow flag.
  /// - [deferBottomSnap]：本帧是否因即将启动平滑贴底动画而暂缓瞬时吸附 /
  ///   Whether to defer instant bottom snap so smooth scroll animation can run.
  ///
  /// 返回值 / Returns:
  /// - `double`：需立即修正的像素偏移差（无需修正时返回 `0.0`） /
  ///   Scroll correction delta in pixels, or `0.0` when no adjustment is needed.
  double computeSameFrameCorrection({
    required double currentPixels,
    required double effectiveMin,
    required double effectiveMax,
    required double viewportExtent,
    required List<ChatVisualAnchor> currentAnchors,
    required bool compensateShrink,
    required bool followBottomGrowth,
    required bool deferBottomSnap,
  }) {
    if (!isPassiveLayoutMutation(currentPixels)) {
      return 0.0;
    }
    final bool viewportShrank =
        _lastViewportExtent != null &&
        viewportExtent < _lastViewportExtent! - 0.5;

    if (!deferBottomSnap && wasPinnedToBottom) {
      if ((viewportShrank && compensateShrink) || followBottomGrowth) {
        final double bottomDelta = effectiveMin - currentPixels;
        if (bottomDelta.abs() > 0.05) {
          return bottomDelta;
        }
      }
    }

    if (!_wasNearBottom &&
        _savedAnchors.isNotEmpty &&
        currentAnchors.isNotEmpty) {
      final double anchorDelta = _computeOffBottomAnchorDelta(currentAnchors);
      if (anchorDelta.abs() > 0.05) {
        final double clampedTarget = (currentPixels + anchorDelta).clamp(
          effectiveMin,
          effectiveMax,
        );
        final double effectiveDelta = clampedTarget - currentPixels;
        if (effectiveDelta.abs() > 0.05) {
          return effectiveDelta;
        }
      }
    }
    return 0.0;
  }

  /// 在单帧布局收敛完成后记录基准可见锚点集合与视口贴底状态快照。
  ///
  /// Commits converged frame anchors and bottom-proximity flags at end of layout.
  ///
  /// 参数说明 / Parameters:
  /// - [pixels]：收敛后的滚动偏移 / Converged scroll offset.
  /// - [effectiveMin]：收敛后的底部最小滚动边界 / Converged bottom scroll bound.
  /// - [viewportExtent]：视口主轴尺寸 / Viewport main-axis extent.
  /// - [nearBottomThreshold]：近底判定像素阈值 / Near-bottom threshold in pixels.
  /// - [isShortList]：当前是否处于短列表模式 / Whether currently a short list.
  /// - [anchors]：自顶向下排序的当前可见项锚点快照 / Top-to-bottom visible anchors.
  void commitFrameSnapshot({
    required double pixels,
    required double effectiveMin,
    required double viewportExtent,
    required double nearBottomThreshold,
    required bool isShortList,
    required List<ChatVisualAnchor> anchors,
  }) {
    _lastCommittedPixels = pixels;
    _lastViewportExtent = viewportExtent;
    _wasShortList = isShortList;
    final double distFromBottom = isShortList ? 0.0 : (pixels - effectiveMin);
    _wasNearBottom = distFromBottom <= nearBottomThreshold + 0.5;
    _wasPinnedToBottom = distFromBottom <= 1.5;
    final double focusCenter = viewportExtent * 0.5;
    final prioritized = List<ChatVisualAnchor>.of(anchors)
      ..sort((ChatVisualAnchor a, ChatVisualAnchor b) {
        final double distA =
            ((a.viewportRelativeOffset + a.itemExtent * 0.5) - focusCenter)
                .abs();
        final double distB =
            ((b.viewportRelativeOffset + b.itemExtent * 0.5) - focusCenter)
                .abs();
        return distA.compareTo(distB);
      });
    _savedAnchors = prioritized;
  }

  /// 清空历史保位快照（在切换会话或主动瞬时重锚点跳转时调用）。
  ///
  /// Clears saved anchor history on conversation reset or explicit jump.
  void reset() {
    _savedAnchors = const <ChatVisualAnchor>[];
    _lastCommittedPixels = null;
    _lastViewportExtent = null;
    _wasNearBottom = true;
    _wasPinnedToBottom = true;
    _wasShortList = true;
  }

  /// 优先匹配视口上方尺寸未发生变化的存活可见项，计算零跳动屏幕偏移差 `oldTop - newTop`。
  ///
  /// Selects the top-most unmodified surviving visible anchor and returns
  /// `oldTop - newTop` to neutralize layout shifts.
  ///
  /// 参数说明 / Parameters:
  /// - [currentAnchors]：当帧测得的可见锚点集合 / Current visible anchors.
  ///
  /// 返回值 / Returns:
  /// - `double`：消除屏幕位移所需的滚动修正差值 / Scroll offset correction delta.
  double _computeOffBottomAnchorDelta(List<ChatVisualAnchor> currentAnchors) {
    final currentById = <String, ChatVisualAnchor>{
      for (final ChatVisualAnchor a in currentAnchors) a.anchorId: a,
    };

    for (final ChatVisualAnchor prev in _savedAnchors) {
      final ChatVisualAnchor? curr = currentById[prev.anchorId];
      if (curr != null && (curr.itemExtent - prev.itemExtent).abs() <= 0.5) {
        return prev.viewportRelativeOffset - curr.viewportRelativeOffset;
      }
    }

    for (final ChatVisualAnchor prev in _savedAnchors) {
      final ChatVisualAnchor? curr = currentById[prev.anchorId];
      if (curr != null) {
        return prev.viewportRelativeOffset - curr.viewportRelativeOffset;
      }
    }
    return 0.0;
  }
}
