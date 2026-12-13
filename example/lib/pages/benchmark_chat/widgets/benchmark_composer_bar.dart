import 'package:material_ui/material_ui.dart';

import '../benchmark_chat_controller.dart';

/// 底部消息输入栏与可弹起/收起的 `260px` 模拟软键盘表情面板组件。
///
/// Bottom message composer bar paired with a toggleable `260px` simulated
/// soft-keyboard and emoji panel for verifying delta inset push-up.
class BenchmarkComposerBar extends StatefulWidget {
  /// 创建底部消息输入与模拟键盘面板实例。
  ///
  /// Creates a [BenchmarkComposerBar] widget.
  ///
  /// 参数说明 / Parameters:
  /// - [key]：组件标识键 / Optional widget key.
  /// - [controller]：压测主页交互控制器 / Benchmark page controller.
  const BenchmarkComposerBar({super.key, required this.controller});

  /// 压测主页控制器 / Benchmark page controller.
  final BenchmarkChatController controller;

  /// 创建输入栏状态管理对象。
  ///
  /// Creates the mutable [State] for [BenchmarkComposerBar].
  ///
  /// 返回值 / Returns:
  /// - `State<BenchmarkComposerBar>`：输入栏状态对象 / Composer state object.
  @override
  State<BenchmarkComposerBar> createState() => _BenchmarkComposerBarState();
}

/// `BenchmarkComposerBar` 的内部状态类（维护文本输入控制器）。
///
/// State class managing the [TextEditingController] for message composition.
class _BenchmarkComposerBarState extends State<BenchmarkComposerBar> {
  final TextEditingController _textController = TextEditingController();

  /// 销毁文本输入控制器。
  ///
  /// Disposes [_textController].
  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  /// 提交当前输入框文本为自己发送的新消息并清空输入框。
  ///
  /// Submits current text as a self-authored message and clears the input.
  void _submitSelfMessage() {
    final String value = _textController.text.trim();
    if (value.isEmpty) {
      widget.controller.sendMessage('自研零依赖双向视口发送测试 · 观察兄弟气泡 Rebuilds 不变！');
      return;
    }
    widget.controller.sendMessage(value);
    _textController.clear();
  }

  /// 构建底部输入工具栏与模拟软键盘面板。
  ///
  /// Builds the composer bar and optional `260px` simulated keyboard drawer.
  ///
  /// 参数说明 / Parameters:
  /// - [context]：构建上下文 / Active build context.
  ///
  /// 返回值 / Returns:
  /// - `Widget`：底部输入与模拟键盘组合节点 / Composer and keyboard widget.
  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: Color(0xFFFFFFFF),
        border: Border(top: BorderSide(color: Color(0xFFE2E8F0))),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              child: Row(
                children: <Widget>[
                  IconButton(
                    tooltip: '切换模拟 260px 软键盘/表情面板',
                    onPressed: widget.controller.toggleSimulatedKeyboard,
                    icon: Icon(
                      widget.controller.isSimulatedKeyboardOpen
                          ? Icons.keyboard_hide_rounded
                          : Icons.emoji_emotions_outlined,
                      color: const Color(0xFF2563EB),
                    ),
                  ),
                  Expanded(
                    child: TextField(
                      controller: _textController,
                      onSubmitted: (_) => _submitSelfMessage(),
                      decoration: const InputDecoration(
                        hintText: '输入消息或直接点击发送（默认发送压测样本文本）...',
                        isDense: true,
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.all(Radius.circular(20)),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton(
                    onPressed: () => widget.controller.sendMessage(
                      '他人发来实时新消息（离底阅读时自动计入未读且视口 0 跳动）',
                      isSelf: false,
                    ),
                    child: const Text('他人发'),
                  ),
                  const SizedBox(width: 6),
                  FilledButton(
                    onPressed: _submitSelfMessage,
                    child: const Text('发送'),
                  ),
                ],
              ),
            ),
            if (widget.controller.isSimulatedKeyboardOpen)
              Container(
                height: 260,
                width: double.infinity,
                color: const Color(0xFFF1F5F9),
                padding: const EdgeInsets.all(16),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    const Icon(
                      Icons.keyboard_alt_outlined,
                      size: 36,
                      color: Color(0xFF475569),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      '模拟软键盘 / 表情工具面板 (260px)\n'
                      '• 少消息 Top 模式下：未溢出时零位移，溢出时仅精准顶起 H - newViewport\n'
                      '• 满屏贴底模式下：同帧同步补偿滚动偏移，底部消息紧贴输入框\n'
                      '• 在聊天列表上向历史方向真实拖拽即可自动收起本面板！',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12,
                        height: 1.45,
                        color: Color(0xFF334155),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
