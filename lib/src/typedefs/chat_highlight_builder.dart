import 'package:flutter/widgets.dart';

/// 自定义跳转目标消息落点高亮脉冲视觉效果的包装构建器签名。
///
/// Builder signature wrapping a target item widget with a custom landing
/// highlight pulse effect.
///
/// 参数说明 / Parameters:
/// - [context]：当前构建上下文 / Active build context.
/// - [animation]：高亮脉冲归一化强度动画（`0.0` 无高亮，`1.0` 峰值高亮） /
///   Normalized highlight intensity animation (`0.0` idle, `1.0` peak).
/// - [child]：被包裹的原始消息组件子树（动画期间保持缓存不重复重建） /
///   Cached message item child subtree wrapped by the highlight effect.
///
/// 返回值 / Returns:
/// - `Widget`：附带高亮遮罩或边框动效的组合组件 / Wrapped widget with highlight effect.
typedef ChatHighlightBuilder = Widget Function(
  BuildContext context,
  Animation<double> animation,
  Widget child,
);
