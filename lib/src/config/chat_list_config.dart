import 'package:flutter/widgets.dart';

import '../enums/chat_short_list_gravity.dart';
import 'chat_auto_scroll_config.dart';
import 'chat_item_animation_config.dart';
import 'chat_pagination_config.dart';
import 'chat_time_grouping_config.dart';
import 'chat_visibility_config.dart';

/// `ChatListView` 顶层聚合配置模型（整合短列表引力、视口缓存、物理滚动与各子系统配置）。
///
/// Top-level immutable configuration aggregating short-list gravity, viewport
/// cache extent, scroll physics, and sub-engine configurations.
@immutable
class ChatListConfig {
  /// 创建聊天消息列表聚合总配置实例。
  ///
  /// Creates a [ChatListConfig] instance.
  ///
  /// 参数说明 / Parameters:
  /// - [shortListGravity]：消息总高度不满一屏时的对齐方向（默认 `top` 仿微信风格） /
  ///   Layout alignment gravity when total content is shorter than viewport (`top`).
  /// - [cacheExtent]：视口上下两侧预渲染缓存区像素跨度（默认 `300.0`） /
  ///   Offscreen pre-layout cache extent in logical pixels (`300.0`).
  /// - [padding]：聊天列表内边距（默认 `EdgeInsets.zero`） /
  ///   Content padding applied around the chat list (`EdgeInsets.zero`).
  /// - [showScrollbar]：是否渲染原生轻量滚动条（桌面端推荐开启） /
  ///   Whether to wrap the viewport in a raw scrollbar indicator.
  /// - [physics]：自定义滚动物理特性（为 `null` 时自动使用跨平台 `ChatScrollPhysics`） /
  ///   Optional custom scroll physics; defaults to `ChatScrollPhysics` when `null`.
  /// - [autoScrollConfig]：近底判定与新消息自动贴底配置 / Auto-scroll configuration.
  /// - [animationConfig]：单条动画与洪峰熔断门控配置 / Item animation & burst config.
  /// - [visibilityConfig]：可视比例与驻留防抖曝光配置 / Visibility & dwell config.
  /// - [timeGroupingConfig]：自动时间分隔条与悬浮日期胶囊配置 / Time grouping config.
  /// - [paginationConfig]：双向分页预加载与软空页重试配置 / Pagination config.
  const ChatListConfig({
    this.shortListGravity = ChatShortListGravity.top,
    this.cacheExtent = 300.0,
    this.padding = EdgeInsets.zero,
    this.showScrollbar = false,
    this.physics,
    this.autoScrollConfig = const ChatAutoScrollConfig(),
    this.animationConfig = const ChatItemAnimationConfig(),
    this.visibilityConfig = const ChatVisibilityConfig(),
    this.timeGroupingConfig = const ChatTimeGroupingConfig(),
    this.paginationConfig = const ChatPaginationConfig(),
  }) : assert(cacheExtent >= 0.0);

  /// 短列表（内容不足一屏）时的原生零 `shrinkWrap` 排布引力方向。
  ///
  /// Native zero-`shrinkWrap` alignment gravity for short lists.
  final ChatShortListGravity shortListGravity;

  /// 视口首尾两侧预布局缓存像素范围。
  ///
  /// Pre-layout scroll cache extent in logical pixels.
  final double cacheExtent;

  /// 聊天列表区域的四周内边距。
  ///
  /// Padding applied around the scrollable chat list area.
  final EdgeInsets padding;

  /// 是否显示轻量滚动条。
  ///
  /// Whether a scrollbar indicator is displayed beside the viewport.
  final bool showScrollbar;

  /// 可选外部自定义滚动物理属性（默认使用 `ChatScrollPhysics`）。
  ///
  /// Optional custom [ScrollPhysics] override.
  final ScrollPhysics? physics;

  /// 近底判定、自动贴底与视口收缩补偿配置。
  ///
  /// Configuration for near-bottom detection and automatic bottom following.
  final ChatAutoScrollConfig autoScrollConfig;

  /// 条目入场、退场、原地变形、高亮与洪峰降级门控配置。
  ///
  /// Configuration for item animations and high-frequency burst gating.
  final ChatItemAnimationConfig animationConfig;

  /// 可视区面积比例与驻留曝光回执配置。
  ///
  /// Configuration for item visibility fraction and dwell exposure reporting.
  final ChatVisibilityConfig visibilityConfig;

  /// 自动时间分隔条与顶部悬浮吸顶日期胶囊配置。
  ///
  /// Configuration for automatic inline time dividers and floating date capsule.
  final ChatTimeGroupingConfig timeGroupingConfig;

  /// 双向分页触边阈值与软空页重试配置。
  ///
  /// Configuration for directional pagination preloading and soft-empty retries.
  final ChatPaginationConfig paginationConfig;

  /// 复制并替换部分子配置以生成新的总配置实例。
  ///
  /// Returns a copy of this [ChatListConfig] with specified fields replaced.
  ///
  /// 参数说明 / Parameters:
  /// - [shortListGravity]：短列表引力方向 / Short-list gravity direction.
  /// - [cacheExtent]：视口缓存像素跨度 / Viewport cache extent in pixels.
  /// - [padding]：列表内边距 / Padding around list area.
  /// - [showScrollbar]：是否显示滚动条 / Scrollbar visibility toggle.
  /// - [physics]：自定义滚动物理对象 / Custom scroll physics.
  /// - [autoScrollConfig]：自动贴底配置 / Auto-scroll sub-configuration.
  /// - [animationConfig]：动画与洪峰配置 / Animation & burst sub-configuration.
  /// - [visibilityConfig]：曝光统计配置 / Visibility & dwell sub-configuration.
  /// - [timeGroupingConfig]：时间分组配置 / Time grouping sub-configuration.
  /// - [paginationConfig]：双向分页配置 / Pagination sub-configuration.
  ///
  /// 返回值 / Returns:
  /// - `ChatListConfig`：替换指定属性后的新配置实例 / Updated immutable config.
  ChatListConfig copyWith({
    ChatShortListGravity? shortListGravity,
    double? cacheExtent,
    EdgeInsets? padding,
    bool? showScrollbar,
    ScrollPhysics? physics,
    ChatAutoScrollConfig? autoScrollConfig,
    ChatItemAnimationConfig? animationConfig,
    ChatVisibilityConfig? visibilityConfig,
    ChatTimeGroupingConfig? timeGroupingConfig,
    ChatPaginationConfig? paginationConfig,
  }) {
    return ChatListConfig(
      shortListGravity: shortListGravity ?? this.shortListGravity,
      cacheExtent: cacheExtent ?? this.cacheExtent,
      padding: padding ?? this.padding,
      showScrollbar: showScrollbar ?? this.showScrollbar,
      physics: physics ?? this.physics,
      autoScrollConfig: autoScrollConfig ?? this.autoScrollConfig,
      animationConfig: animationConfig ?? this.animationConfig,
      visibilityConfig: visibilityConfig ?? this.visibilityConfig,
      timeGroupingConfig: timeGroupingConfig ?? this.timeGroupingConfig,
      paginationConfig: paginationConfig ?? this.paginationConfig,
    );
  }
}
