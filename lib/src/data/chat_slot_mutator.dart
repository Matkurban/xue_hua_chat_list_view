import '../models/chat_diff_patch.dart';
import '../typedefs/chat_item_id_mapper.dart';
import 'chat_item_slot.dart';
import 'chat_slot_index_table.dart';
import 'chat_time_grouping_helper.dart';

/// 执行插槽数组增删替换与增量快照补丁应用的底层结构变更执行器。
///
/// Low-level structural mutator executing slot insertions, removals,
/// replacements, and [ChatDiffPatch] applications on [ChatSlotIndexTable].
class ChatSlotMutator<T> {
  /// 创建插槽结构变更执行器实例。
  ///
  /// Creates a [ChatSlotMutator] instance.
  ///
  /// 参数说明 / Parameters:
  /// - [idMapper]：唯一 ID 提取函数 / Unique ID extraction mapper.
  /// - [table]：底层哈希索引表 / Underlying slot hash index table.
  /// - [timeHelper]：时间分组计算器 / Time grouping calculation helper.
  const ChatSlotMutator({
    required this.idMapper,
    required this.table,
    required this.timeHelper,
  });

  /// 消息唯一 ID 提取器。
  ///
  /// Unique identifier extraction function.
  final ChatItemIdMapper<T> idMapper;

  /// 目标插槽索引表。
  ///
  /// Target slot index table.
  final ChatSlotIndexTable<T> table;

  /// 时间分隔条增量计算辅助器。
  ///
  /// Incremental time-divider helper.
  final ChatTimeGroupingHelper<T> timeHelper;

  /// 全量替换索引表中的所有插槽并设定中心锚点。
  ///
  /// Replaces all slots in [table] with [newItems] and sets [anchorId].
  ///
  /// 参数说明 / Parameters:
  /// - [newItems]：最新到最旧排序的消息列表 / Items ordered newest to oldest.
  /// - [anchorId]：可选初始中心锚点 ID / Optional initial center anchor ID.
  void replaceAll(List<T> newItems, {String? anchorId}) {
    table.clearAndDisposeAll();
    for (final T item in newItems) {
      final String id = idMapper(item);
      if (table.slotById.containsKey(id)) {
        continue;
      }
      final ChatItemSlot<T> slot = buildSlot(item, id: id);
      table.indexById[id] = table.slots.length;
      table.slots.add(slot);
      table.slotById[id] = slot;
    }
    timeHelper.refreshRange(table.slots, 0, table.length - 1);
    table.centerSlotId =
        (anchorId != null && table.slotById.containsKey(anchorId))
        ? anchorId
        : table.newestId;
  }

  /// 向最新侧（索引 `0`）前置插入消息并按 ID 去重。
  ///
  /// Prepends deduplicated [newestItems] at `index 0`.
  ///
  /// 参数说明 / Parameters:
  /// - [newestItems]：待插入的新消息列表 / Newer items to insert.
  /// - [animateSingle]：单条插入是否标记入场动画 / Entry animation flag.
  ///
  /// 返回值 / Returns:
  /// - `List<String>`：实际新增的消息 ID 列表 / Actually inserted item IDs.
  List<String> prependNewest(
    List<T> newestItems, {
    bool animateSingle = false,
  }) {
    final toInsert = <ChatItemSlot<T>>[];
    final insertedIds = <String>[];
    final seen = <String>{};
    for (final T item in newestItems) {
      final String id = idMapper(item);
      if (table.slotById.containsKey(id) || !seen.add(id)) {
        continue;
      }
      toInsert.add(
        buildSlot(
          item,
          id: id,
          animateEntry: animateSingle && newestItems.length == 1,
        ),
      );
      insertedIds.add(id);
    }
    if (toInsert.isEmpty) {
      return const <String>[];
    }
    final bool wasEmpty = table.slots.isEmpty;
    table.slots.insertAll(0, toInsert);
    for (final ChatItemSlot<T> slot in toInsert) {
      table.slotById[slot.id] = slot;
    }
    table.reindexFrom(0);
    timeHelper.refreshRange(table.slots, 0, toInsert.length - 1);
    if (wasEmpty || table.centerSlotId == null) {
      table.centerSlotId = table.newestId;
    }
    return insertedIds;
  }

  /// 向最旧历史侧（末尾 `length`）追加消息并按 ID 去重。
  ///
  /// Appends deduplicated [olderItems] at the tail (`length`).
  ///
  /// 参数说明 / Parameters:
  /// - [olderItems]：待追加的历史消息列表 / Older historical items to append.
  ///
  /// 返回值 / Returns:
  /// - `List<String>`：实际新增入库的消息 ID 列表 / Actually appended item IDs.
  List<String> appendOldest(List<T> olderItems) {
    final int prevEnd = table.length - 1;
    final insertedIds = <String>[];
    for (final T item in olderItems) {
      final String id = idMapper(item);
      if (table.slotById.containsKey(id)) {
        continue;
      }
      final ChatItemSlot<T> slot = buildSlot(item, id: id);
      table.indexById[id] = table.slots.length;
      table.slots.add(slot);
      table.slotById[id] = slot;
      insertedIds.add(id);
    }
    if (insertedIds.isEmpty) {
      return const <String>[];
    }
    timeHelper.refreshRange(
      table.slots,
      prevEnd < 0 ? 0 : prevEnd,
      table.length - 1,
    );
    table.centerSlotId ??= table.newestId;
    return insertedIds;
  }

  /// 物理移除指定 ID 的插槽并修复动态锚点。
  ///
  /// Physically removes the slot identified by [id] and repairs [table].
  ///
  /// 参数说明 / Parameters:
  /// - [id]：待移除消息唯一 ID / Unique ID of the slot to remove.
  ///
  /// 返回值 / Returns:
  /// - `bool`：存在且移除成功返回 `true` / `true` if found and removed.
  bool removeById(String id) {
    final int? idx = table.indexById.remove(id);
    if (idx == null) {
      return false;
    }
    final ChatItemSlot<T> removed = table.slots.removeAt(idx);
    table.slotById.remove(id);
    table.reindexFrom(idx);
    if (table.slots.isEmpty) {
      table.centerSlotId = null;
    } else if (table.centerSlotId == id) {
      table.centerSlotId = table.slots[idx.clamp(0, table.length - 1)].id;
    }
    if (table.slots.isNotEmpty && idx > 0) {
      timeHelper.refreshRange(table.slots, idx - 1, idx - 1);
    }
    removed.dispose();
    return true;
  }

  /// 应用结构级 `ChatDiffPatch` 并复用所有存活插槽实例。
  ///
  /// Applies structural rearrangements from [patch], reusing surviving slots.
  ///
  /// 参数说明 / Parameters:
  /// - [patch]：快照比对补丁 / Snapshot diff patch to apply.
  void applyStructuralPatch(ChatDiffPatch<T> patch) {
    final nextSlots = <ChatItemSlot<T>>[
      for (final T item in patch.orderedItems)
        table.slotById[idMapper(item)] ?? buildSlot(item, id: idMapper(item)),
    ];
    for (final String removedId in patch.removedIds) {
      table.slotById.remove(removedId)?.dispose();
    }
    table.slots
      ..clear()
      ..addAll(nextSlots);
    table.slotById.clear();
    table.indexById.clear();
    for (var i = 0; i < table.slots.length; i++) {
      table.slotById[table.slots[i].id] = table.slots[i];
      table.indexById[table.slots[i].id] = i;
    }
    timeHelper.refreshRange(table.slots, 0, table.length - 1);
    if (table.centerSlotId == null ||
        !table.slotById.containsKey(table.centerSlotId)) {
      table.centerSlotId = table.newestId;
    }
  }

  /// 创建带时间元信息的单条消息插槽。
  ///
  /// Constructs a [ChatItemSlot] populated with timestamp metadata.
  ///
  /// 参数说明 / Parameters:
  /// - [item]：业务消息对象 / Domain message object.
  /// - [id]：唯一业务 ID / Unique message identifier.
  /// - [animateEntry]：是否开启首帧入场动画 / Entry animation flag.
  ///
  /// 返回值 / Returns:
  /// - `ChatItemSlot<T>`：新建的消息插槽实例 / Created item slot.
  ChatItemSlot<T> buildSlot(
    T item, {
    required String id,
    bool animateEntry = false,
  }) {
    return ChatItemSlot<T>(
      id: id,
      initialItem: item,
      timestamp: timeHelper.extractTimestamp(item),
      formattedTime: timeHelper.formatTimestamp(item),
      shouldAnimateEntry: animateEntry,
    );
  }
}
