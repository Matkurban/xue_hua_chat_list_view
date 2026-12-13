import '../typedefs/chat_item_timestamp_mapper.dart';
import '../utils/chat_date_formatter.dart';
import 'chat_item_slot.dart';

/// 维护消息插槽自动时间分隔条与友好时间文本的增量计算辅助器。
///
/// Incremental helper computing automatic inline time-divider flags and
/// formatted timestamp strings across adjacent [ChatItemSlot] neighbors.
class ChatTimeGroupingHelper<T> {
  /// 创建时间分组增量计算辅助器实例。
  ///
  /// Creates a [ChatTimeGroupingHelper] instance.
  ///
  /// 参数说明 / Parameters:
  /// - [timestampMapper]：可选消息时间戳提取函数 / Optional timestamp extractor.
  /// - [dividerInterval]：触发时间分隔条的最小间隔 / Minimum divider gap duration.
  /// - [enabled]：是否开启自动时间分隔条计算 / Whether auto time dividers are active.
  ChatTimeGroupingHelper({
    this.timestampMapper,
    this.dividerInterval = const Duration(minutes: 5),
    this.enabled = true,
  });

  /// 从业务消息提取发送时间戳的可选映射器。
  ///
  /// Optional mapper extracting [DateTime] from a domain item.
  ChatItemTimestampMapper<T>? timestampMapper;

  /// 相邻消息触发时间分隔条的最小间隔跨度。
  ///
  /// Minimum duration gap between neighbors required to display a time divider.
  Duration dividerInterval;

  /// 是否启用自动时间分隔条功能。
  ///
  /// Whether automatic time-divider calculation is enabled.
  bool enabled;

  /// 提取给定消息对象的原始时间戳（未配置映射器时返回 `null`）。
  ///
  /// Extracts the raw [DateTime] for [item], or `null` when unconfigured.
  ///
  /// 参数说明 / Parameters:
  /// - [item]：目标业务消息对象 / Target domain item.
  ///
  /// 返回值 / Returns:
  /// - `DateTime?`：提取出的时间戳或 `null` / Extracted timestamp or `null`.
  DateTime? extractTimestamp(T item) => timestampMapper?.call(item);

  /// 提取并格式化给定消息的时间分隔条文本。
  ///
  /// Extracts and formats the inline divider timestamp string for [item].
  ///
  /// 参数说明 / Parameters:
  /// - [item]：目标业务消息对象 / Target domain item.
  ///
  /// 返回值 / Returns:
  /// - `String?`：格式化后的时间字符串，无时间时返回 `null` /
  ///   Formatted timestamp text, or `null` if unavailable.
  String? formatTimestamp(T item) {
    final DateTime? ts = extractTimestamp(item);
    return ts == null ? null : ChatDateFormatter.formatDividerTime(ts);
  }

  /// 对有序插槽列表在指定闭区间 `[startIndex, endIndex]` 内执行局部时间分隔重算。
  ///
  /// Incrementally recalculates time-divider visibility for slots within the
  /// inclusive range `[startIndex, endIndex]`.
  ///
  /// 参数说明 / Parameters:
  /// - [slots]：仓库完整有序插槽列表（`0` 为最新） / Ordered slot list (`0` newest).
  /// - [startIndex]：起始重算索引（含） / Inclusive start index to refresh.
  /// - [endIndex]：结束重算索引（含） / Inclusive end index to refresh.
  void refreshRange(List<ChatItemSlot<T>> slots, int startIndex, int endIndex) {
    if (slots.isEmpty) {
      return;
    }
    final int safeStart = startIndex.clamp(0, slots.length - 1);
    final int safeEnd = endIndex.clamp(0, slots.length - 1);
    for (int i = safeStart; i <= safeEnd; i++) {
      final ChatItemSlot<T> current = slots[i];
      if (!enabled || timestampMapper == null) {
        current.updateTimeGrouping(showDivider: false);
        continue;
      }
      final DateTime? currentTs = current.timestamp;
      final DateTime? olderTs = (i + 1 < slots.length)
          ? slots[i + 1].timestamp
          : null;
      final bool show = ChatDateFormatter.shouldShowDivider(
        current: currentTs,
        older: olderTs,
        interval: dividerInterval,
      );
      current.updateTimeGrouping(
        showDivider: show,
        formattedTime: currentTs == null
            ? null
            : ChatDateFormatter.formatDividerTime(currentTs),
      );
    }
  }
}
