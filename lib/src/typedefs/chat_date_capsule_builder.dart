import 'package:flutter/widgets.dart';

/// 自定义滚动时视口顶部悬浮吸顶日期胶囊组件的构建器签名。
///
/// Builder signature constructing a floating sticky date capsule at the top of
/// the viewport while scrolling.
///
/// 参数说明 / Parameters:
/// - [context]：当前构建上下文 / Active build context.
/// - [date]：当前可视区域顶部首条消息对应的时间戳 /
///   Timestamp associated with the top-most visible message in the viewport.
///
/// 返回值 / Returns:
/// - `Widget`：渲染悬浮日期提示的胶囊组件 / Floating date capsule widget.
typedef ChatDateCapsuleBuilder = Widget Function(
  BuildContext context,
  DateTime date,
);
