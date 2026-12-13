import '../models/chat_diff_patch.dart';
import '../typedefs/chat_item_equality_checker.dart';
import '../typedefs/chat_item_id_mapper.dart';
import 'chat_item_slot.dart';

/// 基于消息唯一 ID 的 `O(N)` 线性时间快照差异比对器（驱动 `syncSnapshot` 增量同步）。
///
/// Linear-time `O(N)` keyed snapshot differ computing minimal slot mutations
/// for declarative `syncSnapshot` updates.
class ChatKeyedDiffer<T> {
  /// 创建键值差异比对器实例。
  ///
  /// Creates a [ChatKeyedDiffer] instance.
  ///
  /// 参数说明 / Parameters:
  /// - [idMapper]：从消息对象提取唯一 ID 的函数 / ID extraction mapper.
  /// - [equalityChecker]：可选自定义等价判断函数（缺省使用 `==`） /
  ///   Optional equality comparator; falls back to `==` when omitted.
  const ChatKeyedDiffer({required this.idMapper, this.equalityChecker});

  /// 提取消息唯一标识的映射器。
  ///
  /// Mapper extracting unique identifiers from domain items.
  final ChatItemIdMapper<T> idMapper;

  /// 可选业务等价性比较函数。
  ///
  /// Optional domain equality comparator for detecting in-place item changes.
  final ChatItemEqualityChecker<T>? equalityChecker;

  /// 计算当前插槽列表与新目标快照列表之间的 `O(N)` 差异补丁。
  ///
  /// Computes an `O(N)` [ChatDiffPatch] transforming [currentSlots] into
  /// [targetSnapshot].
  ///
  /// 参数说明 / Parameters:
  /// - [currentSlots]：仓库当前按时序排列的插槽列表 / Current ordered slots in store.
  /// - [currentSlotMap]：仓库当前的 `ID -> ChatItemSlot` 哈希表 /
  ///   Current hash lookup table from ID to [ChatItemSlot].
  /// - [targetSnapshot]：外部传入的目标完整快照列表（索引 `0` 为最新消息） /
  ///   Target snapshot list ordered from newest (`0`) to oldest.
  ///
  /// 返回值 / Returns:
  /// - `ChatDiffPatch<T>`：描述新增、删除、局部内容更新及结构变化标志的补丁 /
  ///   Computed diff patch detailing insertions, removals, updates, and structure.
  ChatDiffPatch<T> diff({
    required List<ChatItemSlot<T>> currentSlots,
    required Map<String, ChatItemSlot<T>> currentSlotMap,
    required List<T> targetSnapshot,
  }) {
    final deduplicated = <T>[];
    final targetIds = <String>[];
    final seenTargetIds = <String>{};
    final insertedIds = <String>{};
    final updatedItems = <String, T>{};

    for (final T item in targetSnapshot) {
      final String id = idMapper(item);
      if (!seenTargetIds.add(id)) {
        continue;
      }
      deduplicated.add(item);
      targetIds.add(id);

      final ChatItemSlot<T>? existingSlot = currentSlotMap[id];
      if (existingSlot == null) {
        insertedIds.add(id);
      } else if (!_areEqual(existingSlot.item, item)) {
        updatedItems[id] = item;
      }
    }

    final removedIds = <String>{};
    for (final ChatItemSlot<T> slot in currentSlots) {
      if (!seenTargetIds.contains(slot.id)) {
        removedIds.add(slot.id);
      }
    }

    var hasStructuralChange =
        currentSlots.length != targetIds.length ||
        insertedIds.isNotEmpty ||
        removedIds.isNotEmpty;

    if (!hasStructuralChange) {
      for (var i = 0; i < currentSlots.length; i++) {
        if (currentSlots[i].id != targetIds[i]) {
          hasStructuralChange = true;
          break;
        }
      }
    }

    return ChatDiffPatch<T>(
      orderedItems: deduplicated,
      insertedIds: insertedIds,
      removedIds: removedIds,
      updatedItems: updatedItems,
      hasStructuralChange: hasStructuralChange,
    );
  }

  /// 使用配置的等价比较器或默认 `==` 运算符判断新旧消息是否相等。
  ///
  /// Compares [oldItem] and [newItem] using [equalityChecker] or `==`.
  ///
  /// 参数说明 / Parameters:
  /// - [oldItem]：旧消息实例 / Previous item instance.
  /// - [newItem]：新消息实例 / Incoming item instance.
  ///
  /// 返回值 / Returns:
  /// - `bool`：等价时返回 `true` / `true` when items are equal.
  bool _areEqual(T oldItem, T newItem) {
    if (equalityChecker != null) {
      return equalityChecker!(oldItem, newItem);
    }
    return identical(oldItem, newItem) || oldItem == newItem;
  }
}
