import 'package:flutter/foundation.dart';

import '../models/chat_diff_patch.dart';
import '../typedefs/chat_item_id_mapper.dart';
import '../typedefs/chat_item_timestamp_mapper.dart';
import 'chat_item_slot.dart';
import 'chat_slot_index_table.dart';
import 'chat_slot_mutator.dart';
import 'chat_time_grouping_helper.dart';

/// 有序响应式消息插槽仓库（`O(1)` 哈希索引 + 动态 `center` 双侧切片与零无效重建核心）。
///
/// Ordered reactive slot repository combining `O(1)` ID hash indexing, dynamic
/// `center` dual-sliver slicing, and isolated per-slot updates.
class ChatSlotStore<T> extends ChangeNotifier {
  /// 创建有序消息插槽仓库实例。
  ///
  /// Creates a [ChatSlotStore] instance.
  ///
  /// 参数说明 / Parameters:
  /// - [idMapper]：从消息对象提取唯一 ID 的函数 / Unique ID extraction mapper.
  /// - [timestampMapper]：可选时间戳提取函数 / Optional timestamp extractor.
  /// - [dividerInterval]：时间分隔条间隔阈值 / Time divider grouping interval.
  /// - [enableTimeDivider]：是否开启自动时间分隔条 / Whether time dividers are active.
  ChatSlotStore({
    required this.idMapper,
    ChatItemTimestampMapper<T>? timestampMapper,
    Duration dividerInterval = const Duration(minutes: 5),
    bool enableTimeDivider = true,
  }) : _timeHelper = ChatTimeGroupingHelper<T>(
         timestampMapper: timestampMapper,
         dividerInterval: dividerInterval,
         enabled: enableTimeDivider,
       ) {
    _mutator = ChatSlotMutator<T>(
      idMapper: idMapper,
      table: table,
      timeHelper: _timeHelper,
    );
  }

  /// 消息唯一标识提取器。
  ///
  /// Mapper extracting a unique string identifier from each item.
  final ChatItemIdMapper<T> idMapper;

  /// 底层 `O(1)` 哈希与双侧切片索引表。
  ///
  /// Underlying `O(1)` hash and dual-slice index table.
  final ChatSlotIndexTable<T> table = ChatSlotIndexTable<T>();

  final ChatTimeGroupingHelper<T> _timeHelper;
  late final ChatSlotMutator<T> _mutator;

  /// 当前仓库消息总条数。
  ///
  /// Total number of slots currently stored.
  int get length => table.length;

  /// 仓库当前是否为空。
  ///
  /// Whether the store currently holds zero items.
  bool get isEmpty => table.slots.isEmpty;

  /// 仓库当前是否非空。
  ///
  /// Whether the store contains at least one item.
  bool get isNotEmpty => table.slots.isNotEmpty;

  /// 当前双侧视口的动态中心锚点 ID。
  ///
  /// Current dynamic center anchor slot ID.
  String? get centerSlotId => table.centerSlotId;

  /// 最新一条消息（索引 `0`）的数据对象。
  ///
  /// Domain payload of the newest item (`index 0`), or `null` when empty.
  T? get newestItem => isEmpty ? null : table.slots.first.item;

  /// 最旧一条消息（索引 `length - 1`）的数据对象。
  ///
  /// Domain payload of the oldest item (`length - 1`), or `null` when empty.
  T? get oldestItem => isEmpty ? null : table.slots.last.item;

  /// 获取按统一时序排列的只读业务消息列表快照（`0` 为最新）。
  ///
  /// Unmodifiable ordered list of all domain items (`0` is newest).
  List<T> get items =>
      List<T>.unmodifiable(table.slots.map((ChatItemSlot<T> s) => s.item));

  /// 通过唯一 ID `O(1)` 查询插槽实例。
  ///
  /// Looks up a [ChatItemSlot] by [id] in `O(1)` time.
  ///
  /// 参数说明 / Parameters:
  /// - [id]：消息唯一 ID / Unique message identifier.
  ///
  /// 返回值 / Returns:
  /// - `ChatItemSlot<T>?`：命中的插槽或 `null` / Matching slot or `null`.
  ChatItemSlot<T>? slotById(String id) => table.slotById[id];

  /// 通过唯一 ID `O(1)` 查询业务消息对象。
  ///
  /// Looks up a domain item by [id] in `O(1)` time.
  ///
  /// 参数说明 / Parameters:
  /// - [id]：消息唯一 ID / Unique message identifier.
  ///
  /// 返回值 / Returns:
  /// - `T?`：命中的业务对象或 `null` / Matching domain item or `null`.
  T? itemById(String id) => table.slotById[id]?.item;

  /// 通过唯一 ID `O(1)` 查询时序索引（不存在返回 `-1`）。
  ///
  /// Returns the `O(1)` chronological index of [id], or `-1` if absent.
  ///
  /// 参数说明 / Parameters:
  /// - [id]：消息唯一 ID / Unique message identifier.
  ///
  /// 返回值 / Returns:
  /// - `int`：时序下标或 `-1` / Found index or `-1`.
  int indexOfId(String id) => table.indexById[id] ?? -1;

  /// 动态更新时间分组提取器与间隔规则。
  ///
  /// Updates timestamp mapper and automatic time-grouping rules.
  ///
  /// 参数说明 / Parameters:
  /// - [timestampMapper]：时间戳提取函数 / Optional timestamp extractor.
  /// - [dividerInterval]：时间分隔最小跨度 / Minimum grouping interval.
  /// - [enabled]：是否启用自动时间分隔条 / Whether time dividers are enabled.
  void configureTimeGrouping({
    required ChatItemTimestampMapper<T>? timestampMapper,
    required Duration dividerInterval,
    required bool enabled,
  }) {
    if (_timeHelper.timestampMapper == timestampMapper &&
        _timeHelper.dividerInterval == dividerInterval &&
        _timeHelper.enabled == enabled) {
      return;
    }
    _timeHelper
      ..timestampMapper = timestampMapper
      ..dividerInterval = dividerInterval
      ..enabled = enabled;
    _timeHelper.refreshRange(table.slots, 0, table.length - 1);
  }

  /// 切换动态中心锚点 `centerSlotId`。
  ///
  /// Switches the dynamic [centerSlotId] anchor.
  ///
  /// 参数说明 / Parameters:
  /// - [id]：目标锚点消息 ID / Target center anchor ID.
  /// - [forceNotify]：即使锚点未变是否仍强制通知视口刷新 / Force listener notification.
  void setCenterSlotId(String? id, {bool forceNotify = false}) {
    final String? next = (id != null && table.slotById.containsKey(id))
        ? id
        : table.newestId;
    if (table.centerSlotId == next && !forceNotify) {
      return;
    }
    table.centerSlotId = next;
    notifyListeners();
  }

  /// 全量替换仓库消息并设置初始中心锚点。
  ///
  /// Replaces all stored slots with [newItems] and anchors on [anchorId].
  ///
  /// 参数说明 / Parameters:
  /// - [newItems]：按最新到最旧排序的消息列表 / Items ordered newest to oldest.
  /// - [anchorId]：可选初始中心锚点 ID / Optional initial center anchor ID.
  void replaceAll(List<T> newItems, {String? anchorId}) {
    _mutator.replaceAll(newItems, anchorId: anchorId);
    notifyListeners();
  }

  /// 向最新底部侧（索引 `0`）前置插入新消息（自动按 ID 去重）。
  ///
  /// Prepends deduplicated newer items at `index 0` (bottom latest edge).
  ///
  /// 参数说明 / Parameters:
  /// - [newestItems]：待插入的消息集合 / Newer items to insert at index `0`.
  /// - [animateSingle]：单条插入是否标记播放入场动画 / Whether to flag entry animation.
  ///
  /// 返回值 / Returns:
  /// - `List<String>`：实际新增入库的消息 ID 列表 / Actually inserted item IDs.
  List<String> prependNewest(
    List<T> newestItems, {
    bool animateSingle = false,
  }) {
    final List<String> inserted = _mutator.prependNewest(
      newestItems,
      animateSingle: animateSingle,
    );
    if (inserted.isNotEmpty) {
      notifyListeners();
    }
    return inserted;
  }

  /// 向最旧顶部历史侧（末尾 `length`）追加历史消息（自动按 ID 去重）。
  ///
  /// Appends deduplicated older historical items at the tail (`length`).
  ///
  /// 参数说明 / Parameters:
  /// - [olderItems]：待追加的历史消息列表 / Older historical items to append.
  ///
  /// 返回值 / Returns:
  /// - `List<String>`：实际追加成功的消息 ID 列表 / Actually appended item IDs.
  List<String> appendOldest(List<T> olderItems) {
    final List<String> inserted = _mutator.appendOldest(olderItems);
    if (inserted.isNotEmpty) {
      notifyListeners();
    }
    return inserted;
  }

  /// 按 ID `O(1)` 原地更新单条插槽内容（零结构监听通知、零兄弟节点重建）。
  ///
  /// Updates a single slot by [id] in `O(1)` without firing structural listeners.
  ///
  /// 参数说明 / Parameters:
  /// - [id]：目标消息 ID / Target message ID.
  /// - [newItem]：替换后的新消息对象 / Updated domain item.
  ///
  /// 返回值 / Returns:
  /// - `bool`：命中并更新成功返回 `true` / `true` if found and updated.
  bool updateById(String id, T newItem) {
    final int? idx = table.indexById[id];
    if (idx == null) {
      return false;
    }
    final ChatItemSlot<T> slot = table.slots[idx];
    final DateTime? oldTs = slot.timestamp;
    final DateTime? newTs = _timeHelper.extractTimestamp(newItem);
    slot.updatePayload(
      newItem: newItem,
      timestamp: newTs,
      formattedTime: _timeHelper.formatTimestamp(newItem),
    );
    if (oldTs != newTs) {
      _timeHelper.refreshRange(table.slots, idx > 0 ? idx - 1 : 0, idx);
    }
    return true;
  }

  /// 物理移除指定 ID 的插槽并自动修复中心锚点与相邻时间分隔。
  ///
  /// Physically removes the slot with [id] and repairs center anchor continuity.
  ///
  /// 参数说明 / Parameters:
  /// - [id]：待删除的消息唯一 ID / Unique ID of the slot to remove.
  ///
  /// 返回值 / Returns:
  /// - `bool`：命中并移除成功返回 `true` / `true` if found and removed.
  bool removeById(String id) {
    final bool removed = _mutator.removeById(id);
    if (removed) {
      notifyListeners();
    }
    return removed;
  }

  /// 应用 `ChatDiffPatch` 增量同步快照并复用全部存活插槽。
  ///
  /// Applies [patch] incrementally while reusing all surviving [ChatItemSlot]s.
  ///
  /// 参数说明 / Parameters:
  /// - [patch]：快照差异比对补丁 / Computed snapshot diff patch.
  void applyDiffPatch(ChatDiffPatch<T> patch) {
    if (patch.isEmpty) {
      return;
    }
    patch.updatedItems.forEach(updateById);
    if (patch.hasStructuralChange) {
      _mutator.applyStructuralPatch(patch);
      notifyListeners();
    }
  }

  /// 释放所有插槽与监听器资源。
  ///
  /// Disposes all managed slots and listener registrations.
  @override
  void dispose() {
    table.clearAndDisposeAll();
    super.dispose();
  }
}
