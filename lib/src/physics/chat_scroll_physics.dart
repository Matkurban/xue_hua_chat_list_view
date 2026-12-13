import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// 适配移动端自然弹性/夹紧与桌面端滚轮触控板防越界抖动的跨平台聊天滚动物理特性。
///
/// Cross-platform chat [ScrollPhysics] delivering natural mobile scrolling,
/// short-list zero-overscroll locking, and jitter-free desktop wheel clamping.
class ChatScrollPhysics extends ScrollPhysics {
  /// 创建跨平台聊天列表滚动物理对象。
  ///
  /// Creates a [ChatScrollPhysics] instance.
  ///
  /// 参数说明 / Parameters:
  /// - [enableMobileBouncing]：在 iOS 等弹性平台且内容超出一屏时是否允许边界回弹 /
  ///   Whether to allow edge bouncing on iOS when content exceeds one screen.
  /// - [parent]：父级滚动物理链节点 / Optional parent scroll physics in the chain.
  const ChatScrollPhysics({this.enableMobileBouncing = true, super.parent});

  /// 在内容超出一屏时是否允许移动端（iOS）保留原生边缘回弹手感。
  ///
  /// Whether iOS mobile targets retain native edge bounce when scrollable.
  final bool enableMobileBouncing;

  /// 构建挂载父级物理链后的新 `ChatScrollPhysics` 实例。
  ///
  /// Creates a chained [ChatScrollPhysics] adopting [ancestor] as parent.
  ///
  /// 参数说明 / Parameters:
  /// - [ancestor]：上游祖先滚动物理对象 / Ancestor physics in the chain.
  ///
  /// 返回值 / Returns:
  /// - `ChatScrollPhysics`：组合后的新滚动物理实例 / Chained physics instance.
  @override
  ChatScrollPhysics applyTo(ScrollPhysics? ancestor) {
    return ChatScrollPhysics(
      enableMobileBouncing: enableMobileBouncing,
      parent: buildParent(ancestor),
    );
  }

  /// 是否允许语义系统执行隐式滚动（无障碍支持开启）。
  ///
  /// Whether accessibility semantics may trigger implicit scrolling.
  @override
  bool get allowImplicitScrolling => true;

  /// 将用户输入滚动增量转换为实际视口像素偏移增量（短列表零溢出、桌面端严格夹紧）。
  ///
  /// Applies physics resistance to a user drag [offset] at [position], locking
  /// short lists against dead-space bounce.
  ///
  /// 参数说明 / Parameters:
  /// - [position]：当前滚动位置度量信息 / Current scroll metrics.
  /// - [offset]：原始用户输入像素增量 / Raw user scroll delta in pixels.
  ///
  /// 返回值 / Returns:
  /// - `double`：施加边界夹紧或阻尼后的有效偏移增量 / Effective scroll delta.
  @override
  double applyPhysicsToUserOffset(ScrollMetrics position, double offset) {
    if (position.maxScrollExtent <= position.minScrollExtent) {
      return 0.0;
    }
    if (_shouldUseBouncing) {
      return const BouncingScrollPhysics().applyPhysicsToUserOffset(
        position,
        offset,
      );
    }
    return const ClampingScrollPhysics().applyPhysicsToUserOffset(
      position,
      offset,
    );
  }

  /// 计算超出有效滚动边界时的硬边界截断条件。
  ///
  /// Applies hard overscroll boundary clamping on desktop and Android targets,
  /// and whenever total content fits within one viewport.
  ///
  /// 参数说明 / Parameters:
  /// - [position]：当前滚动度量状态 / Current scroll metrics.
  /// - [value]：待写入的目标像素位置 / Proposed target pixel offset.
  ///
  /// 返回值 / Returns:
  /// - `double`：需要裁切掉的越界溢出像素值 / Overscroll amount to clamp out.
  @override
  double applyBoundaryConditions(ScrollMetrics position, double value) {
    if (position.maxScrollExtent <= position.minScrollExtent ||
        !_shouldUseBouncing) {
      return const ClampingScrollPhysics().applyBoundaryConditions(
        position,
        value,
      );
    }
    return const BouncingScrollPhysics().applyBoundaryConditions(
      position,
      value,
    );
  }

  /// 创建松手或越界后的惯性物理模拟对象。
  ///
  /// Creates a ballistic scroll [Simulation] upon drag release or edge settle.
  ///
  /// 参数说明 / Parameters:
  /// - [position]：当前滚动度量信息 / Current scroll metrics.
  /// - [velocity]：松手瞬间的初速度（像素/秒） / Initial velocity in px/sec.
  ///
  /// 返回值 / Returns:
  /// - `Simulation?`：物理模拟实例，无需滚动时返回 `null` / Simulation or `null`.
  @override
  Simulation? createBallisticSimulation(
    ScrollMetrics position,
    double velocity,
  ) {
    if (position.maxScrollExtent <= position.minScrollExtent &&
        position.pixels == position.minScrollExtent) {
      return null;
    }
    if (_shouldUseBouncing) {
      return const BouncingScrollPhysics(
        parent: RangeMaintainingScrollPhysics(),
      ).createBallisticSimulation(position, velocity);
    }
    return const ClampingScrollPhysics(parent: RangeMaintainingScrollPhysics())
        .createBallisticSimulation(position, velocity);
  }

  /// 判断当前运行平台是否应启用移动端弹性越界效果（桌面端固定夹紧以防滚轮抖动）。
  ///
  /// Determines whether mobile bouncing behavior is active on the host platform.
  ///
  /// 返回值 / Returns:
  /// - `bool`：仅在开启弹性且运行于 iOS 平台时返回 `true` / `true` on iOS when enabled.
  bool get _shouldUseBouncing =>
      enableMobileBouncing && defaultTargetPlatform == TargetPlatform.iOS;
}
