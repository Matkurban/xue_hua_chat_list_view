/// 零第三方依赖的轻量聊天日期分组比对与友好时间格式化纯工具类。
///
/// Zero-dependency utility providing lightweight chat timestamp grouping checks
/// and human-friendly English date/time formatting.
abstract final class ChatDateFormatter {
  /// 判断两条相邻消息的时间戳差值是否超过指定分组间隔阈值。
  ///
  /// Determines whether two adjacent timestamps differ by at least [interval],
  /// or when an older neighbor does not exist.
  ///
  /// 参数说明 / Parameters:
  /// - [current]：当前消息的时间戳 / Timestamp of the current message.
  /// - [older]：紧邻的上一条更早消息的时间戳（最老一条消息时为 `null`） /
  ///   Timestamp of the immediately older message, or `null` for the oldest item.
  /// - [interval]：触发显示时间分隔条的最小时间跨度 /
  ///   Minimum duration gap required to display a time divider.
  ///
  /// 返回值 / Returns:
  /// - `bool`：当 [current] 非空且为最老消息或时间跨度达标时返回 `true` /
  ///   `true` if [current] is non-null and either has no older item or exceeds [interval].
  static bool shouldShowDivider({
    required DateTime? current,
    required DateTime? older,
    required Duration interval,
  }) {
    if (current == null) {
      return false;
    }
    if (older == null) {
      return true;
    }
    return current.difference(older).abs() >= interval;
  }

  /// 将消息时间戳格式化为聊天时间分隔条文本（当天显示 `HH:mm`，跨天显示 `MM-dd HH:mm` 或含年份）。
  ///
  /// Formats a [timestamp] for inline time dividers (`HH:mm` today,
  /// `MM-dd HH:mm` same year, or `yyyy-MM-dd HH:mm` across years).
  ///
  /// 参数说明 / Parameters:
  /// - [timestamp]：待格式化的消息时间 / Message timestamp to format.
  /// - [now]：可选基准当前时间（便于单元测试注入确定性时钟） /
  ///   Optional reference current time for deterministic formatting in tests.
  ///
  /// 返回值 / Returns:
  /// - `String`：格式化后的紧凑时间分隔文本 / Compact formatted divider label.
  static String formatDividerTime(DateTime timestamp, {DateTime? now}) {
    final DateTime ref = (now ?? DateTime.now()).toLocal();
    final DateTime local = timestamp.toLocal();
    final String hh = local.hour.toString().padLeft(2, '0');
    final String mm = local.minute.toString().padLeft(2, '0');
    if (local.year == ref.year &&
        local.month == ref.month &&
        local.day == ref.day) {
      return '$hh:$mm';
    }
    final String month = local.month.toString().padLeft(2, '0');
    final String day = local.day.toString().padLeft(2, '0');
    if (local.year == ref.year) {
      return '$month-$day $hh:$mm';
    }
    return '${local.year}-$month-$day $hh:$mm';
  }

  /// 将日期格式化为滚动时顶部悬浮日期胶囊文本（默认英文 `Today` / `Yesterday` 或 `yyyy-MM-dd`）。
  ///
  /// Formats a [date] for the floating sticky date capsule (`Today`,
  /// `Yesterday`, or `yyyy-MM-dd`).
  ///
  /// 参数说明 / Parameters:
  /// - [date]：可视区顶部消息对应的日期时间 / Date of the top-most visible item.
  /// - [now]：可选基准当前时间 / Optional reference current date.
  /// - [todayLabel]：当天显示的自定义文案（默认 `'Today'`） /
  ///   Custom label for today (`'Today'` by default).
  /// - [yesterdayLabel]：昨天显示的自定义文案（默认 `'Yesterday'`） /
  ///   Custom label for yesterday (`'Yesterday'` by default).
  ///
  /// 返回值 / Returns:
  /// - `String`：悬浮日期胶囊展示字符串 / Formatted date capsule label.
  static String formatCapsuleDate(
    DateTime date, {
    DateTime? now,
    String todayLabel = 'Today',
    String yesterdayLabel = 'Yesterday',
  }) {
    final DateTime ref = (now ?? DateTime.now()).toLocal();
    final DateTime local = date.toLocal();
    final DateTime refDay = DateTime(ref.year, ref.month, ref.day);
    final DateTime targetDay = DateTime(local.year, local.month, local.day);
    final int dayDiff = refDay.difference(targetDay).inDays;
    if (dayDiff == 0) {
      return todayLabel;
    }
    if (dayDiff == 1) {
      return yesterdayLabel;
    }
    final String month = local.month.toString().padLeft(2, '0');
    final String day = local.day.toString().padLeft(2, '0');
    return '${local.year}-$month-$day';
  }
}
