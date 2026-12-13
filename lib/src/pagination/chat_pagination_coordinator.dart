import 'package:flutter/foundation.dart';

import '../animation/chat_animation_burst_gate.dart';
import '../config/chat_pagination_config.dart';
import '../data/chat_slot_store.dart';
import '../enums/chat_pagination_direction.dart';
import '../enums/chat_pagination_status.dart';
import '../enums/chat_window_mode.dart';
import '../models/chat_page_result.dart';
import '../typedefs/chat_page_loader.dart';

/// 双向分页与历史独立切片窗口（`Live` / `Detached`）状态机协调器。
///
/// Bidirectional pagination and `Live`/`Detached` window coordinator featuring
/// concurrency locks, ID deduplication, soft-empty retries, and epoch isolation.
class ChatPaginationCoordinator<T> {
  /// 创建双向分页与窗口状态机协调器实例。
  ///
  /// Creates a [ChatPaginationCoordinator] instance.
  ///
  /// 参数说明 / Parameters:
  /// - [store]：消息插槽仓库 / Reactive message slot store.
  /// - [burstGate]：批量操作动画静默门控 / Batch animation suppression gate.
  /// - [config]：分页距离与软空页重试配置 / Pagination configuration.
  /// - [onLoadOlder]：向历史侧加载回调 / Older-history page loader.
  /// - [onLoadNewer]：向最新侧加载回调 / Newer-direction page loader.
  ChatPaginationCoordinator({
    required this.store,
    required this.burstGate,
    this.config = const ChatPaginationConfig(),
    this.onLoadOlder,
    this.onLoadNewer,
  });

  /// 关联的消息插槽仓库。
  ///
  /// Associated message slot store.
  final ChatSlotStore<T> store;

  /// 动画洪峰与批量加载静默门控器。
  ///
  /// Animation burst gate suppressing animations during page insertion.
  final ChatAnimationBurstGate burstGate;

  /// 当前会话窗口模式（`live` 或 `detached`）监听通知器。
  ///
  /// Notifier exposing the active [ChatWindowMode] (`live` or `detached`).
  final ValueNotifier<ChatWindowMode> windowModeNotifier =
      ValueNotifier<ChatWindowMode>(ChatWindowMode.live);

  /// 顶部历史方向分页状态通知器。
  ///
  /// Notifier exposing older-direction [ChatPaginationStatus].
  final ValueNotifier<ChatPaginationStatus> olderStatusNotifier =
      ValueNotifier<ChatPaginationStatus>(ChatPaginationStatus.idle);

  /// 底部最新方向分页状态通知器（主要用于 `detached` 历史切片窗口）。
  ///
  /// Notifier exposing newer-direction [ChatPaginationStatus].
  final ValueNotifier<ChatPaginationStatus> newerStatusNotifier =
      ValueNotifier<ChatPaginationStatus>(ChatPaginationStatus.idle);

  /// 分页触边阈值与软空页退避重试配置。
  ///
  /// Edge trigger distance and soft-empty retry configuration.
  ChatPaginationConfig config;

  /// 向更早历史侧分页拉取数据的异步回调。
  ///
  /// Optional asynchronous loader fetching older historical messages.
  ChatPageLoader<T>? onLoadOlder;

  /// 向更新近期侧分页拉取数据的异步回调。
  ///
  /// Optional asynchronous loader fetching newer messages in detached mode.
  ChatPageLoader<T>? onLoadNewer;

  /// 程序化跳转或动画滚动期间挂起自动触边分页的隔离标志。
  ///
  /// Whether automatic edge-triggered preloading is temporarily suspended.
  bool isSuspendedByProgrammaticScroll = false;

  int _epoch = 0;
  Future<void>? _olderInFlight;
  Future<void>? _newerInFlight;
  bool _isDisposed = false;

  /// 当前单调递增的会话世代令牌号（用于拦截并丢弃跨会话过期异步分页结果）。
  ///
  /// Monotonically increasing session epoch token preventing stale pollution.
  int get sessionEpoch => _epoch;

  /// 自增会话世代号并重置所有分页状态与窗口模式（切换会话或进入/退出切片窗口时调用）。
  ///
  /// Increments [sessionEpoch] and resets pagination statuses and window [mode].
  ///
  /// 参数说明 / Parameters:
  /// - [mode]：重置后的目标窗口模式 / Target window mode after reset.
  void bumpEpochAndReset({ChatWindowMode mode = ChatWindowMode.live}) {
    if (_isDisposed) return;
    _epoch += 1;
    _olderInFlight = null;
    _newerInFlight = null;
    windowModeNotifier.value = mode;
    olderStatusNotifier.value = ChatPaginationStatus.idle;
    newerStatusNotifier.value = mode == ChatWindowMode.detached
        ? ChatPaginationStatus.idle
        : ChatPaginationStatus.noMore;
  }

  /// 根据当前视口距首尾边界的像素跨度评估并按需触发静默预加载。
  ///
  /// Evaluates edge distances and triggers directional preloading when eligible.
  ///
  /// 参数说明 / Parameters:
  /// - [distanceFromTop]：距顶部最老历史侧的像素距离 / Pixel distance from top.
  /// - [distanceFromBottom]：距底部最新侧的像素距离 / Pixel distance from bottom.
  /// - [isShortList]：当前是否处于不满一屏的短列表态 / Whether content is short.
  void evaluateEdgePreload({
    required double distanceFromTop,
    required double distanceFromBottom,
    required bool isShortList,
  }) {
    if (_isDisposed || isSuspendedByProgrammaticScroll || isShortList) {
      return;
    }
    if (onLoadOlder != null &&
        olderStatusNotifier.value == ChatPaginationStatus.idle &&
        distanceFromTop <= config.preloadTriggerDistance) {
      loadOlder();
    }
    if (windowModeNotifier.value == ChatWindowMode.detached &&
        onLoadNewer != null &&
        newerStatusNotifier.value == ChatPaginationStatus.idle &&
        distanceFromBottom <= config.preloadTriggerDistance) {
      loadNewer();
    }
  }

  /// 发起向顶部历史侧的分页加载请求（内置并发合并锁、去重与软空页重试）。
  ///
  /// Triggers older-history pagination with concurrency locking and retries.
  ///
  /// 返回值 / Returns:
  /// - `Future<void>`：本次或合并复用中的异步分页完成句柄 / In-flight load future.
  Future<void> loadOlder() {
    if (_isDisposed ||
        onLoadOlder == null ||
        olderStatusNotifier.value == ChatPaginationStatus.noMore) {
      return Future<void>.value();
    }
    if (_olderInFlight != null) {
      return _olderInFlight!;
    }
    final Future<void> task = _runDirectionalLoad(
      ChatPaginationDirection.older,
    );
    _olderInFlight = task;
    return task;
  }

  /// 发起向底部最新侧的分页加载请求（追平最新消息 `hasMore == false` 时自动切回 `live` 模式）。
  ///
  /// Triggers newer-direction pagination in detached mode, auto-promoting back
  /// to `ChatWindowMode.live` once caught up (`hasMore == false`).
  ///
  /// 返回值 / Returns:
  /// - `Future<void>`：本次或合并复用中的异步分页完成句柄 / In-flight load future.
  Future<void> loadNewer() {
    if (_isDisposed ||
        onLoadNewer == null ||
        windowModeNotifier.value != ChatWindowMode.detached ||
        newerStatusNotifier.value == ChatPaginationStatus.noMore) {
      return Future<void>.value();
    }
    if (_newerInFlight != null) {
      return _newerInFlight!;
    }
    final Future<void> task = _runDirectionalLoad(
      ChatPaginationDirection.newer,
    );
    _newerInFlight = task;
    return task;
  }

  /// 销毁协调器并释放全部状态通知器。
  ///
  /// Disposes the coordinator and releases owned [ValueNotifier]s.
  void dispose() {
    if (_isDisposed) return;
    _isDisposed = true;
    _epoch += 1;
    windowModeNotifier.dispose();
    olderStatusNotifier.dispose();
    newerStatusNotifier.dispose();
  }

  /// 执行带世代校验与软空页退避重试的单向分页拉取流程。
  ///
  /// Executes directional fetching with epoch verification and soft-empty retry.
  ///
  /// 参数说明 / Parameters:
  /// - [direction]：请求分页方向 / Target pagination direction.
  ///
  /// 返回值 / Returns:
  /// - `Future<void>`：加载流程结束的异步 Future / Future completing after load.
  Future<void> _runDirectionalLoad(ChatPaginationDirection direction) async {
    final bool isOlder = direction == ChatPaginationDirection.older;
    final ValueNotifier<ChatPaginationStatus> status = isOlder
        ? olderStatusNotifier
        : newerStatusNotifier;
    final ChatPageLoader<T>? loader = isOlder ? onLoadOlder : onLoadNewer;
    if (loader == null) return;

    final int capturedEpoch = _epoch;
    status.value = ChatPaginationStatus.loading;
    try {
      for (var attempt = 0; attempt <= config.maxSoftEmptyRetries; attempt++) {
        final T? cursor = isOlder ? store.oldestItem : store.newestItem;
        final ChatPageResult<T> page = await loader(cursor);
        if (_isDisposed || capturedEpoch != _epoch) return;

        final List<String> added = burstGate.runBatchSuppressed<List<String>>(
          () => isOlder
              ? store.appendOldest(page.items)
              : store.prependNewest(page.items),
        );

        if (added.isNotEmpty) {
          _applyCompletionStatus(direction, status, hasMore: page.hasMore);
          return;
        }
        if (!page.hasMore) {
          _applyCompletionStatus(direction, status, hasMore: false);
          return;
        }
        if (attempt < config.maxSoftEmptyRetries) {
          if (config.softEmptyRetryDelay > Duration.zero) {
            await Future<void>.delayed(config.softEmptyRetryDelay);
          }
          if (_isDisposed || capturedEpoch != _epoch) return;
          continue;
        }
        status.value = ChatPaginationStatus.idle;
        return;
      }
    } catch (_) {
      if (!_isDisposed && capturedEpoch == _epoch) {
        status.value = ChatPaginationStatus.error;
      }
    } finally {
      if (capturedEpoch == _epoch) {
        if (isOlder) {
          _olderInFlight = null;
        } else {
          _newerInFlight = null;
        }
      }
    }
  }

  /// 根据服务端 `hasMore` 更新方向分页状态，并在追平最新流时无感切回 `live` 模式。
  ///
  /// Updates directional status and promotes detached mode to `live` when caught up.
  ///
  /// 参数说明 / Parameters:
  /// - [direction]：完成加载的方向 / Completed pagination direction.
  /// - [status]：对应方向的状态通知器 / Directional status notifier.
  /// - [hasMore]：是否还有后续数据 / Whether more pages exist.
  void _applyCompletionStatus(
    ChatPaginationDirection direction,
    ValueNotifier<ChatPaginationStatus> status, {
    required bool hasMore,
  }) {
    if (!hasMore &&
        direction == ChatPaginationDirection.newer &&
        windowModeNotifier.value == ChatWindowMode.detached) {
      status.value = ChatPaginationStatus.noMore;
      windowModeNotifier.value = ChatWindowMode.live;
      return;
    }
    status.value = hasMore
        ? ChatPaginationStatus.idle
        : ChatPaginationStatus.noMore;
  }
}
