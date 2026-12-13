import 'package:material_ui/material_ui.dart';

/// 跨页面与控制台复用的紧凑指标胶囊标签组件。
///
/// Compact metric badge chip reused across benchmark headers, bubble headers,
/// and telemetry panels.
class BenchmarkMetricChip extends StatelessWidget {
  /// 创建指标胶囊标签组件实例。
  ///
  /// Creates a [BenchmarkMetricChip] widget.
  ///
  /// 参数说明 / Parameters:
  /// - [key]：组件标识键 / Optional widget key.
  /// - [label]：胶囊内显示的文本 / Label string rendered inside the chip.
  /// - [backgroundColor]：背景填充色 / Background fill color.
  /// - [foregroundColor]：文字前景色 / Foreground text color.
  const BenchmarkMetricChip({
    super.key,
    required this.label,
    required this.backgroundColor,
    required this.foregroundColor,
  });

  /// 指标展示文本 / Text displayed inside the badge.
  final String label;

  /// 胶囊背景色 / Background color of the badge.
  final Color backgroundColor;

  /// 文本前景色 / Foreground color of the label text.
  final Color foregroundColor;

  /// 构建紧凑圆角胶囊标签节点。
  ///
  /// Builds the rounded metric badge chip.
  ///
  /// 参数说明 / Parameters:
  /// - [context]：当前构建上下文 / Active build context.
  ///
  /// 返回值 / Returns:
  /// - `Widget`：圆角指标胶囊组件 / Rounded metric badge widget.
  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: const BorderRadius.all(Radius.circular(10)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w600,
            color: foregroundColor,
          ),
        ),
      ),
    );
  }
}
