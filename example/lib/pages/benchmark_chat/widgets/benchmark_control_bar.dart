import 'package:xue_hua_chat_list_view/xue_hua_chat_list_view.dart';
import 'package:material_ui/material_ui.dart';

import '../benchmark_chat_controller.dart';

/// 顶部企业级压测动作控制台（支持一键切换短列表引力、键盘面板、历史切片、万人群洪峰与局部更新）。
///
/// Top horizontal stress-test action strip controlling short-list gravity,
/// simulated keyboard, detached historical slices, flood bursts, and streaming.
class BenchmarkControlBar extends StatelessWidget {
  /// 创建压测动作控制台组件实例。
  ///
  /// Creates a [BenchmarkControlBar] widget.
  ///
  /// 参数说明 / Parameters:
  /// - [key]：组件标识键 / Optional widget key.
  /// - [controller]：压测主页交互控制器 / Benchmark page controller.
  const BenchmarkControlBar({super.key, required this.controller});

  /// 压测主页控制器 / Benchmark page controller.
  final BenchmarkChatController controller;

  /// 构建横向可滚动的一键压测动作按钮栏。
  ///
  /// Builds the horizontally scrollable benchmark action button strip.
  ///
  /// 参数说明 / Parameters:
  /// - [context]：当前构建上下文 / Active build context.
  ///
  /// 返回值 / Returns:
  /// - `Widget`：压测动作控制台组件 / Benchmark control bar widget.
  @override
  Widget build(BuildContext context) {
    final bool isTop = controller.gravity == ChatShortListGravity.top;

    return DecoratedBox(
      decoration: const BoxDecoration(
        color: Color(0xFFF8FAFC),
        border: Border(bottom: BorderSide(color: Color(0xFFE2E8F0))),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        child: Row(
          children: <Widget>[
            _ControlActionChip(
              label: controller.isShortListMode ? '模式: 3条短列表' : '模式: 6000条完整库',
              active: controller.isShortListMode,
              onPressed: controller.toggleShortListMode,
            ),
            const SizedBox(width: 6),
            _ControlActionChip(
              label: isTop ? '引力: Top(微信置顶)' : '引力: Bottom(TG置底)',
              active: !isTop,
              onPressed: controller.toggleGravity,
            ),
            const SizedBox(width: 6),
            _ControlActionChip(
              label: controller.isSimulatedKeyboardOpen
                  ? '收起模拟键盘 (260px)'
                  : '弹起模拟键盘 (260px)',
              active: controller.isSimulatedKeyboardOpen,
              onPressed: controller.toggleSimulatedKeyboard,
            ),
            const SizedBox(width: 6),
            _ControlActionChip(
              label: '直达5000条前切片 (Detached)',
              active:
                  controller.chatController.windowMode ==
                  ChatWindowMode.detached,
              onPressed: controller.enterHistoricalSearchSlice,
            ),
            const SizedBox(width: 6),
            _ControlActionChip(
              label: '洪峰压测 (1s/100条)',
              onPressed: controller.simulator.startHundredMessageFlood,
            ),
            const SizedBox(width: 6),
            _ControlActionChip(
              label: '单条进度 0->100%',
              onPressed: controller.simulator.startSingleItemProgressSimulation,
            ),
            const SizedBox(width: 6),
            _ControlActionChip(
              label: '5s 阅后即焚',
              onPressed: controller.simulator.insertBurnAfterReadingMessage,
            ),
            const SizedBox(width: 6),
            _ControlActionChip(
              label: 'AI 流式长回复',
              onPressed: controller.simulator.startAiStreamingReply,
            ),
            const SizedBox(width: 6),
            _ControlActionChip(
              label: '注入 @我 消息',
              onPressed: () => controller.sendMessage(
                '@Me 请审阅最新双向动态锚点零重建测试报告！',
                isSelf: false,
                mentionsMe: true,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 仅在 `BenchmarkControlBar` 内多次复用的紧凑压测动作按钮私有组件。
///
/// Private compact action button reused inside [BenchmarkControlBar].
class _ControlActionChip extends StatelessWidget {
  /// 创建压测动作按钮实例。
  ///
  /// Creates a [_ControlActionChip] widget.
  ///
  /// 参数说明 / Parameters:
  /// - [label]：按钮文案 / Button label text.
  /// - [onPressed]：点击回调 / Tap callback.
  /// - [active]：是否处于激活高亮状态 / Whether currently active.
  const _ControlActionChip({
    required this.label,
    required this.onPressed,
    this.active = false,
  });

  /// 按钮文字 / Label string.
  final String label;

  /// 点击事件回调 / Press handler.
  final VoidCallback onPressed;

  /// 是否高亮激活 / Active state flag.
  final bool active;

  /// 构建单个紧凑压测操作胶囊按钮。
  ///
  /// Builds the compact tonal action chip button.
  ///
  /// 参数说明 / Parameters:
  /// - [context]：构建上下文 / Active build context.
  ///
  /// 返回值 / Returns:
  /// - `Widget`：紧凑按钮节点 / Compact button widget.
  @override
  Widget build(BuildContext context) {
    return Material(
      color: active ? const Color(0xFF2563EB) : const Color(0xFFEFF6FF),
      borderRadius: const BorderRadius.all(Radius.circular(16)),
      child: InkWell(
        borderRadius: const BorderRadius.all(Radius.circular(16)),
        onTap: onPressed,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: active ? const Color(0xFFFFFFFF) : const Color(0xFF1D4ED8),
            ),
          ),
        ),
      ),
    );
  }
}
