import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../../enums/chat_pagination_status.dart';
import '../painters/chat_arc_spinner_painter.dart';

/// 顶部历史侧或底部最新侧双向分页微加载与错误重试可定制指示器组件。
///
/// Customizable compact edge pagination loading spinner and tap-to-retry
/// indicator widget.
class ChatEdgeLoadingIndicator extends StatefulWidget {
  /// 创建边缘分页加载指示器实例。
  ///
  /// Creates a [ChatEdgeLoadingIndicator] widget.
  ///
  /// 参数说明 / Parameters:
  /// - [key]：组件标识键 / Optional widget key.
  /// - [statusListenable]：对应方向的分页状态监听源 / Directional status listenable.
  /// - [onRetry]：加载失败时点击重试的回调 / Retry callback when in error state.
  /// - [errorLabel]：错误态提示文案（默认英文 `'Failed to load · Tap to retry'`） /
  ///   Retry label text (`'Failed to load · Tap to retry'` by default).
  /// - [accentColor]：圆弧与默认错误文字主色调 / Primary accent color.
  /// - [backgroundColor]：加载态胶囊背景色 / Loading spinner pill background color.
  /// - [errorBackgroundColor]：错误态胶囊背景色 / Error pill background color.
  /// - [borderRadius]：胶囊圆角半径 / Pill border radius.
  /// - [padding]：加载态圆弧内边距 / Inner padding around spinner.
  /// - [errorPadding]：错误态文本内边距 / Inner padding around error label.
  /// - [errorTextStyle]：可选错误文本样式覆盖 / Optional error text style override.
  /// - [spinnerSize]：旋转圆弧正方形尺寸 / Square spinner size in pixels.
  /// - [strokeWidth]：圆弧线条粗细 / Spinner arc stroke width.
  /// - [boxShadow]：加载态胶囊阴影 / Optional box shadow list.
  const ChatEdgeLoadingIndicator({
    super.key,
    required this.statusListenable,
    this.onRetry,
    this.errorLabel = 'Failed to load · Tap to retry',
    this.accentColor = const Color(0xFF2563EB),
    this.backgroundColor = const Color(0xEBFFFFFF),
    this.errorBackgroundColor = const Color(0xFFFEF2F2),
    this.borderRadius = const BorderRadius.all(Radius.circular(14)),
    this.padding = const EdgeInsets.all(6),
    this.errorPadding = const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
    this.errorTextStyle,
    this.spinnerSize = 16.0,
    this.strokeWidth = 2.0,
    this.boxShadow = const <BoxShadow>[
      BoxShadow(color: Color(0x18000000), blurRadius: 6, offset: Offset(0, 2)),
    ],
  });

  /// 绑定的单方向分页状态监听句柄 / Directional [ChatPaginationStatus] listenable.
  final ValueListenable<ChatPaginationStatus> statusListenable;

  /// `error` 状态下点击重试回调 / Optional retry callback on error tap.
  final VoidCallback? onRetry;

  /// 错误态重试文案 / Label displayed when status is [ChatPaginationStatus.error].
  final String errorLabel;

  /// 圆弧与默认提示主题色 / Primary accent color for spinner and text.
  final Color accentColor;

  /// 加载态胶囊背景色 / Background color of the loading spinner capsule.
  final Color backgroundColor;

  /// 错误态胶囊背景色 / Background color of the error retry capsule.
  final Color errorBackgroundColor;

  /// 胶囊圆角配置 / Border radius for loading and error capsules.
  final BorderRadiusGeometry borderRadius;

  /// 加载圆弧内边距 / Padding around the loading spinner.
  final EdgeInsetsGeometry padding;

  /// 错误提示内边距 / Padding around the error text label.
  final EdgeInsetsGeometry errorPadding;

  /// 可选错误文本样式覆盖 / Optional error label text style override.
  final TextStyle? errorTextStyle;

  /// 圆弧正方形像素尺寸 / Square dimension of the spinner in pixels.
  final double spinnerSize;

  /// 圆弧描边宽度 / Stroke width of the spinner arc.
  final double strokeWidth;

  /// 加载胶囊阴影列表 / Box shadows applied to the loading capsule.
  final List<BoxShadow>? boxShadow;

  /// 创建对应的内部动画状态对象。
  ///
  /// Creates the mutable [State] for [ChatEdgeLoadingIndicator].
  ///
  /// 返回值 / Returns:
  /// - `State<ChatEdgeLoadingIndicator>`：组件状态实例 / State object.
  @override
  State<ChatEdgeLoadingIndicator> createState() =>
      _ChatEdgeLoadingIndicatorState();
}

/// `ChatEdgeLoadingIndicator` 的动画状态管理类（仅在 `loading` 态启动旋转 Ticker）。
///
/// State class managing the rotation [AnimationController] strictly while
/// [ChatPaginationStatus.loading] is active.
class _ChatEdgeLoadingIndicatorState extends State<ChatEdgeLoadingIndicator>
    with SingleTickerProviderStateMixin {
  late final AnimationController _spinController;

  /// 初始化旋转控制器并绑定分页状态监听。
  ///
  /// Initializes the spinner controller and attaches status listener.
  @override
  void initState() {
    super.initState();
    _spinController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 850),
    );
    widget.statusListenable.addListener(_syncSpinner);
    _syncSpinner();
  }

  /// 当外部传入的监听句柄变化时重新绑定监听。
  ///
  /// Rebinds the status listener when [oldWidget] updates.
  ///
  /// 参数说明 / Parameters:
  /// - [oldWidget]：更新前的旧组件配置 / Previous widget configuration.
  @override
  void didUpdateWidget(ChatEdgeLoadingIndicator oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.statusListenable != widget.statusListenable) {
      oldWidget.statusListenable.removeListener(_syncSpinner);
      widget.statusListenable.addListener(_syncSpinner);
      _syncSpinner();
    }
  }

  /// 解绑监听并销毁动画控制器以杜绝 Ticker 泄漏。
  ///
  /// Detaches listeners and disposes [_spinController].
  @override
  void dispose() {
    widget.statusListenable.removeListener(_syncSpinner);
    _spinController.dispose();
    super.dispose();
  }

  /// 根据当前分页状态按需启停圆弧旋转动画。
  ///
  /// Starts or stops the rotation animation based on active pagination status.
  void _syncSpinner() {
    if (widget.statusListenable.value == ChatPaginationStatus.loading) {
      if (!_spinController.isAnimating) _spinController.repeat();
    } else if (_spinController.isAnimating) {
      _spinController.stop();
    }
  }

  /// 构建边缘微加载胶囊或点击重试提示组件。
  ///
  /// Builds the compact spinner capsule or error retry pill.
  ///
  /// 参数说明 / Parameters:
  /// - [context]：构建上下文 / Active build context.
  ///
  /// 返回值 / Returns:
  /// - `Widget`：状态对应的指示器节点 / Indicator widget for current status.
  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ChatPaginationStatus>(
      valueListenable: widget.statusListenable,
      builder: (BuildContext context, ChatPaginationStatus status, _) {
        if (status == ChatPaginationStatus.loading) {
          return DecoratedBox(
            decoration: BoxDecoration(
              color: widget.backgroundColor,
              borderRadius: widget.borderRadius,
              boxShadow: widget.boxShadow,
            ),
            child: Padding(
              padding: widget.padding,
              child: AnimatedBuilder(
                animation: _spinController,
                builder: (BuildContext context, _) {
                  return CustomPaint(
                    size: Size.square(widget.spinnerSize),
                    painter: ChatArcSpinnerPainter(
                      progress: _spinController.value,
                      color: widget.accentColor,
                      strokeWidth: widget.strokeWidth,
                    ),
                  );
                },
              ),
            ),
          );
        }
        if (status == ChatPaginationStatus.error) {
          final TextStyle style = TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w500,
            color: widget.accentColor,
          ).merge(widget.errorTextStyle);
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: widget.onRetry,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: widget.errorBackgroundColor,
                borderRadius: widget.borderRadius,
              ),
              child: Padding(
                padding: widget.errorPadding,
                child: Text(widget.errorLabel, style: style),
              ),
            ),
          );
        }
        return const SizedBox.shrink();
      },
    );
  }
}
