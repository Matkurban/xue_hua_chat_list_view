import 'package:flutter/widgets.dart';

/// 自定义历史独立切片模式（`ChatWindowMode.detached`）下回到最新消息悬浮横幅构建器签名。
///
/// Builder signature constructing a custom floating banner in detached window
/// mode for returning to the live message stream.
///
/// 参数说明 / Parameters:
/// - [context]：当前构建上下文 / Active build context.
/// - [onReturnToLive]：点击一键切回最新实时消息流窗口的动作回调 /
///   Callback returning the conversation window to the live latest stream.
///
/// 返回值 / Returns:
/// - `Widget`：自定义历史切片提示横幅组件 / Custom detached-mode floating banner.
typedef ChatDetachedOverlayBuilder = Widget Function(
  BuildContext context,
  VoidCallback onReturnToLive,
);
