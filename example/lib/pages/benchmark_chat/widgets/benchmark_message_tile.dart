import 'package:xue_hua_chat_list_view/xue_hua_chat_list_view.dart';
import 'package:material_ui/material_ui.dart';

import '../../../models/benchmark_message.dart';
import '../../../models/benchmark_message_kind.dart';
import '../../../widgets/benchmark_metric_chip.dart';
import '../benchmark_chat_controller.dart';
import 'benchmark_bubble_body.dart';

/// 单条聊天消息渲染行组件（右上角实时展示 `Rebuilds: N` 重建次数计数器角标）。
///
/// Individual chat item row rendering recalled notices or heterogeneous
/// message bubbles with a live `Rebuilds: N` counter badge in the top-right.
class BenchmarkMessageTile extends StatelessWidget {
  /// 创建单条聊天消息渲染行实例。
  ///
  /// Creates a [BenchmarkMessageTile] widget.
  ///
  /// 参数说明 / Parameters:
  /// - [key]：组件标识键 / Optional widget key.
  /// - [message]：消息业务数据模型 / Message payload model.
  /// - [meta]：列表引擎注入的构建元信息 / Engine build metadata.
  /// - [rebuildCount]：该条消息累计 `itemBuilder` 构建次数 / Cumulative rebuilds.
  /// - [controller]：压测主页控制器 / Benchmark page controller.
  const BenchmarkMessageTile({
    super.key,
    required this.message,
    required this.meta,
    required this.rebuildCount,
    required this.controller,
  });

  /// 当前消息数据对象 / Current message payload.
  final BenchmarkMessage message;

  /// 构建元信息（索引、高亮状态等） / Build metadata from `ChatListView`.
  final ChatItemBuildMeta meta;

  /// 该插槽累计触发构建的精确次数 / Exact build count of this item slot.
  final int rebuildCount;

  /// 压测工作台交互控制器 / Benchmark workbench controller.
  final BenchmarkChatController controller;

  /// 构建带头像、昵称、`Rebuilds: N` 实时角标与异构主体的完整消息行。
  ///
  /// Builds the message row with avatar, `Rebuilds: N` badge, and bubble body.
  ///
  /// 参数说明 / Parameters:
  /// - [context]：当前构建上下文 / Active build context.
  ///
  /// 返回值 / Returns:
  /// - `Widget`：单条消息行组件 / Message row widget.
  @override
  Widget build(BuildContext context) {
    if (message.kind == BenchmarkMessageKind.recalled) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 16),
        child: Center(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              DecoratedBox(
                decoration: const BoxDecoration(
                  color: Color(0x14000000),
                  borderRadius: BorderRadius.all(Radius.circular(10)),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 4,
                  ),
                  child: Text(
                    message.text,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: Color(0xFF64748B),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              BenchmarkMetricChip(
                label: 'Rebuilds: $rebuildCount',
                backgroundColor: const Color(0xFFE0E7FF),
                foregroundColor: const Color(0xFF3730A3),
              ),
            ],
          ),
        ),
      );
    }

    final bool isSelf = message.isSelf;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      child: Row(
        mainAxisAlignment: isSelf
            ? MainAxisAlignment.end
            : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          if (!isSelf) ...<Widget>[
            CircleAvatar(
              radius: 16,
              backgroundColor: const Color(0xFFDBEAFE),
              child: Text(
                message.sender.substring(0, 1).toUpperCase(),
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1D4ED8),
                ),
              ),
            ),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: isSelf
                      ? const Color(0xFF2563EB)
                      : const Color(0xFFFFFFFF),
                  borderRadius: BorderRadius.only(
                    topLeft: const Radius.circular(14),
                    topRight: const Radius.circular(14),
                    bottomLeft: Radius.circular(isSelf ? 14 : 4),
                    bottomRight: Radius.circular(isSelf ? 4 : 14),
                  ),
                  boxShadow: const <BoxShadow>[
                    BoxShadow(
                      color: Color(0x12000000),
                      blurRadius: 6,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 9,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Flexible(
                            child: Text(
                              '${message.sender} · ${message.id}',
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: isSelf
                                    ? const Color(0xFFBFDBFE)
                                    : const Color(0xFF64748B),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          if (message.burnRemainingSeconds != null) ...<Widget>[
                            BenchmarkMetricChip(
                              label: '🔥 ${message.burnRemainingSeconds}s',
                              backgroundColor: const Color(0xFFFEE2E2),
                              foregroundColor: const Color(0xFFB91C1C),
                            ),
                            const SizedBox(width: 6),
                          ],
                          BenchmarkMetricChip(
                            label: 'Rebuilds: $rebuildCount',
                            backgroundColor: rebuildCount == 1
                                ? const Color(0xFFDCFCE7)
                                : const Color(0xFFFEF3C7),
                            foregroundColor: rebuildCount == 1
                                ? const Color(0xFF166534)
                                : const Color(0xFF92400E),
                          ),
                        ],
                      ),
                      const SizedBox(height: 5),
                      BenchmarkBubbleBody(
                        message: message,
                        onTapQuote: () {
                          if (message.quotedId != null) {
                            controller.chatController.animateToId(
                              message.quotedId!,
                              alignment: 0.5,
                              highlight: true,
                            );
                          }
                        },
                        onToggleImage: () =>
                            controller.toggleAsyncImageLoaded(message.id),
                        onToggleTranslation: () =>
                            controller.toggleTranslation(message.id),
                        onRecall: () => controller.recallMessage(message.id),
                        onDelete: () => controller.chatController.removeById(
                          message.id,
                          animate: true,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
