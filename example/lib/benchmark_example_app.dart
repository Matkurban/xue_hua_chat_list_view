import 'package:material_ui/material_ui.dart';

import 'benchmark_scroll_behavior.dart';
import 'pages/benchmark_chat/benchmark_chat_page.dart';

/// `chat_list_view` Material 3 企业级压测演练场根应用组件。
///
/// Root Material 3 application widget hosting the `chat_list_view` benchmark
/// workbench.
class BenchmarkExampleApp extends StatelessWidget {
  /// 创建示例根应用组件实例。
  ///
  /// Creates a [BenchmarkExampleApp] instance.
  ///
  /// 参数说明 / Parameters:
  /// - [key]：组件标识键 / Optional widget key.
  const BenchmarkExampleApp({super.key});

  /// 构建启用 Material 3 现代配色的根 `MaterialApp`。
  ///
  /// Builds the root [MaterialApp] configured with a Material 3 color scheme.
  ///
  /// 参数说明 / Parameters:
  /// - [context]：当前构建上下文 / Active build context.
  ///
  /// 返回值 / Returns:
  /// - `Widget`：根应用组件树 / Root application widget tree.
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ChatListView Enterprise Benchmark',
      debugShowCheckedModeBanner: false,
      scrollBehavior: const BenchmarkScrollBehavior(),
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: const Color(0xFF2563EB),
        brightness: Brightness.light,
      ),
      home: const BenchmarkChatPage(),
    );
  }
}
