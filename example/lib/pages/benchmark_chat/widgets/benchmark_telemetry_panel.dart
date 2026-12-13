import 'package:material_ui/material_ui.dart';

import '../../../widgets/benchmark_metric_chip.dart';
import '../benchmark_chat_controller.dart';

/// 可展开/收起的实时曝光回执消息 ID 流与真实用户手势上滑日志监控浮窗组件。
///
/// Expandable telemetry overlay streaming batched exposed read-receipt IDs and
/// real user drag-to-dismiss gesture logs in real time.
class BenchmarkTelemetryPanel extends StatelessWidget {
  /// 创建实时遥测监控浮窗组件实例。
  ///
  /// Creates a [BenchmarkTelemetryPanel] widget.
  ///
  /// 参数说明 / Parameters:
  /// - [key]：组件标识键 / Optional widget key.
  /// - [controller]：压测主页交互控制器 / Benchmark page controller.
  const BenchmarkTelemetryPanel({super.key, required this.controller});

  /// 压测主页控制器 / Benchmark page controller.
  final BenchmarkChatController controller;

  /// 构建左下角可折叠的曝光回执与手势识别实时日志浮窗。
  ///
  /// Builds the collapsible bottom-left telemetry inspector card.
  ///
  /// 参数说明 / Parameters:
  /// - [context]：当前构建上下文 / Active build context.
  ///
  /// 返回值 / Returns:
  /// - `Widget`：实时遥测浮窗节点 / Live telemetry overlay widget.
  @override
  Widget build(BuildContext context) {
    final int totalExposed =
        controller.chatController.exposureTracker.exposedIds.length;

    if (!controller.isTelemetryExpanded) {
      return GestureDetector(
        onTap: controller.toggleTelemetryPanel,
        child: DecoratedBox(
          decoration: const BoxDecoration(
            color: Color(0xE60F172A),
            borderRadius: BorderRadius.all(Radius.circular(16)),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                const Icon(
                  Icons.analytics_outlined,
                  size: 14,
                  color: Color(0xFF38BDF8),
                ),
                const SizedBox(width: 6),
                Text(
                  '遥测日志 (已曝光: $totalExposed) ▴',
                  style: const TextStyle(
                    color: Color(0xFFF8FAFC),
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 310, maxHeight: 210),
      child: DecoratedBox(
        decoration: const BoxDecoration(
          color: Color(0xEB0F172A),
          borderRadius: BorderRadius.all(Radius.circular(12)),
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: Color(0x33000000),
              blurRadius: 12,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  BenchmarkMetricChip(
                    label:
                        '已曝光总计: $totalExposed · Epoch: ${controller.chatController.sessionEpoch}',
                    backgroundColor: const Color(0xFF1E293B),
                    foregroundColor: const Color(0xFF38BDF8),
                  ),
                  GestureDetector(
                    onTap: controller.toggleTelemetryPanel,
                    child: const Text(
                      '收起 ▾',
                      style: TextStyle(color: Color(0xFF94A3B8), fontSize: 11),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              const Text(
                '• 已曝光回执流 (Dwell >= 200ms, Fraction >= 0.5):',
                style: TextStyle(
                  color: Color(0xFFBAE6FD),
                  fontSize: 10.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Flexible(
                child: Text(
                  controller.exposedReceiptLog.isEmpty
                      ? '  暂无新增曝光记录'
                      : controller.exposedReceiptLog.take(3).join('\n'),
                  style: const TextStyle(
                    color: Color(0xFFE2E8F0),
                    fontSize: 10.5,
                    height: 1.35,
                  ),
                ),
              ),
              const SizedBox(height: 5),
              const Text(
                '• 真实手势上滑收起面板日志:',
                style: TextStyle(
                  color: Color(0xFFFDE68A),
                  fontSize: 10.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Flexible(
                child: Text(
                  controller.gestureLog.isEmpty
                      ? '  试着弹起模拟键盘后向上滑动聊天列表'
                      : controller.gestureLog.take(2).join('\n'),
                  style: const TextStyle(
                    color: Color(0xFFE2E8F0),
                    fontSize: 10.5,
                    height: 1.35,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
