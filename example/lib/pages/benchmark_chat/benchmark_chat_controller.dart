import 'package:xue_hua_chat_list_view/xue_hua_chat_list_view.dart';
import 'package:flutter/foundation.dart';

import '../../mock/benchmark_mock_repository.dart';
import '../../models/benchmark_message.dart';
import '../../models/benchmark_message_kind.dart';
import 'benchmark_simulation_runner.dart';

/// 企业级聊天压测主页交互状态控制器（管理短列表引力、模拟键盘、历史切片与遥测日志）。
///
/// Controller managing interactive benchmark actions, rebuild counters,
/// simulated keyboard insets, detached slices, and live telemetry logs.
class BenchmarkChatController extends ChangeNotifier {
  /// 创建压测主页控制器并加载默认实时会话窗口。
  ///
  /// Creates a [BenchmarkChatController] initialized with the live window.
  BenchmarkChatController() : repository = BenchmarkMockRepository() {
    chatController = ChatListController<BenchmarkMessage>(
      idMapper: (BenchmarkMessage item) => item.id,
      timestampMapper: (BenchmarkMessage item) => item.timestamp,
      initialItems: repository.fetchLatestWindow(),
      onLoadOlder: _handleLoadOlder,
      onLoadNewer: repository.loadNewerPage,
      onItemsExposed: _handleItemsExposed,
      onResolveMissingItemWindow: (String missingId) async {
        final int seq =
            int.tryParse(missingId.replaceFirst('msg_', '')) ?? 1000;
        return repository.fetchDetachedSliceAround(targetSeq: seq);
      },
    );
    simulator = BenchmarkSimulationRunner(
      repository: repository,
      chatController: chatController,
    );
  }

  /// 模拟 `6,000` 条消息的服务端双向历史库。
  ///
  /// Simulated `6,000`-item server message repository.
  final BenchmarkMockRepository repository;

  /// 核心聊天列表插件控制器。
  ///
  /// Core `chat_list_view` controller instance.
  late final ChatListController<BenchmarkMessage> chatController;

  /// 高频洪峰、进度刷新与 AI 流式模拟器。
  ///
  /// Stress-test and streaming simulation runner.
  late final BenchmarkSimulationRunner simulator;

  final Map<String, int> _buildCountById = <String, int>{};
  final List<String> _exposedReceiptLog = <String>[];
  final List<String> _gestureLog = <String>[];

  ChatShortListGravity _gravity = ChatShortListGravity.top;
  bool _isShortListMode = false;
  bool _isSimulatedKeyboardOpen = false;
  bool _isTelemetryExpanded = false;

  /// 当前短列表对齐引力方向 / Active short-list gravity direction.
  ChatShortListGravity get gravity => _gravity;

  /// 当前是否处于 3 条消息短列表演示模式 / Whether 3-item short-list mode is active.
  bool get isShortListMode => _isShortListMode;

  /// 模拟软键盘当前是否弹起 / Whether the simulated keyboard panel is open.
  bool get isSimulatedKeyboardOpen => _isSimulatedKeyboardOpen;

  /// 模拟键盘占据的视口底部收缩高度 / Simulated bottom panel inset height in pixels.
  double get simulatedBottomInset => _isSimulatedKeyboardOpen ? 260.0 : 0.0;

  /// 底部实时遥测日志面板是否处于展开状态 / Whether telemetry panel is expanded.
  bool get isTelemetryExpanded => _isTelemetryExpanded;

  /// 最近上报的已曝光回执消息 ID 日志流 / Recent exposed read-receipt logs.
  List<String> get exposedReceiptLog =>
      List<String>.unmodifiable(_exposedReceiptLog);

  /// 真实用户向历史侧拖拽触发收起面板的日志流 / Recent user history-drag logs.
  List<String> get gestureLog => List<String>.unmodifiable(_gestureLog);

  /// 记录并返回指定消息 ID 的真实 `itemBuilder` 构建次数（验证兄弟节点 `0` 重建）。
  ///
  /// Increments and returns the real `itemBuilder` invocation count for [id].
  ///
  /// 参数说明 / Parameters:
  /// - [id]：正在构建的消息唯一 ID / Unique ID of the item being built.
  ///
  /// 返回值 / Returns:
  /// - `int`：该消息累计构建次数 / Cumulative build count for [id].
  int recordItemBuild(String id) {
    final int next = (_buildCountById[id] ?? 0) + 1;
    _buildCountById[id] = next;
    return next;
  }

  /// 一键在「短列表 3 条消息模式」与「完整 6,000 条历史库模式」间切换。
  ///
  /// Toggles between the 3-message short-list mode and the full 6,000-item feed.
  void toggleShortListMode() {
    _isShortListMode = !_isShortListMode;
    _buildCountById.clear();
    chatController.resetForNewConversation(
      initialItems: _isShortListMode
          ? repository.fetchShortListSample()
          : repository.fetchLatestWindow(),
    );
    notifyListeners();
  }

  /// 实时切换短列表 `Gravity.top`（微信置顶）与 `Gravity.bottom`（Telegram 置底）。
  ///
  /// Switches short-list gravity between `top` and `bottom` in real time.
  void toggleGravity() {
    _gravity = _gravity == ChatShortListGravity.top
        ? ChatShortListGravity.bottom
        : ChatShortListGravity.top;
    notifyListeners();
  }

  /// 模拟弹起或收起 `260px` 软键盘/表情面板（验证差值顶起与满屏贴底跟随）。
  ///
  /// Toggles the simulated `260px` bottom keyboard/emoji panel.
  void toggleSimulatedKeyboard() {
    _isSimulatedKeyboardOpen = !_isSimulatedKeyboardOpen;
    notifyListeners();
  }

  /// 切换底部实时曝光与手势遥测面板展开/折叠态。
  ///
  /// Toggles expansion of the live exposure & gesture telemetry overlay.
  void toggleTelemetryPanel() {
    _isTelemetryExpanded = !_isTelemetryExpanded;
    notifyListeners();
  }

  /// 模拟从全局搜索直达 `5,000` 条前的历史上下文切片窗口（`ChatWindowMode.detached`）。
  ///
  /// Enters a detached historical search window 5,000 messages back (`msg_1000`).
  void enterHistoricalSearchSlice() {
    _isShortListMode = false;
    _buildCountById.clear();
    final List<BenchmarkMessage> slice = repository.fetchDetachedSliceAround(
      targetSeq: 1000,
    );
    chatController.enterDetachedWindow(
      items: slice,
      anchorId: 'msg_1000',
      alignment: 0.5,
      highlight: true,
    );
    notifyListeners();
  }

  /// 从历史独立切片窗口一键返回最新实时消息流窗口。
  ///
  /// Returns from detached historical window back to the live latest feed.
  void returnToLiveFeed() {
    _buildCountById.clear();
    chatController.returnToLiveWindow(
      latestItems: repository.fetchLatestWindow(),
      highlightNewest: true,
    );
    notifyListeners();
  }

  /// 发送一条当前用户文本消息或注入一条他人 `@我` 消息。
  ///
  /// Sends a local user message or injects an incoming peer message.
  ///
  /// 参数说明 / Parameters:
  /// - [text]：消息正文 / Message text content.
  /// - [isSelf]：是否为自己发送 / Whether sent by local user.
  /// - [mentionsMe]：是否标记为 `@我` / Whether mentioning local user.
  void sendMessage(String text, {bool isSelf = true, bool mentionsMe = false}) {
    final String trimmed = text.trim();
    if (trimmed.isEmpty) return;
    if (chatController.windowMode == ChatWindowMode.detached && isSelf) {
      returnToLiveFeed();
    }
    final BenchmarkMessage item = repository.createLiveMessage(
      text: trimmed,
      isSelf: isSelf,
      mentionsMe: mentionsMe,
    );
    if (chatController.windowMode == ChatWindowMode.detached) {
      return;
    }
    chatController.insertBottom(item, isSelf: isSelf, isMention: mentionsMe);
  }

  /// 切换指定消息的 AI 译文卡片展开/收起状态（原地平滑形变 + 离底阅读零跳动）。
  ///
  /// Toggles AI translation card expansion on [id] in-place.
  ///
  /// 参数说明 / Parameters:
  /// - [id]：目标消息 ID / Target message ID.
  void toggleTranslation(String id) {
    chatController.updateWhere(
      id,
      (BenchmarkMessage m) =>
          m.copyWith(isTranslationExpanded: !m.isTranslationExpanded),
    );
  }

  /// 模拟指定异步图片消息完成网络解码并撑高尺寸（验证离底阅读视口 `0.0px` 跳动）。
  ///
  /// Simulates async network image resolution expanding [id]'s height.
  ///
  /// 参数说明 / Parameters:
  /// - [id]：目标异步图片消息 ID / Target async image item ID.
  void toggleAsyncImageLoaded(String id) {
    chatController.updateWhere(
      id,
      (BenchmarkMessage m) => m.copyWith(imageLoaded: !m.imageLoaded),
    );
  }

  /// 将指定消息原地撤回为单行系统撤回提示（验证原地变矮过渡与上方历史锚点保位）。
  ///
  /// Recalls [id] in-place, morphing it into a single-line recall notice.
  ///
  /// 参数说明 / Parameters:
  /// - [id]：待撤回消息 ID / Target message ID to recall.
  void recallMessage(String id) {
    chatController.updateWhere(
      id,
      (BenchmarkMessage m) => m.copyWith(
        kind: BenchmarkMessageKind.recalled,
        text: '${m.sender} 撤回了一条消息 / Message recalled',
      ),
    );
  }

  /// 响应真实用户手势上滑向历史浏览：自动优雅收起模拟键盘并打印手势识别日志。
  ///
  /// Dismisses simulated keyboard and logs event on real user history drag.
  void handleUserScrollTowardHistory() {
    final DateTime now = DateTime.now();
    final String time =
        '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}:${now.second.toString().padLeft(2, '0')}';
    final bool closedPanel = _isSimulatedKeyboardOpen;
    _isSimulatedKeyboardOpen = false;
    _gestureLog.insert(
      0,
      closedPanel ? '[$time] 真实手势上滑 -> 已自动收起底部面板' : '[$time] 真实手势上滑浏览历史',
    );
    if (_gestureLog.length > 20) _gestureLog.removeLast();
    notifyListeners();
  }

  /// 释放压测模拟器与底层聊天控制器资源。
  ///
  /// Disposes simulation timers and the underlying chat controller.
  @override
  void dispose() {
    simulator.dispose();
    chatController.dispose();
    super.dispose();
  }

  /// 代理处理向历史侧分页请求（短列表演示模式下直接返回无更多历史）。
  ///
  /// Delegates older-page loading, returning empty terminal result in short mode.
  ///
  /// 参数说明 / Parameters:
  /// - [cursor]：当前最旧游标消息 / Current oldest cursor item.
  ///
  /// 返回值 / Returns:
  /// - `Future<ChatPageResult<BenchmarkMessage>>`：分页结果 / Page load result.
  Future<ChatPageResult<BenchmarkMessage>> _handleLoadOlder(
    BenchmarkMessage? cursor,
  ) {
    if (_isShortListMode) {
      return Future<ChatPageResult<BenchmarkMessage>>.value(
        const ChatPageResult<BenchmarkMessage>.empty(),
      );
    }
    return repository.loadOlderPage(cursor);
  }

  /// 记录渲染层驻留防抖上报的新增已曝光消息回执批次。
  ///
  /// Records newly dwell-confirmed exposed item ID batches into telemetry log.
  ///
  /// 参数说明 / Parameters:
  /// - [exposedIds]：本批次确认曝光的消息 ID 列表 / Exposed message IDs batch.
  void _handleItemsExposed(List<String> exposedIds) {
    _exposedReceiptLog.insert(
      0,
      'Batch(${exposedIds.length}): ${exposedIds.take(5).join(', ')}${exposedIds.length > 5 ? '...' : ''}',
    );
    if (_exposedReceiptLog.length > 24) _exposedReceiptLog.removeLast();
    notifyListeners();
  }
}
