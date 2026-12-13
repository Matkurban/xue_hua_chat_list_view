import 'dart:async';

import 'package:xue_hua_chat_list_view/xue_hua_chat_list_view.dart';

import '../../mock/benchmark_mock_repository.dart';
import '../../models/benchmark_message.dart';
import '../../models/benchmark_message_kind.dart';

/// 驱动万人群洪峰压测、单插槽上传进度刷新、阅后即焚倒计时与 AI 流式回复的定时器执行器。
///
/// Simulation runner driving 10k-group message floods, isolated `0% -> 100%`
/// upload progress ticks, burn-after-reading countdowns, and AI streaming.
class BenchmarkSimulationRunner {
  /// 创建模拟压测任务执行器实例。
  ///
  /// Creates a [BenchmarkSimulationRunner] instance.
  ///
  /// 参数说明 / Parameters:
  /// - [repository]：模拟服务端消息库 / Simulated message repository.
  /// - [chatController]：聊天列表核心控制器 / Target chat list controller.
  BenchmarkSimulationRunner({
    required this.repository,
    required this.chatController,
  });

  /// 模拟消息数据源 / Simulated message repository.
  final BenchmarkMockRepository repository;

  /// 聊天列表控制器 / Target chat list controller.
  final ChatListController<BenchmarkMessage> chatController;

  final List<Timer> _timers = <Timer>[];
  bool _isDisposed = false;

  /// 在 1 秒内高频注入 `100` 条群聊新消息，验证洪峰门控自动熔断动画与离底锚点 `0` 跳动。
  ///
  /// Injects `100` incoming messages within ~1 second to stress-test burst
  /// animation gating, unread accumulation, and off-bottom anchor pinning.
  void startHundredMessageFlood() {
    if (_isDisposed) return;
    if (chatController.windowMode == ChatWindowMode.detached) {
      chatController.returnToLiveWindow(
        latestItems: repository.fetchLatestWindow(),
      );
    }
    var sent = 0;
    late final Timer timer;
    timer = Timer.periodic(const Duration(milliseconds: 10), (_) {
      if (_isDisposed || sent >= 100) {
        timer.cancel();
        _timers.remove(timer);
        return;
      }
      sent += 1;
      final bool isMention = sent == 25 || sent == 75;
      final BenchmarkMessage msg = repository.createLiveMessage(
        text: isMention
            ? '@Me [洪峰 #$sent/100] 万人大群高频消息压测（点击右侧 @ 胶囊可精准定位）'
            : '[洪峰 #$sent/100] 万人群高频刷屏稳帧压测 · 观察在屏气泡零多余重建',
        mentionsMe: isMention,
      );
      chatController.insertBottom(msg, isMention: isMention);
    });
    _timers.add(timer);
  }

  /// 插入一条模拟媒体上传消息并连续刷新进度 `0% -> 100%`（验证兄弟气泡 `0` 重建）。
  ///
  /// Inserts an uploading media item and ticks progress `0% -> 100%` to prove
  /// sibling bubbles remain at `Rebuilds: 1`.
  void startSingleItemProgressSimulation() {
    if (_isDisposed) return;
    final BenchmarkMessage item = repository.createLiveMessage(
      text: '企业级单插槽局部更新压测（4K 视频上传中...）',
      isSelf: true,
      kind: BenchmarkMessageKind.uploadProgress,
      progress: 0.0,
    );
    chatController.insertBottom(item, isSelf: true);

    var step = 0;
    late final Timer timer;
    timer = Timer.periodic(const Duration(milliseconds: 55), (_) {
      if (_isDisposed) {
        timer.cancel();
        return;
      }
      step += 1;
      final double pct = (step / 25).clamp(0.0, 1.0);
      chatController.updateWhere(
        item.id,
        (BenchmarkMessage old) => old.copyWith(
          progress: pct,
          text: pct >= 1.0
              ? '4K 视频上传完成（本气泡刷新 26 次，其余所有兄弟气泡 Rebuilds 保持不变！）'
              : '企业级单插槽局部更新压测（上传进度 ${(pct * 100).round()}%）',
        ),
      );
      if (step >= 25) {
        timer.cancel();
        _timers.remove(timer);
      }
    });
    _timers.add(timer);
  }

  /// 插入一条 `5` 秒阅后即焚消息，倒计时归零后自动执行高度平滑折叠销毁动画。
  ///
  /// Inserts a 5-second burn-after-reading item that counts down locally and
  /// collapses smoothly upon reaching zero.
  void insertBurnAfterReadingMessage() {
    if (_isDisposed) return;
    final BenchmarkMessage item = repository.createLiveMessage(
      text: '机密阅后即焚消息：倒计时结束后执行平滑高度折叠销毁，兄弟节点 0 重建！',
      kind: BenchmarkMessageKind.burnAfterReading,
      burnSeconds: 5,
    );
    chatController.insertBottom(item, isSelf: true);

    var remaining = 5;
    late final Timer timer;
    timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_isDisposed) {
        timer.cancel();
        return;
      }
      remaining -= 1;
      if (remaining <= 0) {
        timer.cancel();
        _timers.remove(timer);
        chatController.removeById(item.id, animate: true);
      } else {
        chatController.updateWhere(
          item.id,
          (BenchmarkMessage old) =>
              old.copyWith(burnRemainingSeconds: remaining),
        );
      }
    });
    _timers.add(timer);
  }

  /// 模拟 AI 大模型逐段流式输出多行长回复（验证近底态下底部气泡持续变高的自动贴底跟随）。
  ///
  /// Simulates multi-line AI token streaming to demonstrate automatic bottom
  /// following as the newest bubble grows taller.
  void startAiStreamingReply() {
    if (_isDisposed) return;
    const chunks = <String>[
      '正在连接自研双向动态锚点渲染引擎...',
      '\n1. 动态 Center 双侧切片：彻底抛弃 shrinkWrap 全量测量；',
      '\n2. 单项独立响应式插槽：单条刷新时兄弟节点严格 0 重建；',
      '\n3. 同帧视觉锚点保位：离底浏览时头尾增删与图片撑高 0.0px 跳动；',
      '\n4. O(1) 单帧重锚点跳转：告别循环 60 次盲翻页逼近！',
      '\n流式输出完毕，全程自动丝滑贴底跟随。',
    ];
    var acc = chunks.first;
    final BenchmarkMessage item = repository.createLiveMessage(
      text: acc,
      kind: BenchmarkMessageKind.aiStreaming,
    );
    chatController.insertBottom(item);

    var idx = 1;
    late final Timer timer;
    timer = Timer.periodic(const Duration(milliseconds: 220), (_) {
      if (_isDisposed || idx >= chunks.length) {
        timer.cancel();
        _timers.remove(timer);
        return;
      }
      acc += chunks[idx];
      idx += 1;
      chatController.updateWhere(
        item.id,
        (BenchmarkMessage old) => old.copyWith(text: acc),
      );
    });
    _timers.add(timer);
  }

  /// 取消并清理所有活动中的压测模拟器计时器。
  ///
  /// Cancels and clears all active simulation timers.
  void dispose() {
    _isDisposed = true;
    for (final Timer t in _timers) {
      t.cancel();
    }
    _timers.clear();
  }
}
