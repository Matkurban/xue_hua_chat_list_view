import 'package:flutter/foundation.dart';

/// `syncSnapshot` 执行 `O(N)` 键值差异比对后产出的不可变变更补丁模型。
///
/// Immutable diff patch produced by `O(N)` keyed snapshot comparison for
/// incremental slot synchronization.
@immutable
class ChatDiffPatch<T> {
  /// 创建快照差异补丁实例。
  ///
  /// Creates a [ChatDiffPatch] instance.
  ///
  /// 参数说明 / Parameters:
  /// - [orderedItems]：去重归一化后的新有序快照列表（索引 `0` 为最新消息） /
  ///   Deduplicated ordered target snapshot list (`0` is newest).
  /// - [insertedIds]：本次快照中新增插入的消息 ID 集合 /
  ///   Set of item IDs newly inserted in the target snapshot.
  /// - [removedIds]：本次快照中被移除的消息 ID 集合 /
  ///   Set of item IDs removed compared to the previous store state.
  /// - [updatedItems]：ID 保留但业务内容发生变化的条目映射表 /
  ///   Map of surviving item IDs whose content changed per equality check.
  /// - [hasStructuralChange]：列表长度、成员集合或相对顺序是否发生结构变化 /
  ///   Whether item count, membership, or ordering changed structurally.
  const ChatDiffPatch({
    required this.orderedItems,
    required this.insertedIds,
    required this.removedIds,
    required this.updatedItems,
    required this.hasStructuralChange,
  });

  /// 归一化去重后的目标有序消息列表。
  ///
  /// Target deduplicated ordered list of items.
  final List<T> orderedItems;

  /// 新增消息的唯一标识集合。
  ///
  /// Set of newly inserted item identifiers.
  final Set<String> insertedIds;

  /// 被移除消息的唯一标识集合。
  ///
  /// Set of removed item identifiers.
  final Set<String> removedIds;

  /// 存活且内容发生更新的消息映射（键为 ID，值为新数据对象）。
  ///
  /// Map from item identifier to updated payload for modified surviving items.
  final Map<String, T> updatedItems;

  /// 是否存在插入、删除或重排等结构级变更（若为 `false`，仅局部更新单插槽即可）。
  ///
  /// Whether structural mutations (insertions, removals, or reordering) exist.
  final bool hasStructuralChange;

  /// 本次比对是否没有任何结构变更与内容变更。
  ///
  /// Whether the target snapshot is completely identical to current state.
  bool get isEmpty => !hasStructuralChange && updatedItems.isEmpty;
}
