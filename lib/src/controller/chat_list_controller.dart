import '../config/chat_list_config.dart';
import '../enums/chat_insert_scroll_policy.dart';
import '../enums/chat_window_mode.dart';
import '../models/chat_unread_state.dart';
import 'chat_list_controller_base.dart';
import 'chat_list_navigation_mixin.dart';

/// 企业级聊天消息列表对外主控制器门面（统一管理数据增删改查、精准跳转、双向分页与状态流）。
///
/// Primary public controller facade managing `O(1)` slot CRUD, instant/animated
/// navigation, bidirectional pagination, detached slices, and status streams.
class ChatListController<T> extends ChatListControllerBase<T>
    with ChatListNavigationMixin<T> {
  /// 创建企业级聊天消息列表控制器实例。
  ///
  /// Creates a [ChatListController] instance.
  ///
  /// 参数说明 / Parameters:
  /// - [idMapper]：从消息对象提取唯一字符串 ID 的函数 / Unique ID mapper.
  /// - [timestampMapper]：可选时间戳提取函数 / Optional timestamp extractor.
  /// - [equalityChecker]：可选快照等价判断函数 / Optional item equality checker.
  /// - [initialItems]：初始消息集合（索引 `0` 为最新） / Initial items (`0` newest).
  /// - [config]：列表聚合配置 / Top-level chat list configuration.
  /// - [onLoadOlder]：向历史侧分页回调 / Older-direction page loader.
  /// - [onLoadNewer]：向最新侧分页回调 / Newer-direction page loader.
  /// - [onItemsExposed]：曝光回执批量回调 / Batched exposed IDs callback.
  /// - [onResolveMissingItemWindow]：缺失目标历史切片加载器 / Missing item resolver.
  /// - [burstClock]：可注入测试时钟 / Injectable clock for burst-window tests.
  ChatListController({
    required super.idMapper,
    super.timestampMapper,
    super.equalityChecker,
    List<T> initialItems = const [],
    super.config = const ChatListConfig(),
    super.onLoadOlder,
    super.onLoadNewer,
    super.onItemsExposed,
    super.onResolveMissingItemWindow,
    super.burstClock,
  }) {
    if (initialItems.isNotEmpty) {
      setInitialItems(initialItems);
    }
  }

  /// 当前仓库中按统一时序排列的只读消息列表快照（`0` 为最新，`length - 1` 为最旧）。
  ///
  /// Unmodifiable ordered list of items (`0` is newest, `length - 1` is oldest).
  List<T> get items => store.items;

  /// 当前窗口内存中的消息总条数。
  ///
  /// Total number of items currently held in the store.
  int get length => store.length;

  /// 当前列表是否为空。
  ///
  /// Whether the store currently contains zero items.
  bool get isEmpty => store.isEmpty;

  /// 当前列表是否包含至少一条消息。
  ///
  /// Whether the store contains at least one item.
  bool get isNotEmpty => store.isNotEmpty;

  /// 当前视口是否位于近底判定阈值内。
  ///
  /// Whether the viewport is currently within the near-bottom threshold.
  bool get isNearBottom => unreadTracker.isNearBottom;

  /// 当前未读消息计数与首条未读状态快照。
  ///
  /// Current immutable [ChatUnreadState] snapshot.
  ChatUnreadState get unreadState => unreadTracker.stateNotifier.value;

  /// 当前待处理 `@我` 消息 ID 队列只读快照。
  ///
  /// Current ordered list of pending `@mention` item IDs.
  List<String> get mentionIds => unreadTracker.mentionIdsNotifier.value;

  /// 当前会话窗口模式（`live` 或 `detached`）。
  ///
  /// Current active [ChatWindowMode] (`live` or `detached`).
  ChatWindowMode get windowMode => pagination.windowModeNotifier.value;

  /// 当前单调递增的会话世代令牌号。
  ///
  /// Monotonically increasing session epoch token.
  int get sessionEpoch => pagination.sessionEpoch;

  /// 当前是否正处于高频刷屏洪峰动画降级熔断状态。
  ///
  /// Whether high-frequency burst suppression is currently active.
  bool get isBurstSuppressingAnimations => burstGate.isSuppressingAnimations;

  /// 通过唯一 ID `O(1)` 查询业务消息对象（不存在返回 `null`）。
  ///
  /// Looks up a domain message item by [id] in `O(1)` time.
  ///
  /// 参数说明 / Parameters:
  /// - [id]：消息唯一 ID / Unique message identifier.
  ///
  /// 返回值 / Returns:
  /// - `T?`：命中的消息对象或 `null` / Found item or `null`.
  T? itemById(String id) => store.itemById(id);

  /// 通过时序索引 `O(1)` 获取对应业务消息对象（`0` 为最新）。
  ///
  /// Retrieves the domain message item at chronological [index] in `O(1)`.
  ///
  /// 参数说明 / Parameters:
  /// - [index]：目标时序索引 / Chronological index (`0` newest).
  ///
  /// 返回值 / Returns:
  /// - `T`：对应索引处的消息对象 / Domain item at [index].
  T itemAt(int index) => store.table.slots[index].item;

  /// 通过唯一 ID `O(1)` 查询当前时序索引（不存在返回 `-1`）。
  ///
  /// Returns the `O(1)` chronological index of [id], or `-1` if absent.
  ///
  /// 参数说明 / Parameters:
  /// - [id]：消息唯一 ID / Unique message identifier.
  ///
  /// 返回值 / Returns:
  /// - `int`：时序下标或 `-1` / Chronological index or `-1`.
  int indexOfId(String id) => store.indexOfId(id);

  /// 判断指定消息 ID 是否已存在于当前内存窗口中。
  ///
  /// Checks in `O(1)` time whether [id] is present in the store.
  ///
  /// 参数说明 / Parameters:
  /// - [id]：待检查的消息 ID / Message identifier to check.
  ///
  /// 返回值 / Returns:
  /// - `bool`：存在时返回 `true` / `true` if present.
  bool containsId(String id) => store.table.slotById.containsKey(id);

  /// 在底部插入单条最新消息（按策略平滑贴底，或离底保位并累加未读数）。
  ///
  /// Inserts a single message at `index 0` following the scroll policy.
  ///
  /// 参数说明 / Parameters:
  /// - [item]：待插入的新消息对象 / Incoming or outgoing message item.
  /// - [isSelf]：是否为当前用户主动发送 / Whether sent by the local user.
  /// - [policy]：可选显式滚动策略覆盖 / Optional scroll policy override.
  /// - [isMention]：是否同时记入 `@我` 队列 / Whether to enqueue as `@mention`.
  void insertBottom(
    T item, {
    bool isSelf = false,
    ChatInsertScrollPolicy? policy,
    bool isMention = false,
  }) => mutations.insertBottom(
    item,
    config: config,
    isSelf: isSelf,
    policy: policy,
    isMention: isMention,
  );

  /// 在底部批量插入多条消息（强制启用洪峰静默 `0ms` 布局稳帧）。
  ///
  /// Inserts a batch of messages at `index 0` with per-item animations skipped.
  ///
  /// 参数说明 / Parameters:
  /// - [batchItems]：按最新到最旧排列的消息列表 / Batch ordered newest to oldest.
  /// - [policy]：贴底滚动策略 / Scroll policy.
  /// - [mentionIds]：批次中包含的 `@我` 消息 ID / Mentioned item IDs in batch.
  void insertBatchBottom(
    List<T> batchItems, {
    ChatInsertScrollPolicy policy = ChatInsertScrollPolicy.autoWhenNearBottom,
    List<String> mentionIds = const <String>[],
  }) => mutations.insertBatchBottom(
    batchItems,
    config: config,
    policy: policy,
    mentionIds: mentionIds,
  );

  /// 向顶部历史方向追加旧消息列表（`0ms` 静默布局，离底阅读像素 `0` 跳动）。
  ///
  /// Appends older historical items silently while retaining visual anchor.
  ///
  /// 参数说明 / Parameters:
  /// - [olderItems]：待追加的历史消息列表 / Older historical items to append.
  void appendOlder(List<T> olderItems) =>
      burstGate.runBatchSuppressed<void>(() => store.appendOldest(olderItems));

  /// 向底部最新方向前置插入切片消息（用于 `detached` 窗口向下分页）。
  ///
  /// Prepends newer slice items silently while retaining visual anchor.
  ///
  /// 参数说明 / Parameters:
  /// - [newerItems]：待前置插入的新切片消息 / Newer slice items to prepend.
  void prependNewer(List<T> newerItems) =>
      burstGate.runBatchSuppressed<void>(() => store.prependNewest(newerItems));

  /// 按唯一 ID `O(1)` 原地局部更新单条消息（兄弟节点严格 `0` 重建）。
  ///
  /// Updates a single slot by [id] in `O(1)` with zero sibling rebuilds.
  ///
  /// 参数说明 / Parameters:
  /// - [id]：目标消息唯一 ID / Target message unique ID.
  /// - [newItem]：替换后的新消息实例 / Updated domain message object.
  ///
  /// 返回值 / Returns:
  /// - `bool`：命中并更新成功返回 `true` / `true` if found and updated.
  bool updateById(String id, T newItem) => store.updateById(id, newItem);

  /// 按唯一 ID 传入更新闭包局部修改单条消息（兄弟节点严格 `0` 重建）。
  ///
  /// Transforms a single slot by [id] in `O(1)` with zero sibling rebuilds.
  ///
  /// 参数说明 / Parameters:
  /// - [id]：目标消息唯一 ID / Target message unique ID.
  /// - [updater]：基于旧值生成新值的转换函数 / Pure transformation closure.
  ///
  /// 返回值 / Returns:
  /// - `bool`：命中并更新成功返回 `true` / `true` if found and updated.
  bool updateWhere(String id, T Function(T current) updater) {
    final T? current = store.itemById(id);
    return current == null ? false : store.updateById(id, updater(current));
  }

  /// 按唯一 ID 移除单条消息（在屏条目支持高度平滑折叠退场动画）。
  ///
  /// Removes [id] from the list with optional smooth height-collapse animation.
  ///
  /// 参数说明 / Parameters:
  /// - [id]：待删除消息唯一 ID / Target message ID to remove.
  /// - [animate]：是否执行折叠退场动画 / Whether to animate collapse.
  ///
  /// 返回值 / Returns:
  /// - `bool`：命中并启动或完成移除返回 `true` / `true` if found.
  bool removeById(String id, {bool animate = true}) =>
      mutations.removeById(id, config: config, animate: animate);

  /// 供 `ChatItemSlotHost` 在折叠退场动画结束时回调物理销毁插槽。
  ///
  /// Finalizes physical slot removal once an item's collapse transition ends.
  ///
  /// 参数说明 / Parameters:
  /// - [id]：已完成折叠动画的消息唯一 ID / Collapsed item ID.
  ///
  /// 返回值 / Returns:
  /// - `bool`：物理移除成功返回 `true` / `true` if physically removed.
  bool completeAnimatedRemoval(String id) => mutations.finalizeRemoval(id);

  /// 执行基于 `ChatKeyedDiffer` 的 `O(N)` 声明式全量快照差异同步。
  ///
  /// Diffs and synchronizes [snapshot] incrementally in `O(N)` time.
  ///
  /// 参数说明 / Parameters:
  /// - [snapshot]：目标完整有序快照列表（`0` 为最新） / Target snapshot (`0` newest).
  void syncSnapshot(List<T> snapshot) => mutations.syncSnapshot(snapshot);

  /// 手动向 `@我` 快捷跳转队列追加一条或多条提及消息 ID。
  ///
  /// Enqueues one or more `@mention` item IDs into the shortcut queue.
  ///
  /// 参数说明 / Parameters:
  /// - [ids]：提及消息唯一 ID 列表 / Mentioned item IDs to add.
  void addMentions(List<String> ids) => unreadTracker.addMentions(ids);

  /// 手动清空当前未读消息计数与首条未读锁定状态。
  ///
  /// Manually clears unread message counters and `firstUnreadId`.
  void clearUnread() => unreadTracker.clearUnread();
}
