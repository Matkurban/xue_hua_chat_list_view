import 'package:flutter/widgets.dart';

/// 自定义单条消息入场或折叠退场过渡动画的包装构建器签名。
///
/// Builder signature wrapping an item widget with a custom entry or removal
/// transition animation.
///
/// 参数说明 / Parameters:
/// - [context]：当前构建上下文 / Active build context.
/// - [animation]：过渡动画进度（入场 `0.0 -> 1.0`，退场 `1.0 -> 0.0`） /
///   Transition progress animation (`0.0 -> 1.0` on entry, `1.0 -> 0.0` on exit).
/// - [child]：被包裹的消息条目内容组件 / Cached message item content widget.
///
/// 返回值 / Returns:
/// - `Widget`：应用过渡变换后的组件 / Widget wrapped in the transition effect.
typedef ChatItemTransitionBuilder = Widget Function(
  BuildContext context,
  Animation<double> animation,
  Widget child,
);
