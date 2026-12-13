import 'package:flutter/foundation.dart';

import 'benchmark_message_kind.dart';

/// 示例压测演练场使用的不可变异构聊天消息模型。
///
/// Immutable heterogeneous chat message model powering the benchmark workbench.
@immutable
class BenchmarkMessage {
  /// 创建示例聊天消息实例。
  ///
  /// Creates a [BenchmarkMessage] instance.
  ///
  /// 参数说明 / Parameters:
  /// - [id]：全局唯一消息标识 / Globally unique message ID.
  /// - [seq]：服务端单调递增序列号 / Monotonic server sequence number.
  /// - [sender]：发送者显示昵称 / Sender display name.
  /// - [isSelf]：是否为当前登录用户发送 / Whether sent by local user.
  /// - [kind]：消息异构业务类型 / Heterogeneous message kind.
  /// - [text]：主文本内容 / Primary message text content.
  /// - [timestamp]：消息发送时间 / Message creation timestamp.
  /// - [quotedId]：引用回复目标消息 ID / Optional quoted target message ID.
  /// - [quotedPreview]：引用消息摘要文本 / Optional quoted preview snippet.
  /// - [translationText]：AI 译文文本 / Optional AI translation payload.
  /// - [isTranslationExpanded]：AI 译文卡片是否处于展开态 / Whether translation is open.
  /// - [imageLoaded]：模拟异步图片是否已解码撑开 / Whether async image finished loading.
  /// - [resolvedImageHeight]：异步图片加载完成后的目标高度 / Decoded image height.
  /// - [progress]：发送或上传归一化进度（`0.0..1.0`） / Upload progress (`0.0..1.0`).
  /// - [burnRemainingSeconds]：阅后即焚剩余秒数 / Remaining burn-after-reading seconds.
  /// - [mentionsMe]：是否包含 `@我` 提及标记 / Whether this item mentions local user.
  const BenchmarkMessage({
    required this.id,
    required this.seq,
    required this.sender,
    required this.isSelf,
    required this.kind,
    required this.text,
    required this.timestamp,
    this.quotedId,
    this.quotedPreview,
    this.translationText,
    this.isTranslationExpanded = false,
    this.imageLoaded = false,
    this.resolvedImageHeight = 190.0,
    this.progress = 1.0,
    this.burnRemainingSeconds,
    this.mentionsMe = false,
  });

  /// 消息全局唯一 ID / Globally unique message identifier.
  final String id;

  /// 单调递增消息序号 / Monotonically increasing sequence number.
  final int seq;

  /// 发送者名称 / Display name of the sender.
  final String sender;

  /// 是否由自己发送 / Whether sent by the local user.
  final bool isSelf;

  /// 消息类型 / Heterogeneous message kind.
  final BenchmarkMessageKind kind;

  /// 消息正文内容 / Primary text payload.
  final String text;

  /// 消息时间戳 / Timestamp of the message.
  final DateTime timestamp;

  /// 被引用的原消息 ID / Optional quoted message identifier.
  final String? quotedId;

  /// 被引用的原消息文本摘要 / Optional quoted message preview text.
  final String? quotedPreview;

  /// 可展开的 AI 译文内容 / Optional AI translation content.
  final String? translationText;

  /// AI 译文是否已展开 / Whether the AI translation card is expanded.
  final bool isTranslationExpanded;

  /// 模拟无缓存宽高网络图片是否已完成加载 / Whether async image has loaded.
  final bool imageLoaded;

  /// 图片解码完成后的实际像素高度 / Decoded pixel height of the async image.
  final double resolvedImageHeight;

  /// 上传或发送进度（`0.0..1.0`） / Upload progress ratio (`0.0..1.0`).
  final double progress;

  /// 阅后即焚剩余倒计时秒数 / Remaining seconds before burn-after-reading removal.
  final int? burnRemainingSeconds;

  /// 是否提及当前用户 / Whether local user is `@mentioned`.
  final bool mentionsMe;

  /// 复制并替换指定字段后返回新的不可变消息实例。
  ///
  /// Returns a copy of this [BenchmarkMessage] with specified fields updated.
  ///
  /// 参数说明 / Parameters:
  /// - [kind]：更新后的消息类型 / Updated message kind.
  /// - [text]：更新后的文本 / Updated text content.
  /// - [isTranslationExpanded]：译文展开状态 / Updated translation expansion flag.
  /// - [imageLoaded]：图片加载完成状态 / Updated async image loaded flag.
  /// - [progress]：更新后的上传进度 / Updated upload progress.
  /// - [burnRemainingSeconds]：更新后的倒计时秒数 / Updated burn countdown seconds.
  ///
  /// 返回值 / Returns:
  /// - `BenchmarkMessage`：更新后的新消息实例 / New immutable message instance.
  BenchmarkMessage copyWith({
    BenchmarkMessageKind? kind,
    String? text,
    bool? isTranslationExpanded,
    bool? imageLoaded,
    double? progress,
    int? burnRemainingSeconds,
  }) {
    return BenchmarkMessage(
      id: id,
      seq: seq,
      sender: sender,
      isSelf: isSelf,
      kind: kind ?? this.kind,
      text: text ?? this.text,
      timestamp: timestamp,
      quotedId: quotedId,
      quotedPreview: quotedPreview,
      translationText: translationText,
      isTranslationExpanded:
          isTranslationExpanded ?? this.isTranslationExpanded,
      imageLoaded: imageLoaded ?? this.imageLoaded,
      resolvedImageHeight: resolvedImageHeight,
      progress: progress ?? this.progress,
      burnRemainingSeconds: burnRemainingSeconds ?? this.burnRemainingSeconds,
      mentionsMe: mentionsMe,
    );
  }
}
