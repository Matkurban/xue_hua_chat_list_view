import 'package:flutter/widgets.dart';

import '../controller/chat_list_controller.dart';
import '../data/chat_item_slot.dart';
import '../typedefs/chat_highlight_builder.dart';
import '../typedefs/chat_item_transition_builder.dart';
import '../typedefs/chat_item_widget_builder.dart';
import '../typedefs/chat_time_divider_builder.dart';
import 'chat_item_slot_host.dart';
import 'chat_sliver_list_widget.dart';

/// 封装 `center` 锚点单侧（`Newer` 或 `Older`）惰性列表切片与 `O(1)` 键值重定位的 Sliver 组件。
///
/// Reusable directional sliver slice widget binding either the newer reverse
/// slice or older center slice of `ChatSlotStore` with `O(1)` key remapping.
class ChatSliceSliver<T> extends StatelessWidget {
  /// 创建单侧切片 Sliver 组件实例。
  ///
  /// Creates a [ChatSliceSliver] widget.
  ///
  /// 参数说明 / Parameters:
  /// - [key]：Sliver 唯一标识键 / Unique sliver key.
  /// - [controller]：聊天列表主控制器 / Chat list controller.
  /// - [isOlderCenterSlice]：是否为含 `center` 的历史正向侧切片 /
  ///   Whether this sliver represents the older center-anchored slice.
  /// - [itemBuilder]：业务消息条目构建器 / Domain item widget builder.
  /// - [highlightBuilder]：可选自定义高亮构建器 / Custom highlight builder.
  /// - [insertTransitionBuilder]：可选自定义入场构建器 / Custom entry builder.
  /// - [removeTransitionBuilder]：可选自定义退场构建器 / Custom removal builder.
  /// - [timeDividerBuilder]：可选自定义时间分隔构建器 / Custom divider builder.
  const ChatSliceSliver({
    super.key,
    required this.controller,
    required this.isOlderCenterSlice,
    required this.itemBuilder,
    this.highlightBuilder,
    this.insertTransitionBuilder,
    this.removeTransitionBuilder,
    this.timeDividerBuilder,
  });

  /// 绑定的聊天列表控制器。
  ///
  /// Bound chat list controller.
  final ChatListController<T> controller;

  /// 为 `true` 时映射 `Older Sliver`（含 `center`），为 `false` 时映射 `Newer Sliver`。
  ///
  /// Maps the older center slice when `true`, or the newer slice when `false`.
  final bool isOlderCenterSlice;

  /// 单条业务消息构建器。
  ///
  /// Builder constructing each domain message widget.
  final ChatItemWidgetBuilder<T> itemBuilder;

  /// 可选自定义落点高亮脉冲包装构建器。
  ///
  /// Optional custom landing highlight wrapper builder.
  final ChatHighlightBuilder? highlightBuilder;

  /// 可选自定义单条入场动画构建器。
  ///
  /// Optional custom single-item entry transition builder.
  final ChatItemTransitionBuilder? insertTransitionBuilder;

  /// 可选自定义折叠退场动画构建器。
  ///
  /// Optional custom removal collapse transition builder.
  final ChatItemTransitionBuilder? removeTransitionBuilder;

  /// 可选自定义自动时间分隔条构建器。
  ///
  /// Optional custom inline time divider builder.
  final ChatTimeDividerBuilder? timeDividerBuilder;

  /// 构建带 `O(1)` 键值定位且关闭冗余外层包装的 `ChatSliverListWidget`。
  ///
  /// Builds [ChatSliverListWidget] with `O(1)` key index resolution.
  ///
  /// 参数说明 / Parameters:
  /// - [context]：当前构建上下文 / Active build context.
  ///
  /// 返回值 / Returns:
  /// - `Widget`：单侧聊天 Sliver 组件 / Directional chat sliver widget.
  @override
  Widget build(BuildContext context) {
    final table = controller.store.table;
    final int count = isOlderCenterSlice
        ? table.olderSliceCount
        : table.newerSliceCount;

    return ChatSliverListWidget(
      slotIdResolver: (int localIdx) {
        final int currentCount = isOlderCenterSlice
            ? table.olderSliceCount
            : table.newerSliceCount;
        if (localIdx < 0 || localIdx >= currentCount) return null;
        return isOlderCenterSlice
            ? table.olderSlotAt(localIdx).id
            : table.newerSlotAt(localIdx).id;
      },
      childCountResolver: () =>
          isOlderCenterSlice ? table.olderSliceCount : table.newerSliceCount,
      delegate: SliverChildBuilderDelegate(
        (BuildContext ctx, int localIndex) {
          final int currentCount = isOlderCenterSlice
              ? table.olderSliceCount
              : table.newerSliceCount;
          if (localIndex < 0 || localIndex >= currentCount) return null;
          final ChatItemSlot<T> slot = isOlderCenterSlice
              ? table.olderSlotAt(localIndex)
              : table.newerSlotAt(localIndex);
          return ChatItemSlotHost<T>(
            key: ValueKey<String>(slot.id),
            slot: slot,
            itemBuilder: itemBuilder,
            indexResolver: controller.indexOfId,
            animationConfig: controller.config.animationConfig,
            onRemovalComplete: controller.completeAnimatedRemoval,
            highlightBuilder: highlightBuilder,
            insertTransitionBuilder: insertTransitionBuilder,
            removeTransitionBuilder: removeTransitionBuilder,
            timeDividerBuilder: timeDividerBuilder,
          );
        },
        childCount: count,
        addAutomaticKeepAlives: false,
        addRepaintBoundaries: false,
        addSemanticIndexes: false,
        findChildIndexCallback: (Key key) {
          if (key is! ValueKey<String>) return null;
          return isOlderCenterSlice
              ? table.olderLocalIndexOfId(key.value)
              : table.newerLocalIndexOfId(key.value);
        },
      ),
    );
  }
}
