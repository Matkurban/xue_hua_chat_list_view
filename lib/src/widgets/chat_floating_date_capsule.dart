import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../config/chat_time_grouping_config.dart';
import '../typedefs/chat_date_capsule_builder.dart';
import '../utils/chat_date_formatter.dart';

/// 滚动过程中在视口顶部浮现、停止滚动后延时淡出的可定制吸顶日期胶囊组件。
///
/// Customizable floating sticky top date capsule appearing smoothly during
/// scroll activity and automatically fading out after an idle delay.
class ChatFloatingDateCapsule extends StatefulWidget {
  /// 创建顶部悬浮吸顶日期胶囊实例。
  ///
  /// Creates a [ChatFloatingDateCapsule] widget.
  ///
  /// 参数说明 / Parameters:
  /// - [key]：组件标识键 / Optional widget key.
  /// - [dateListenable]：可视区顶部消息日期监听源 / Top visible item date listenable.
  /// - [scrollingListenable]：当前是否正在滚动的监听源 / Active scroll listenable.
  /// - [config]：时间分组与隐藏延时配置 / Time grouping configuration.
  /// - [capsuleBuilder]：可选自定义胶囊构建器 / Optional custom capsule builder.
  /// - [dateFormatter]：可选自定义日期文本格式化器（默认英文 `'Today'` / `'Yesterday'`） /
  ///   Optional date formatter (defaults to [ChatDateFormatter.formatCapsuleDate]).
  /// - [backgroundColor]：默认胶囊背景填充色 / Default capsule background color.
  /// - [textColor]：默认胶囊文本颜色 / Default capsule text color.
  /// - [textStyle]：可选文本样式覆盖 / Optional text style override.
  /// - [borderRadius]：默认胶囊圆角半径 / Default capsule border radius.
  /// - [padding]：默认胶囊内边距 / Default capsule inner padding.
  /// - [boxShadow]：可选阴影列表 / Optional capsule box shadow list.
  /// - [fadeDuration]：显隐淡入淡出过渡时长 / Opacity fade animation duration.
  const ChatFloatingDateCapsule({
    super.key,
    required this.dateListenable,
    required this.scrollingListenable,
    required this.config,
    this.capsuleBuilder,
    this.dateFormatter,
    this.backgroundColor = const Color(0xD91E293B),
    this.textColor = const Color(0xFFFFFFFF),
    this.textStyle,
    this.borderRadius = const BorderRadius.all(Radius.circular(12)),
    this.padding = const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
    this.boxShadow,
    this.fadeDuration = const Duration(milliseconds: 180),
  });

  /// 当前可视区域最顶部消息对应的日期监听句柄 / Top visible item [DateTime] listenable.
  final ValueListenable<DateTime?> dateListenable;

  /// 列表当前是否处于滚动运动态的监听句柄 / Active scrolling state listenable.
  final ValueListenable<bool> scrollingListenable;

  /// 自动隐藏延迟与功能开关配置 / Time grouping visibility and delay config.
  final ChatTimeGroupingConfig config;

  /// 可选外部自定义日期胶囊组件构建器 / Optional custom capsule widget builder.
  final ChatDateCapsuleBuilder? capsuleBuilder;

  /// 可选自定义日期文本格式化回调 / Optional date-to-label formatter callback.
  final String Function(DateTime date)? dateFormatter;

  /// 默认胶囊背景颜色 / Default capsule background fill color.
  final Color backgroundColor;

  /// 默认文字颜色 / Default text color inside the capsule.
  final Color textColor;

  /// 可选文字样式覆盖 / Optional custom text style override.
  final TextStyle? textStyle;

  /// 默认胶囊圆角 / Default capsule border radius.
  final BorderRadiusGeometry borderRadius;

  /// 默认胶囊内边距 / Default inner padding around the date label.
  final EdgeInsetsGeometry padding;

  /// 可选胶囊阴影列表 / Optional box shadows cast by the capsule.
  final List<BoxShadow>? boxShadow;

  /// 淡入淡出动画时长 / Fade-in and fade-out animation duration.
  final Duration fadeDuration;

  /// 创建悬浮日期胶囊状态对象。
  ///
  /// Creates the mutable [State] for [ChatFloatingDateCapsule].
  ///
  /// 返回值 / Returns:
  /// - `State<ChatFloatingDateCapsule>`：组件状态实例 / State object.
  @override
  State<ChatFloatingDateCapsule> createState() =>
      _ChatFloatingDateCapsuleState();
}

/// `ChatFloatingDateCapsule` 的显隐动画与空闲隐藏定时器状态类。
///
/// State class managing fade visibility and idle hide timer for the date capsule.
class _ChatFloatingDateCapsuleState extends State<ChatFloatingDateCapsule> {
  Timer? _hideTimer;
  bool _visible = false;

  /// 注册滚动状态监听。
  ///
  /// Registers listeners on [ChatFloatingDateCapsule.scrollingListenable].
  @override
  void initState() {
    super.initState();
    widget.scrollingListenable.addListener(_onScrollActivityChanged);
  }

  /// 在外部监听句柄变更时重绑监听器。
  ///
  /// Rebinds scroll listeners when [oldWidget] updates.
  ///
  /// 参数说明 / Parameters:
  /// - [oldWidget]：更新前旧组件 / Previous widget configuration.
  @override
  void didUpdateWidget(ChatFloatingDateCapsule oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.scrollingListenable != widget.scrollingListenable) {
      oldWidget.scrollingListenable.removeListener(_onScrollActivityChanged);
      widget.scrollingListenable.addListener(_onScrollActivityChanged);
    }
  }

  /// 销毁挂起的空闲隐藏定时器并解绑监听。
  ///
  /// Cancels any pending hide timer and detaches listeners.
  @override
  void dispose() {
    _hideTimer?.cancel();
    widget.scrollingListenable.removeListener(_onScrollActivityChanged);
    super.dispose();
  }

  /// 滚动开始时立即显现胶囊，滚动结束时启动延时淡出计时器。
  ///
  /// Reveals the capsule when scrolling starts and schedules fade-out on stop.
  void _onScrollActivityChanged() {
    if (!widget.config.enableFloatingDateCapsule) return;
    _hideTimer?.cancel();
    if (widget.scrollingListenable.value) {
      if (!_visible) setState(() => _visible = true);
    } else if (_visible) {
      _hideTimer = Timer(widget.config.floatingCapsuleHideDelay, () {
        if (mounted && _visible) setState(() => _visible = false);
      });
    }
  }

  /// 构建带渐隐过渡与点击穿透保护的悬浮日期胶囊。
  ///
  /// Builds the fade-animated non-interactive floating date capsule.
  ///
  /// 参数说明 / Parameters:
  /// - [context]：构建上下文 / Active build context.
  ///
  /// 返回值 / Returns:
  /// - `Widget`：顶部悬浮日期胶囊节点 / Top floating date capsule widget.
  @override
  Widget build(BuildContext context) {
    if (!widget.config.enableFloatingDateCapsule) {
      return const SizedBox.shrink();
    }
    return ValueListenableBuilder<DateTime?>(
      valueListenable: widget.dateListenable,
      builder: (BuildContext context, DateTime? date, _) {
        if (date == null) return const SizedBox.shrink();
        final String label = widget.dateFormatter != null
            ? widget.dateFormatter!(date)
            : ChatDateFormatter.formatCapsuleDate(date);
        final TextStyle effectiveStyle = TextStyle(
          color: widget.textColor,
          fontSize: 11.5,
          fontWeight: FontWeight.w500,
        ).merge(widget.textStyle);

        return IgnorePointer(
          child: AnimatedOpacity(
            opacity: _visible ? 1.0 : 0.0,
            duration: widget.fadeDuration,
            child: widget.capsuleBuilder != null
                ? widget.capsuleBuilder!(context, date)
                : DecoratedBox(
                    decoration: BoxDecoration(
                      color: widget.backgroundColor,
                      borderRadius: widget.borderRadius,
                      boxShadow: widget.boxShadow,
                    ),
                    child: Padding(
                      padding: widget.padding,
                      child: Text(label, style: effectiveStyle),
                    ),
                  ),
          ),
        );
      },
    );
  }
}
