import 'dart:collection';

import 'chat_item_slot.dart';

/// 维护有序消息插槽数组、`O(1)` 哈希索引与动态 `center` 双侧切片坐标的底层索引表。
///
/// Low-level index table maintaining the ordered slot list, `O(1)` ID hash
/// lookup maps, and dynamic `center` dual-sliver index translation.
class ChatSlotIndexTable<T> {
  /// 创建插槽底层哈希索引表实例。
  ///
  /// Creates a [ChatSlotIndexTable] instance.
  ChatSlotIndexTable();

  /// 按时序排列的可变插槽数组（`0` 为最新，`length - 1` 为最旧）。
  ///
  /// Mutable ordered slot list (`0` is newest, `length - 1` is oldest).
  final List<ChatItemSlot<T>> slots = <ChatItemSlot<T>>[];

  /// `ID -> 时序下标` 哈希映射表（保障 `O(1)` 索引查找）。
  ///
  /// `ID -> chronological index` hash map for `O(1)` index resolution.
  final Map<String, int> indexById = <String, int>{};

  /// `ID -> ChatItemSlot` 哈希映射表（保障 `O(1)` 插槽查找）。
  ///
  /// `ID -> ChatItemSlot` hash map for `O(1)` slot lookup.
  final Map<String, ChatItemSlot<T>> slotById = <String, ChatItemSlot<T>>{};

  /// 当前动态中心锚点插槽唯一标识。
  ///
  /// Current dynamic center anchor slot identifier.
  String? centerSlotId;

  /// 当前索引表存储的插槽总数量。
  ///
  /// Total number of slots currently indexed.
  int get length => slots.length;

  /// 当前中心锚点在数组中的 `O(1)` 索引位置（空表返回 `0`）。
  ///
  /// Current `O(1)` array index of [centerSlotId] (`0` when empty).
  int get centerIndex =>
      centerSlotId == null ? 0 : (indexById[centerSlotId!] ?? 0);

  /// 比 `center` 更新侧（向底部展开的 Reverse Sliver）条目数量。
  ///
  /// Item count in the newer reverse sliver slice (`0 .. centerIndex - 1`).
  int get newerSliceCount => slots.isEmpty ? 0 : centerIndex;

  /// 含 `center` 及更早历史侧（向顶部展开的 Forward Sliver）条目数量。
  ///
  /// Item count in the older center sliver slice (`centerIndex .. length - 1`).
  int get olderSliceCount => slots.isEmpty ? 0 : (slots.length - centerIndex);

  /// 最新一条消息插槽的唯一 ID，空表时为 `null`。
  ///
  /// Unique ID of the newest slot (`index 0`), or `null` when empty.
  String? get newestId => slots.isEmpty ? null : slots.first.id;

  /// 最旧一条消息插槽的唯一 ID，空表时为 `null`。
  ///
  /// Unique ID of the oldest slot (`length - 1`), or `null` when empty.
  String? get oldestId => slots.isEmpty ? null : slots.last.id;

  /// 只读有序插槽列表视图。
  ///
  /// Unmodifiable ordered list view of all slots.
  List<ChatItemSlot<T>> get unmodifiableSlots =>
      UnmodifiableListView<ChatItemSlot<T>>(slots);

  /// 只读 `ID -> ChatItemSlot` 哈希表视图。
  ///
  /// Unmodifiable map view from ID to [ChatItemSlot].
  Map<String, ChatItemSlot<T>> get unmodifiableSlotMap =>
      UnmodifiableMapView<String, ChatItemSlot<T>>(slotById);

  /// 按 `Newer Sliver` 局部索引 `O(1)` 获取插槽（`0` 紧邻 `center` 最新侧）。
  ///
  /// Retrieves the slot at [localIndex] in the newer reverse sliver in `O(1)`.
  ///
  /// 参数说明 / Parameters:
  /// - [localIndex]：Newer Sliver 局部索引 / Local index inside newer sliver.
  ///
  /// 返回值 / Returns:
  /// - `ChatItemSlot<T>`：对应消息插槽 / Mapped message slot.
  ChatItemSlot<T> newerSlotAt(int localIndex) =>
      slots[centerIndex - 1 - localIndex];

  /// 按 `Older Sliver` 局部索引 `O(1)` 获取插槽（`0` 即为 `center` 锚点插槽）。
  ///
  /// Retrieves the slot at [localIndex] in the older center sliver in `O(1)`.
  ///
  /// 参数说明 / Parameters:
  /// - [localIndex]：Older Sliver 局部索引 / Local index inside older sliver.
  ///
  /// 返回值 / Returns:
  /// - `ChatItemSlot<T>`：对应消息插槽 / Mapped message slot.
  ChatItemSlot<T> olderSlotAt(int localIndex) =>
      slots[centerIndex + localIndex];

  /// 查询给定 ID 在 `Newer Sliver` 中的 `O(1)` 局部索引（不在该侧时返回 `null`）。
  ///
  /// Resolves the `O(1)` local index of [id] in the newer sliver, or `null`.
  ///
  /// 参数说明 / Parameters:
  /// - [id]：消息唯一标识 / Unique message identifier.
  ///
  /// 返回值 / Returns:
  /// - `int?`：命中的局部索引或 `null` / Local index or `null`.
  int? newerLocalIndexOfId(String id) {
    final int? idx = indexById[id];
    final int cIdx = centerIndex;
    return (idx != null && idx < cIdx) ? (cIdx - 1 - idx) : null;
  }

  /// 查询给定 ID 在 `Older Sliver` 中的 `O(1)` 局部索引（不在该侧时返回 `null`）。
  ///
  /// Resolves the `O(1)` local index of [id] in the older sliver, or `null`.
  ///
  /// 参数说明 / Parameters:
  /// - [id]：消息唯一标识 / Unique message identifier.
  ///
  /// 返回值 / Returns:
  /// - `int?`：命中的局部索引或 `null` / Local index or `null`.
  int? olderLocalIndexOfId(String id) {
    final int? idx = indexById[id];
    final int cIdx = centerIndex;
    return (idx != null && idx >= cIdx) ? (idx - cIdx) : null;
  }

  /// 从指定起始下标 `startIndex` 开始增量重刷 `indexById` 映射表。
  ///
  /// Incrementally updates [indexById] starting from [startIndex].
  ///
  /// 参数说明 / Parameters:
  /// - [startIndex]：发生结构偏移的起始位置 / First affected index to reindex.
  void reindexFrom(int startIndex) {
    for (int i = startIndex; i < slots.length; i++) {
      indexById[slots[i].id] = i;
    }
  }

  /// 销毁并清空全部插槽与哈希索引映射。
  ///
  /// Disposes all slots and clears every internal collection.
  void clearAndDisposeAll() {
    for (final ChatItemSlot<T> slot in slots) {
      slot.dispose();
    }
    slots.clear();
    indexById.clear();
    slotById.clear();
    centerSlotId = null;
  }
}
