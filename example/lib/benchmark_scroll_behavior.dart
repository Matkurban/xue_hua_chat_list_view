import 'dart:ui';

import 'package:material_ui/material_ui.dart';

/// 支持在 Web 与桌面浏览器上同时使用触控、鼠标左键拖拽与触控板滚动的跨平台滚动行为。
///
/// Cross-platform [MaterialScrollBehavior] enabling touch, mouse drag, stylus,
/// and trackpad scrolling in the web and desktop benchmark playground.
class BenchmarkScrollBehavior extends MaterialScrollBehavior {
  /// 创建跨平台压测滚动行为实例。
  ///
  /// Creates a [BenchmarkScrollBehavior] instance.
  const BenchmarkScrollBehavior();

  /// 允许触发拖拽手势滚动的输入设备类型集合（含桌面与 Web 鼠标拖拽）。
  ///
  /// Set of pointer device kinds allowed to initiate drag scrolling.
  @override
  Set<PointerDeviceKind> get dragDevices => const <PointerDeviceKind>{
    PointerDeviceKind.touch,
    PointerDeviceKind.mouse,
    PointerDeviceKind.trackpad,
    PointerDeviceKind.stylus,
    PointerDeviceKind.invertedStylus,
    PointerDeviceKind.unknown,
  };
}
