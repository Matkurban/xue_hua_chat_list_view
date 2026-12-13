import 'package:xue_hua_chat_list_view/xue_hua_chat_list_view.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/benchmark_message.dart';
import '../../widgets/benchmark_metric_chip.dart';
import 'benchmark_chat_controller.dart';
import 'widgets/benchmark_composer_bar.dart';
import 'widgets/benchmark_control_bar.dart';
import 'widgets/benchmark_message_tile.dart';
import 'widgets/benchmark_telemetry_panel.dart';

/// 企业级全功能可视化聊天列表压测演练主页。
///
/// Enterprise full-scenario interactive benchmark page demonstrating every core
/// capability of `chat_list_view`.
class BenchmarkChatPage extends StatefulWidget {
  /// 创建企业级压测聊天主页实例。
  ///
  /// Creates a [BenchmarkChatPage] widget.
  ///
  /// 参数说明 / Parameters:
  /// - [key]：组件标识键 / Optional widget key.
  const BenchmarkChatPage({super.key});

  /// 创建压测主页内部状态对象。
  ///
  /// Creates the mutable [State] for [BenchmarkChatPage].
  ///
  /// 返回值 / Returns:
  /// - `State<BenchmarkChatPage>`：主页状态实例 / Page state instance.
  @override
  State<BenchmarkChatPage> createState() => _BenchmarkChatPageState();
}

/// `BenchmarkChatPage` 的生命周期状态类（持有并销毁 `BenchmarkChatController`）。
///
/// State class owning and disposing [BenchmarkChatController].
class _BenchmarkChatPageState extends State<BenchmarkChatPage> {
  late final BenchmarkChatController _controller;

  /// 初始化压测主页交互控制器。
  ///
  /// Initializes [_controller] on page mount.
  @override
  void initState() {
    super.initState();
    _controller = BenchmarkChatController();
  }

  /// 页面销毁时释放压测主页控制器与底层列表资源。
  ///
  /// Disposes [_controller] when the page unmounts.
  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// 构建包含状态顶栏、压测动作条、`ChatListView`、遥测浮窗与底部输入面板的完整工作台。
  ///
  /// Builds the complete benchmark workbench layout.
  ///
  /// 参数说明 / Parameters:
  /// - [context]：当前构建上下文 / Active build context.
  ///
  /// 返回值 / Returns:
  /// - `Widget`：压测聊天主页组件树 / Complete benchmark page widget tree.
  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (BuildContext context, _) {
        return Scaffold(
          backgroundColor: const Color(0xFFF1F5F9),
          appBar: AppBar(
            titleSpacing: 12,
            title: const Text(
              'ChatListView Enterprise Benchmark',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
            actions: <Widget>[
              ValueListenableBuilder<ChatWindowMode>(
                valueListenable:
                    _controller.chatController.windowModeListenable,
                builder: (BuildContext ctx, ChatWindowMode mode, _) {
                  final bool isLive = mode == ChatWindowMode.live;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: Center(
                      child: BenchmarkMetricChip(
                        label: isLive ? 'LIVE 实时流' : 'DETACHED 历史切片',
                        backgroundColor: isLive
                            ? const Color(0xFFDCFCE7)
                            : const Color(0xFFFEF3C7),
                        foregroundColor: isLive
                            ? const Color(0xFF166534)
                            : const Color(0xFF92400E),
                      ),
                    ),
                  );
                },
              ),
              IconButton(
                tooltip: '跨百条跳转测试 (msg_5960)',
                onPressed: () => _controller.chatController.animateToId(
                  'msg_5960',
                  alignment: 0.5,
                  highlight: true,
                ),
                icon: const Icon(Icons.bolt_rounded),
              ),
            ],
          ),
          body: Column(
            children: <Widget>[
              BenchmarkControlBar(controller: _controller),
              Expanded(
                child: Stack(
                  fit: StackFit.expand,
                  children: <Widget>[
                    ChatListView<BenchmarkMessage>(
                      controller: _controller.chatController,
                      timestampMapper: (BenchmarkMessage m) => m.timestamp,
                      onReturnToLiveRequested: _controller.returnToLiveFeed,
                      onUserScrollTowardHistory: () {
                        FocusScope.of(context).unfocus();
                        _controller.handleUserScrollTowardHistory();
                      },
                      config: ChatListConfig(
                        shortListGravity: _controller.gravity,
                        showScrollbar: true,
                        padding: const EdgeInsets.symmetric(vertical: 8),
                      ),
                      itemBuilder:
                          (
                            BuildContext ctx,
                            BenchmarkMessage item,
                            ChatItemBuildMeta meta,
                          ) {
                            final int builds = _controller.recordItemBuild(
                              item.id,
                            );
                            return BenchmarkMessageTile(
                              message: item,
                              meta: meta,
                              rebuildCount: builds,
                              controller: _controller,
                            );
                          },
                    ),
                    Positioned(
                      left: 12,
                      bottom: 14,
                      child: BenchmarkTelemetryPanel(controller: _controller),
                    ),
                  ],
                ),
              ),
              BenchmarkComposerBar(controller: _controller),
            ],
          ),
        );
      },
    );
  }
}
