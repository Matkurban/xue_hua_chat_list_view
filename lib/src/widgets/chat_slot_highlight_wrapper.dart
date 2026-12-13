import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../typedefs/chat_highlight_builder.dart';

/// 仅监听单插槽 `highlightNotifier` 的可定制高亮脉冲视觉遮罩组件（动画期间缓存 `child` 零重建）。
///
/// Customizable highlight pulse wrapper listening exclusively to a single
/// slot's [highlightListenable] while keeping [child] cached without rebuilding.
class ChatSlotHighlightWrapper extends StatelessWidget {
  /// 创建单插槽高亮脉冲包装组件实例。
  ///
  /// Creates a [ChatSlotHighlightWrapper] widget.
  ///
  /// 参数说明 / Parameters:
  /// - [key]：组件标识键 / Optional widget key.
  /// - [highlightListenable]：归一化高亮强度监听源（`0.0..1.0`） /
  ///   Normalized highlight intensity listenable (`0.0..1.0`).
  /// - [child]：被包裹的静态缓存消息子树 / Cached message child widget.
  /// - [highlightBuilder]：可选自定义高亮包装构建器 / Custom highlight builder.
  /// - [highlightColor]：默认脉冲背景色调 / Default highlight tint color.
  /// - [peakAlpha]：峰值高亮不透明度（范围 `0.0..1.0`，默认 `0.24`） /
  ///   Peak highlight alpha multiplier (`0.24` by default).
  /// - [borderRadius]：默认高亮背景圆角 / Default highlight overlay border radius.
  const ChatSlotHighlightWrapper({
    super.key,
    required this.highlightListenable,
    required this.child,
    this.highlightBuilder,
    this.highlightColor = const Color(0xFFF59E0B),
    this.peakAlpha = 0.24,
    this.borderRadius = const BorderRadius.all(Radius.circular(8)),
  }) : assert(peakAlpha >= 0.0 && peakAlpha <= 1.0);

  /// 单条插槽的归一化高亮强度通知源 / Per-slot normalized highlight listenable.
  final ValueListenable<double> highlightListenable;

  /// 被包裹且在脉冲帧动画期间不重复重建的消息内容子树 / Cached item subtree.
  final Widget child;

  /// 可选外部自定义高亮效果构建器 / Optional custom highlight effect builder.
  final ChatHighlightBuilder? highlightBuilder;

  /// 默认高亮脉冲遮罩主色 / Default highlight pulse tint color.
  final Color highlightColor;

  /// 高亮峰值透明度系数 / Maximum alpha reached at highlight intensity `1.0`.
  final double peakAlpha;

  /// 默认高亮遮罩圆角 / Border radius of the default highlight decoration.
  final BorderRadiusGeometry borderRadius;

  /// 构建落点柔和脉冲高亮遮罩或透传原始子树。
  ///
  /// Builds the highlight tint overlay or passes [child] through when idle.
  ///
  /// 参数说明 / Parameters:
  /// - [context]：当前构建上下文 / Active build context.
  ///
  /// 返回值 / Returns:
  /// - `Widget`：带高亮遮罩或原始缓存的子树 / Highlight-wrapped widget.
  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<double>(
      valueListenable: highlightListenable,
      child: child,
      builder: (BuildContext ctx, double intensity, Widget? cachedChild) {
        if (intensity <= 0.001) return cachedChild!;
        if (highlightBuilder != null) {
          return highlightBuilder!(
            ctx,
            AlwaysStoppedAnimation<double>(intensity),
            cachedChild!,
          );
        }
        return DecoratedBox(
          decoration: BoxDecoration(
            color: highlightColor.withValues(
              alpha: (peakAlpha * intensity).clamp(0.0, 1.0),
            ),
            borderRadius: borderRadius,
          ),
          child: cachedChild,
        );
      },
    );
  }
}
