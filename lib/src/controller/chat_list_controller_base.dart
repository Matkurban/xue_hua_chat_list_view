import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import '../animation/chat_animation_burst_gate.dart';
import '../animation/chat_highlight_driver.dart';
import '../config/chat_list_config.dart';
import '../data/chat_item_slot.dart';
import '../data/chat_keyed_differ.dart';
import '../data/chat_slot_store.dart';
import '../enums/chat_scroll_source.dart';
import '../pagination/chat_pagination_coordinator.dart';
import '../rendering/chat_anchor_retainer.dart';
import '../rendering/chat_viewport_behavior_bridge.dart';
import '../rendering/chat_viewport_layout_metrics.dart';
import '../typedefs/chat_item_equality_checker.dart';
import '../typedefs/chat_item_id_mapper.dart';
import '../typedefs/chat_item_timestamp_mapper.dart';
import '../typedefs/chat_items_exposed_callback.dart';
import '../typedefs/chat_page_loader.dart';
import 'chat_controller_mutation_delegate.dart';
import 'chat_exposure_tracker.dart';
import 'chat_scroll_navigator.dart';
import 'chat_unread_tracker.dart';

/// 持有聊天列表核心子协调器、响应式状态监听句柄与帧后几何流水线的控制器抽象基类。
///
/// Abstract base class holding core sub-coordinators, reactive listenables,
/// and the post-frame viewport metrics pipeline for `ChatListController`.
abstract class ChatListControllerBase<T> {
  /// 初始化聊天列表控制器基类及所有底层协调组件。
  ///
  /// Initializes [ChatListControllerBase] and wires internal sub-coordinators.
  ///
  /// 参数说明 / Parameters:
  /// - [idMapper]：唯一 ID 提取函数 / Unique ID extraction mapper.
  /// - [timestampMapper]：可选时间戳提取函数 / Optional timestamp extractor.
  /// - [equalityChecker]：可选快照等价判断函数 / Optional equality checker.
  /// - [config]：列表总配置 / Top-level list configuration.
  /// - [onLoadOlder]：向历史侧分页回调 / Older-history page loader.
  /// - [onLoadNewer]：向最新侧分页回调 / Newer-direction page loader.
  /// - [onItemsExposed]：曝光回执批量回调 / Batched exposed IDs callback.
  /// - [onResolveMissingItemWindow]：缺失目标窗口加载器 / Missing target resolver.
  /// - [burstClock]：可注入测试时钟 / Injectable clock for burst-window tests.
  ChatListControllerBase({
    required ChatItemIdMapper<T> idMapper,
    ChatItemTimestampMapper<T>? timestampMapper,
    ChatItemEqualityChecker<T>? equalityChecker,
    ChatListConfig config = const ChatListConfig(),
    ChatPageLoader<T>? onLoadOlder,
    ChatPageLoader<T>? onLoadNewer,
    ChatItemsExposedCallback? onItemsExposed,
    this.onResolveMissingItemWindow,
    DateTime Function()? burstClock,
  }) : _timestampMapper = timestampMapper,
       _config = config,
       burstGate = ChatAnimationBurstGate(clock: burstClock),
       highlightDriver = ChatHighlightDriver(),
       unreadTracker = ChatUnreadTracker(),
       store = ChatSlotStore<T>(
         idMapper: idMapper,
         timestampMapper: timestampMapper,
         dividerInterval: config.timeGroupingConfig.dividerInterval,
         enableTimeDivider: config.timeGroupingConfig.enableAutoTimeDivider,
       ) {
    exposureTracker = ChatExposureTracker(
      config: config.visibilityConfig,
      onItemsExposed: onItemsExposed,
    );
    viewportBridge = ChatViewportBehaviorBridge(
      anchorRetainer: ChatAnchorRetainer(),
      nearBottomThreshold: config.autoScrollConfig.nearBottomThreshold,
      compensateViewportShrink:
          config.autoScrollConfig.compensateViewportShrink,
      followBottomGrowth: config.autoScrollConfig.followBottomItemGrowth,
      onLayoutMetrics: _onViewportLayoutMetrics,
    );
    pagination = ChatPaginationCoordinator<T>(
      store: store,
      burstGate: burstGate,
      config: config.paginationConfig,
      onLoadOlder: onLoadOlder,
      onLoadNewer: onLoadNewer,
    );
    navigator = ChatScrollNavigator<T>(
      store: store,
      pagination: pagination,
      viewportBridge: viewportBridge,
      onHighlightRequested: highlightItem,
    );
    mutations = ChatControllerMutationDelegate<T>(
      store: store,
      differ: ChatKeyedDiffer<T>(
        idMapper: idMapper,
        equalityChecker: equalityChecker,
      ),
      burstGate: burstGate,
      unreadTracker: unreadTracker,
      exposureTracker: exposureTracker,
      pagination: pagination,
      navigator: navigator,
      viewportBridge: viewportBridge,
    );
  }

  /// 有序响应式消息插槽仓库 / Ordered reactive message slot store.
  final ChatSlotStore<T> store;

  /// 高频洪峰与批量操作动画静默门控器 / Flood and batch animation suppression gate.
  final ChatAnimationBurstGate burstGate;

  /// 目标消息落点脉冲高亮驱动器 / Target landing highlight pulse driver.
  final ChatHighlightDriver highlightDriver;

  /// 未读计数与 `@我` 队列状态追踪器 / Unread counter and `@mention` tracker.
  final ChatUnreadTracker unreadTracker;

  /// 可视比例与驻留防抖曝光统计器 / Dwell-debounced exposure tracker.
  late final ChatExposureTracker exposureTracker;

  /// 双向分页与独立切片状态机协调器 / Bidirectional pagination coordinator.
  late final ChatPaginationCoordinator<T> pagination;

  /// 滚动与 `O(1)` 跳转定位导航执行器 / Scroll and `O(1)` jump navigator.
  late final ChatScrollNavigator<T> navigator;

  /// 渲染视口行为与同帧锚点保位桥接器 / Viewport behavior & anchor bridge.
  late final ChatViewportBehaviorBridge viewportBridge;

  /// 内部数据增删改与切片切换委托执行器 / Internal mutation & window delegate.
  @protected
  late final ChatControllerMutationDelegate<T> mutations;

  /// 跳转目标不在当前内存窗口时按需拉取历史上下文切片的异步回调。
  ///
  /// Optional resolver loading a context slice when jumping to an off-window ID.
  Future<List<T>?> Function(String targetId)? onResolveMissingItemWindow;

  /// 可视区顶部首条消息日期通知器（供悬浮日期胶囊监听）。
  ///
  /// Notifier publishing the timestamp of the top-most visible item.
  final ValueNotifier<DateTime?> topVisibleDateNotifier =
      ValueNotifier<DateTime?>(null);

  /// 当前滚动来源类型通知器。
  ///
  /// Notifier publishing the active [ChatScrollSource].
  final ValueNotifier<ChatScrollSource> scrollSourceNotifier =
      ValueNotifier<ChatScrollSource>(ChatScrollSource.programmatic);

  ChatItemTimestampMapper<T>? _timestampMapper;
  ChatListConfig _config;
  bool _postFrameScheduled = false;
  bool _isDisposed = false;

  /// 控制器是否已被销毁。
  ///
  /// Whether this controller has already been disposed.
  bool get isDisposed => _isDisposed;

  /// 绑定的原生 `ScrollController`。
  ///
  /// Underlying native [ScrollController].
  ScrollController get scrollController => navigator.scrollController;

  /// 当前生效的列表聚合配置。
  ///
  /// Currently active [ChatListConfig].
  ChatListConfig get config => _config;

  /// 触发指定消息插槽的柔和脉冲高亮动画（零兄弟节点重建）。
  ///
  /// Triggers a landing highlight pulse on [id] with zero sibling rebuilds.
  ///
  /// 参数说明 / Parameters:
  /// - [id]：目标消息唯一 ID / Target item unique ID.
  void highlightItem(String id) {
    final ChatItemSlot<T>? slot = store.slotById(id);
    if (slot != null) {
      highlightDriver.trigger<T>(
        slot,
        _config.animationConfig.highlightDuration,
      );
    }
  }

  /// 同步组件层最新传入的配置与分页/曝光回调。
  ///
  /// Synchronizes updated [newConfig] and optional callbacks from widget props.
  ///
  /// 参数说明 / Parameters:
  /// - [newConfig]：最新聚合配置 / Latest chat list configuration.
  /// - [timestampMapper]：可选时间戳提取函数 / Optional timestamp extractor.
  /// - [onLoadOlder]：可选历史侧分页加载器 / Optional older page loader.
  /// - [onLoadNewer]：可选最新侧分页加载器 / Optional newer page loader.
  /// - [onItemsExposed]：可选批量曝光回调 / Optional exposure callback.
  void attachWidgetBindings({
    required ChatListConfig newConfig,
    ChatItemTimestampMapper<T>? timestampMapper,
    ChatPageLoader<T>? onLoadOlder,
    ChatPageLoader<T>? onLoadNewer,
    ChatItemsExposedCallback? onItemsExposed,
  }) {
    _config = newConfig;
    if (timestampMapper != null) _timestampMapper = timestampMapper;
    store.configureTimeGrouping(
      timestampMapper: _timestampMapper,
      dividerInterval: newConfig.timeGroupingConfig.dividerInterval,
      enabled: newConfig.timeGroupingConfig.enableAutoTimeDivider,
    );
    viewportBridge
      ..nearBottomThreshold = newConfig.autoScrollConfig.nearBottomThreshold
      ..compensateViewportShrink =
          newConfig.autoScrollConfig.compensateViewportShrink
      ..followBottomGrowth = newConfig.autoScrollConfig.followBottomItemGrowth;
    pagination.config = newConfig.paginationConfig;
    if (onLoadOlder != null) pagination.onLoadOlder = onLoadOlder;
    if (onLoadNewer != null) pagination.onLoadNewer = onLoadNewer;
    exposureTracker.config = newConfig.visibilityConfig;
    if (onItemsExposed != null) exposureTracker.onItemsExposed = onItemsExposed;
  }

  /// 销毁控制器持有的全部插槽、驱动器、定时器与状态通知器。
  ///
  /// Disposes all owned stores, drivers, timers, and reactive notifiers.
  void dispose() {
    if (_isDisposed) return;
    _isDisposed = true;
    mutations.cancelPendingRemovalTimers();
    highlightDriver.dispose();
    pagination.dispose();
    unreadTracker.dispose();
    exposureTracker.dispose();
    navigator.dispose();
    topVisibleDateNotifier.dispose();
    scrollSourceNotifier.dispose();
    store.dispose();
  }

  /// 接收渲染阶段视口几何结果并合并调度至帧后安全周期消费。
  ///
  /// Captures layout-phase viewport [metrics] and schedules post-frame flushing.
  ///
  /// 参数说明 / Parameters:
  /// - [metrics]：当帧布局收敛后的视口几何快照 / Converged viewport metrics.
  void _onViewportLayoutMetrics(ChatViewportLayoutMetrics metrics) {
    if (_isDisposed) return;
    navigator.latestMetrics = metrics;
    if (_postFrameScheduled) return;
    _postFrameScheduled = true;
    SchedulerBinding.instance.addPostFrameCallback((_) => _flushPostFrame());
  }

  /// 在帧后安全阶段同步更新悬浮日期、曝光防抖、未读消费、触边预加载与中心点归一化。
  ///
  /// Safely processes top date, exposure, unread consumption, and edge preloads
  /// after frame layout finishes.
  void _flushPostFrame() {
    _postFrameScheduled = false;
    final ChatViewportLayoutMetrics? m = navigator.latestMetrics;
    if (_isDisposed || m == null) return;
    if (_timestampMapper != null && m.visibleMetrics.isNotEmpty) {
      final T? topItem = store.itemById(m.visibleMetrics.first.id);
      topVisibleDateNotifier.value = topItem == null
          ? null
          : _timestampMapper!(topItem);
    } else if (m.visibleMetrics.isEmpty) {
      topVisibleDateNotifier.value = null;
    }
    final Set<String> qualifying = exposureTracker.processVisibleMetrics(
      m.visibleMetrics,
    );
    unreadTracker.onViewportVisibilityChanged(
      nearBottom:
          m.distanceFromBottom <= _config.autoScrollConfig.nearBottomThreshold,
      visibleQualifyingIds: qualifying,
    );
    pagination.evaluateEdgePreload(
      distanceFromTop: m.distanceFromTop,
      distanceFromBottom: m.distanceFromBottom,
      isShortList: m.isShortList,
    );
    navigator.normalizeCenterToNewestIfIdleAtBottom();
  }
}
