import 'package:xue_hua_chat_list_view/xue_hua_chat_list_view.dart';

import '../models/benchmark_message.dart';
import '../models/benchmark_message_kind.dart';

/// 模拟服务端 `6,000` 条异构历史消息数据库、双向游标分页与历史搜索切片生成器。
///
/// Simulated `6,000`-item server database providing heterogeneous messages,
/// bidirectional cursor pagination, and detached historical search slices.
class BenchmarkMockRepository {
  /// 创建并预生成 `totalHistoryCount` 条确定性异构消息的模拟仓库。
  ///
  /// Creates a [BenchmarkMockRepository] pre-seeded with [totalHistoryCount]
  /// deterministic heterogeneous messages.
  ///
  /// 参数说明 / Parameters:
  /// - [totalHistoryCount]：历史消息库总容量（默认 `6000` 条） /
  ///   Total historical corpus size (`6000` by default).
  BenchmarkMockRepository({this.totalHistoryCount = 6000}) {
    final DateTime baseTime = DateTime(2026, 12, 13, 20, 0);
    for (int seq = 1; seq <= totalHistoryCount; seq++) {
      _ascendingCorpus.add(_generateMessage(seq, baseTime));
    }
    _nextLiveSeq = totalHistoryCount + 1;
  }

  /// 模拟数据库初始历史消息总条数。
  ///
  /// Initial historical message count in the simulated database.
  final int totalHistoryCount;

  final List<BenchmarkMessage> _ascendingCorpus = <BenchmarkMessage>[];
  int _nextLiveSeq = 1;

  /// 获取最新尾页实时消息列表（按统一时序 `0` 为最新返回）。
  ///
  /// Returns the latest [count] messages ordered from newest (`0`) to oldest.
  ///
  /// 参数说明 / Parameters:
  /// - [count]：提取的最新消息数量 / Number of latest messages to retrieve.
  ///
  /// 返回值 / Returns:
  /// - `List<BenchmarkMessage>`：最新消息切片 / Latest message slice.
  List<BenchmarkMessage> fetchLatestWindow({int count = 45}) {
    final int start = (_ascendingCorpus.length - count).clamp(
      0,
      _ascendingCorpus.length,
    );
    return _ascendingCorpus.sublist(start).reversed.toList();
  }

  /// 获取 3 条精简消息用于演示短列表 `Top` / `Bottom` 零 `shrinkWrap` 引力排布。
  ///
  /// Returns 3 compact messages for demonstrating short-list gravity modes.
  ///
  /// 返回值 / Returns:
  /// - `List<BenchmarkMessage>`：3 条短列表演示消息 / 3 short-list sample items.
  List<BenchmarkMessage> fetchShortListSample() {
    final DateTime now = DateTime.now();
    return <BenchmarkMessage>[
      BenchmarkMessage(
        id: 'short_3',
        seq: 3,
        sender: 'Product Lead',
        isSelf: false,
        kind: BenchmarkMessageKind.shortText,
        text: '试试切换顶部 Top（微信置顶）/ Bottom（Telegram 置底）与弹起键盘！',
        timestamp: now,
      ),
      BenchmarkMessage(
        id: 'short_2',
        seq: 2,
        sender: 'Me',
        isSelf: true,
        kind: BenchmarkMessageKind.shortText,
        text: '全程保持惰性 RenderChatViewport，彻底告别 shrinkWrap 全量测量。',
        timestamp: now.subtract(const Duration(minutes: 1)),
      ),
      BenchmarkMessage(
        id: 'short_1',
        seq: 1,
        sender: 'IM Architect',
        isSelf: false,
        kind: BenchmarkMessageKind.shortText,
        text: '欢迎来到企业级零依赖聊天列表压测工作台。',
        timestamp: now.subtract(const Duration(minutes: 8)),
      ),
    ];
  }

  /// 获取围绕指定历史序号（如 5,000 条前 `seq = 1000`）展开的独立搜索上下文切片。
  ///
  /// Extracts a detached historical context slice centered around [targetSeq].
  ///
  /// 参数说明 / Parameters:
  /// - [targetSeq]：目标历史序号 / Target historical sequence number.
  /// - [radius]：前后各携带的上下文条数 / Context radius around [targetSeq].
  ///
  /// 返回值 / Returns:
  /// - `List<BenchmarkMessage>`：按最新到最旧排列的独立上下文切片 /
  ///   Detached context slice ordered newest to oldest.
  List<BenchmarkMessage> fetchDetachedSliceAround({
    int targetSeq = 1000,
    int radius = 18,
  }) {
    final int centerIdx = (targetSeq - 1).clamp(0, _ascendingCorpus.length - 1);
    final int start = (centerIdx - radius).clamp(0, _ascendingCorpus.length);
    final int end = (centerIdx + radius + 1).clamp(0, _ascendingCorpus.length);
    return _ascendingCorpus.sublist(start, end).reversed.toList();
  }

  /// 模拟异步向更早历史侧分页拉取下一页数据。
  ///
  /// Simulates asynchronous pagination loading older messages before [cursor].
  ///
  /// 参数说明 / Parameters:
  /// - [cursor]：当前最旧的一条游标消息 / Current oldest cursor item.
  /// - [pageSize]：单页条数 / Items per page.
  ///
  /// 返回值 / Returns:
  /// - `Future<ChatPageResult<BenchmarkMessage>>`：历史分页拉取结果 /
  ///   Older page result with `hasMore` status.
  Future<ChatPageResult<BenchmarkMessage>> loadOlderPage(
    BenchmarkMessage? cursor, {
    int pageSize = 25,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 140));
    if (cursor == null) {
      return const ChatPageResult<BenchmarkMessage>.empty();
    }
    final int cursorIdx = _ascendingCorpus.indexWhere(
      (BenchmarkMessage m) => m.id == cursor.id,
    );
    if (cursorIdx <= 0) {
      return const ChatPageResult<BenchmarkMessage>.empty();
    }
    final int start = (cursorIdx - pageSize).clamp(0, cursorIdx);
    final List<BenchmarkMessage> slice = _ascendingCorpus
        .sublist(start, cursorIdx)
        .reversed
        .toList();
    return ChatPageResult<BenchmarkMessage>(items: slice, hasMore: start > 0);
  }

  /// 模拟在历史切片模式下异步向最新侧分页拉取下一页数据。
  ///
  /// Simulates asynchronous pagination loading newer messages after [cursor].
  ///
  /// 参数说明 / Parameters:
  /// - [cursor]：当前切片最新一条游标消息 / Current newest cursor item.
  /// - [pageSize]：单页条数 / Items per page.
  ///
  /// 返回值 / Returns:
  /// - `Future<ChatPageResult<BenchmarkMessage>>`：最新方向分页拉取结果 /
  ///   Newer page result (`hasMore: false` once reaching live tail).
  Future<ChatPageResult<BenchmarkMessage>> loadNewerPage(
    BenchmarkMessage? cursor, {
    int pageSize = 25,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 140));
    if (cursor == null) {
      return const ChatPageResult<BenchmarkMessage>.empty();
    }
    final int cursorIdx = _ascendingCorpus.indexWhere(
      (BenchmarkMessage m) => m.id == cursor.id,
    );
    if (cursorIdx < 0 || cursorIdx >= _ascendingCorpus.length - 1) {
      return const ChatPageResult<BenchmarkMessage>.empty();
    }
    final int end = (cursorIdx + 1 + pageSize).clamp(
      0,
      _ascendingCorpus.length,
    );
    final List<BenchmarkMessage> slice = _ascendingCorpus
        .sublist(cursorIdx + 1, end)
        .reversed
        .toList();
    return ChatPageResult<BenchmarkMessage>(
      items: slice,
      hasMore: end < _ascendingCorpus.length,
    );
  }

  /// 生成并追加一条新的实时消息到模拟库末尾。
  ///
  /// Creates and appends a new live message to the simulated server tail.
  ///
  /// 参数说明 / Parameters:
  /// - [text]：消息正文 / Text payload.
  /// - [isSelf]：是否为自己发送 / Whether sent by local user.
  /// - [kind]：消息类型 / Message kind.
  /// - [mentionsMe]：是否 `@我` / Whether mentioning local user.
  /// - [progress]：初始进度 / Initial upload progress.
  /// - [burnSeconds]：阅后即焚初始秒数 / Initial burn-after-reading countdown.
  ///
  /// 返回值 / Returns:
  /// - `BenchmarkMessage`：新创建并入库的消息对象 / Newly created message.
  BenchmarkMessage createLiveMessage({
    required String text,
    bool isSelf = false,
    BenchmarkMessageKind kind = BenchmarkMessageKind.shortText,
    bool mentionsMe = false,
    double progress = 1.0,
    int? burnSeconds,
  }) {
    final int seq = _nextLiveSeq++;
    final BenchmarkMessage msg = BenchmarkMessage(
      id: 'msg_$seq',
      seq: seq,
      sender: isSelf ? 'Me' : 'Member #${seq % 19 + 1}',
      isSelf: isSelf,
      kind: kind,
      text: text,
      timestamp: DateTime.now(),
      translationText: kind == BenchmarkMessageKind.richLongText
          ? 'AI Translation: Zero-shrinkWrap bidirectional dynamic anchor viewport keeps 120fps under load.'
          : null,
      progress: progress,
      burnRemainingSeconds: burnSeconds,
      mentionsMe: mentionsMe,
    );
    _ascendingCorpus.add(msg);
    return msg;
  }

  /// 按序号生成一条确定性异构历史消息（涵盖短文本、长富文本、引用回复与异步图片）。
  ///
  /// Generates a deterministic heterogeneous message for historical [seq].
  ///
  /// 参数说明 / Parameters:
  /// - [seq]：消息递增序号 / Historical sequence number.
  /// - [baseTime]：基准结束时间 / Reference anchor timestamp.
  ///
  /// 返回值 / Returns:
  /// - `BenchmarkMessage`：生成的模拟消息对象 / Generated benchmark message.
  BenchmarkMessage _generateMessage(int seq, DateTime baseTime) {
    final bool isSelf = seq % 4 == 0;
    final DateTime ts = baseTime.subtract(
      Duration(minutes: (totalHistoryCount - seq) * 2),
    );
    final String id = 'msg_$seq';
    if (seq > 25 && seq % 7 == 0) {
      final int targetSeq = (seq - 22).clamp(1, seq - 1);
      return BenchmarkMessage(
        id: id,
        seq: seq,
        sender: isSelf ? 'Me' : 'Alice',
        isSelf: isSelf,
        kind: BenchmarkMessageKind.quoteReply,
        text: '[#$seq] 点击上方引用条可跨消息丝滑定位并触发脉冲高亮！',
        timestamp: ts,
        quotedId: 'msg_$targetSeq',
        quotedPreview: '引用原消息 #$targetSeq：单帧 O(1) 动态重锚点跳转演练',
      );
    }
    if (seq % 6 == 0) {
      return BenchmarkMessage(
        id: id,
        seq: seq,
        sender: 'Design Bot',
        isSelf: false,
        kind: BenchmarkMessageKind.asyncImage,
        text: '[#$seq] 未缓存尺寸高清架构图（点击模拟异步解码撑高 +130px，验证离底阅读 0 跳动）',
        timestamp: ts,
        resolvedImageHeight: 196.0,
      );
    }
    if (seq % 5 == 0) {
      return BenchmarkMessage(
        id: id,
        seq: seq,
        sender: isSelf ? 'Me' : 'Tech Lead',
        isSelf: isSelf,
        kind: BenchmarkMessageKind.richLongText,
        text:
            '[#$seq] 企业级 IM 渲染架构报告：每条消息绑定独立 ChatItemSlot，单条更新时其余可见气泡保持 0 次重建；离底阅读历史时同帧补偿像素差。',
        timestamp: ts,
        translationText:
            'Enterprise IM Architecture [#$seq]: Per-item ChatItemSlot guarantees 0 sibling rebuilds and 0.0px off-bottom anchor drift.',
      );
    }
    return BenchmarkMessage(
      id: id,
      seq: seq,
      sender: isSelf ? 'Me' : 'Peer #${seq % 9 + 1}',
      isSelf: isSelf,
      kind: BenchmarkMessageKind.shortText,
      text: '[#$seq] 高性能零依赖双向聊天消息样本 · 观察右上角 Rebuilds 角标',
      timestamp: ts,
    );
  }
}
