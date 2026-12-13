import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';

import '../enums/chat_short_list_gravity.dart';
import '../models/chat_jump_request.dart';
import '../models/chat_visible_item_metric.dart';
import '../models/chat_visual_anchor.dart';
import 'chat_viewport_behavior_bridge.dart';
import 'chat_viewport_layout_helper.dart';

/// 自定义双向动态锚点聊天视口（原生短列表零 `shrinkWrap` 引力排布、首尾无死区夹紧、同帧保位）。
///
/// Custom bidirectional dynamic-anchor [RenderViewport] providing zero-`shrinkWrap`
/// short-list gravity, dead-space-free edge clamping, `O(1)` jump alignment,
/// and same-frame visual anchor retention.
class RenderChatViewport extends RenderViewport {
  /// 创建自定义聊天渲染视口实例。
  ///
  /// Creates a [RenderChatViewport] instance.
  ///
  /// 参数说明 / Parameters:
  /// - [axisDirection]：主轴方向（默认 `AxisDirection.up`） / Main scroll direction.
  /// - [crossAxisDirection]：交叉轴方向 / Cross-axis direction.
  /// - [offset]：滚动偏移对象 / Viewport scroll offset.
  /// - [anchor]：零偏移锚点比例 / Zero-offset anchor ratio.
  /// - [cachePixels]：预渲染缓存像素跨度 / Offscreen cache extent in pixels.
  /// - [clipBehavior]：视口裁切策略 / Viewport clip behavior.
  /// - [shortListGravity]：短列表对齐引力 / Short-list alignment gravity.
  /// - [behavior]：保位与回调行为桥接对象 / Anchor & metrics behavior bridge.
  /// - [pendingJumpRequest]：待单帧执行的精准跳转请求 / Pending `O(1)` jump request.
  RenderChatViewport({
    super.axisDirection = AxisDirection.up,
    required super.crossAxisDirection,
    required super.offset,
    super.anchor = 0.0,
    double cachePixels = 300.0,
    super.clipBehavior = Clip.hardEdge,
    required ChatShortListGravity shortListGravity,
    required this.behavior,
    ChatJumpRequest? pendingJumpRequest,
  }) : _cachePixels = cachePixels,
       super(scrollCacheExtent: ScrollCacheExtent.pixels(cachePixels)) {
    _shortListGravity = shortListGravity;
    _pendingJumpRequest = pendingJumpRequest;
  }

  /// 视觉保位与几何回调桥接对象 / Anchor retention & metrics behavior bridge.
  ChatViewportBehaviorBridge behavior;

  double _cachePixels;
  ChatShortListGravity _shortListGravity = ChatShortListGravity.top;
  ChatJumpRequest? _pendingJumpRequest;
  int _handledJumpToken = -1;
  double _reverseExtent = 0.0;
  double _forwardExtent = 0.0;
  bool _overflow = false;

  /// 视口预渲染缓存区像素跨度 / Offscreen pre-layout cache extent in pixels.
  double get cachePixels => _cachePixels;
  set cachePixels(double value) {
    if (_cachePixels == value) return;
    _cachePixels = value;
    scrollCacheExtent = ScrollCacheExtent.pixels(value);
  }

  /// 短列表排布引力方向 / Layout gravity when content fits inside one screen.
  ChatShortListGravity get shortListGravity => _shortListGravity;
  set shortListGravity(ChatShortListGravity value) {
    if (_shortListGravity == value) return;
    _shortListGravity = value;
    markNeedsLayout();
  }

  /// 待单帧消费的 `O(1)` 精准定位跳转请求 / Pending single-frame `O(1)` jump request.
  ChatJumpRequest? get pendingJumpRequest => _pendingJumpRequest;
  set pendingJumpRequest(ChatJumpRequest? value) {
    if (_pendingJumpRequest?.token == value?.token) return;
    _pendingJumpRequest = value;
    markNeedsLayout();
  }

  /// 内容是否存在超出视口边界的绘制溢出 / Whether child slivers overflow viewport.
  @override
  bool get hasVisualOverflow => _overflow;

  /// 累加双向子 Sliver 的真实滚动跨度与溢出状态。
  ///
  /// Accumulates directional scroll extents reported by child slivers.
  ///
  /// 参数说明 / Parameters:
  /// - [growthDirection]：子 Sliver 增长方向 / Sliver growth direction.
  /// - [childLayoutGeometry]：子 Sliver 布局几何信息 / Child sliver geometry.
  @override
  void updateOutOfBandData(
    GrowthDirection growthDirection,
    SliverGeometry childLayoutGeometry,
  ) {
    if (growthDirection == GrowthDirection.forward) {
      _forwardExtent += childLayoutGeometry.scrollExtent;
    } else {
      _reverseExtent += childLayoutGeometry.scrollExtent;
    }
    if (childLayoutGeometry.hasVisualOverflow) _overflow = true;
  }

  /// 执行双向动态锚点布局、短列表引力偏移、首尾无死区夹紧、`O(1)` 跳转与同帧视觉保位。
  ///
  /// Executes bidirectional layout, short-list gravity shift, tight edge
  /// clamping, `O(1)` jump landing, and same-frame visual anchor retention.
  @override
  void performLayout() {
    final (double mainExtent, double crossExtent) = axis == Axis.vertical
        ? (size.height, size.width)
        : (size.width, size.height);
    offset.applyViewportDimension(mainExtent);
    if (center == null) {
      _overflow = false;
      offset.applyContentDimensions(0.0, 0.0);
      return;
    }

    final double centerAdj = center!.centerOffsetAdjustment;
    var appliedRetention = false;
    var jumped = false;
    var isShortList = false;
    var effectiveMin = 0.0;
    var effectiveMax = 0.0;
    var metrics = <ChatVisibleItemMetric>[];
    var anchors = <ChatVisualAnchor>[];

    for (var cycle = 0; cycle < 12; cycle++) {
      final double corr = _layoutPair(
        mainExtent,
        crossExtent,
        offset.pixels + centerAdj,
      );
      if (corr != 0.0) {
        offset.correctBy(corr);
        continue;
      }
      final double total = _reverseExtent + _forwardExtent;
      isShortList =
          ChatViewportLayoutHelper.allSliversReachedEnd(
            firstChild,
            childAfter,
          ) &&
          total < mainExtent - 0.01;
      effectiveMin = -_reverseExtent + mainExtent * anchor;
      effectiveMax = isShortList
          ? effectiveMin
          : math.max(
              effectiveMin,
              _forwardExtent - mainExtent * (1.0 - anchor),
            );

      final ChatJumpRequest? jump = _pendingJumpRequest;
      if (jump != null && jump.token != _handledJumpToken) {
        final double desired = ChatViewportLayoutHelper.computeJumpOffset(
          center: center!,
          jump: jump,
          mainExtent: mainExtent,
          anchor: anchor,
          minExtent: effectiveMin,
          maxExtent: effectiveMax,
        );
        if ((desired - offset.pixels).abs() > 0.05 && cycle < 8) {
          offset.correctBy(desired - offset.pixels);
          continue;
        }
        _handledJumpToken = jump.token;
        jumped = true;
        behavior.anchorRetainer.reset();
      }

      if (isShortList && _shortListGravity == ChatShortListGravity.top) {
        ChatViewportLayoutHelper.shiftSliversToTop(
          axis: axis,
          gap: mainExtent - total,
          firstSliver: firstChild,
          nextSliver: childAfter,
        );
      }

      metrics = <ChatVisibleItemMetric>[];
      anchors = <ChatVisualAnchor>[];
      ChatViewportLayoutHelper.collectAllVisible(
        viewportExtent: mainExtent,
        firstSliver: firstChild,
        nextSliver: childAfter,
        outMetrics: metrics,
        outAnchors: anchors,
      );

      if (!jumped && !appliedRetention) {
        final double delta = behavior.anchorRetainer.computeSameFrameCorrection(
          currentPixels: offset.pixels,
          effectiveMin: effectiveMin,
          effectiveMax: effectiveMax,
          viewportExtent: mainExtent,
          currentAnchors: anchors,
          compensateShrink: behavior.compensateViewportShrink,
          followBottomGrowth: behavior.followBottomGrowth,
          deferBottomSnap: behavior.deferBottomSnap,
        );
        if (delta.abs() > 0.05) {
          appliedRetention = true;
          offset.correctBy(delta);
          continue;
        }
      }
      if (offset.applyContentDimensions(effectiveMin, effectiveMax)) break;
      appliedRetention = true;
    }

    ChatViewportLayoutHelper.commitAndNotify(
      behavior: behavior,
      pixels: offset.pixels,
      minExtent: effectiveMin,
      maxExtent: effectiveMax,
      mainExtent: mainExtent,
      isShortList: isShortList,
      metrics: metrics,
      anchors: anchors,
    );
  }

  /// 围绕 `center` 双向执行 Reverse 与 Forward 两条子 Sliver 序列布局。
  ///
  /// Lays out reverse and forward sliver sequences around [center].
  ///
  /// 参数说明 / Parameters:
  /// - [mainExtent]：视口主轴尺寸 / Viewport main-axis dimension.
  /// - [crossExtent]：视口交叉轴尺寸 / Viewport cross-axis dimension.
  /// - [correctedOffset]：当前滚动偏移量 / Corrected scroll offset.
  ///
  /// 返回值 / Returns:
  /// - `double`：子 Sliver 请求的偏移修正量 / Requested scroll correction.
  double _layoutPair(
    double mainExtent,
    double crossExtent,
    double correctedOffset,
  ) {
    _reverseExtent = _forwardExtent = 0.0;
    _overflow = false;
    final double centerOffset = mainExtent * anchor - correctedOffset;
    final double revPaint = clampDouble(centerOffset, 0.0, mainExtent);
    final double fwdPaint = clampDouble(
      mainExtent - centerOffset,
      0.0,
      mainExtent,
    );
    final double fullCache = mainExtent + 2 * _cachePixels;
    final double centerCache = centerOffset + _cachePixels;
    final RenderSliver? revChild = childBefore(center!);
    if (revChild != null) {
      final double res = layoutChildSequence(
        child: revChild,
        scrollOffset: math.max(mainExtent, centerOffset) - mainExtent,
        overlap: 0.0,
        layoutOffset: fwdPaint,
        remainingPaintExtent: revPaint,
        mainAxisExtent: mainExtent,
        crossAxisExtent: crossExtent,
        growthDirection: GrowthDirection.reverse,
        advance: childBefore,
        remainingCacheExtent: clampDouble(centerCache, 0.0, fullCache),
        cacheOrigin: clampDouble(mainExtent - centerOffset, -_cachePixels, 0.0),
      );
      if (res != 0.0) return -res;
    }
    return layoutChildSequence(
      child: center,
      scrollOffset: math.max(0.0, -centerOffset),
      overlap: revChild == null ? math.min(0.0, -centerOffset) : 0.0,
      layoutOffset: centerOffset >= mainExtent ? centerOffset : revPaint,
      remainingPaintExtent: fwdPaint,
      mainAxisExtent: mainExtent,
      crossAxisExtent: crossExtent,
      growthDirection: GrowthDirection.forward,
      advance: childAfter,
      remainingCacheExtent: clampDouble(
        fullCache - centerCache,
        0.0,
        fullCache,
      ),
      cacheOrigin: clampDouble(centerOffset, -_cachePixels, 0.0),
    );
  }
}
