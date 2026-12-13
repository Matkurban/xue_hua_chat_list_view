import 'package:flutter/widgets.dart';

/// 自定义相邻消息间隔超过阈值时自动插入的时间分隔条构建器签名。
///
/// Builder signature constructing an inline time divider rendered above a
/// message when adjacent timestamps exceed the grouping threshold.
///
/// 参数说明 / Parameters:
/// - [context]：当前构建上下文 / Active build context.
/// - [timestamp]：当前消息的时间戳 / Timestamp of the message below the divider.
///
/// 返回值 / Returns:
/// - `Widget`：渲染时间分组提示的分隔条组件 / Time grouping divider widget.
typedef ChatTimeDividerBuilder = Widget Function(
  BuildContext context,
  DateTime timestamp,
);
