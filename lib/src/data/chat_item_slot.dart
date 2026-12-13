import 'package:flutter/foundation.dart';

/// 单条聊天消息的独立响应式插槽（生命周期与消息唯一 ID 绑定，实现兄弟节点零无效重建）。
///
/// Per-item reactive slot bound to a unique message ID, isolating payload,
/// highlight, time-divider, and removal lifecycle updates from sibling items.
class ChatItemSlot<T> {
  /// 创建单条消息响应式插槽实例。
  ///
  /// Creates a [ChatItemSlot] instance.
  ///
  /// 参数说明 / Parameters:
  /// - [id]：消息的全局唯一业务标识 / Globally unique business identifier.
  /// - [initialItem]：初始业务消息数据对象 / Initial domain message payload.
  /// - [showTimeDivider]：初始是否展示顶部时间分隔条 / Initial time divider flag.
  /// - [formattedTime]：初始格式化时间文本 / Initial formatted timestamp label.
  /// - [timestamp]：消息关联的原始时间戳 / Optional raw timestamp of the message.
  /// - [shouldAnimateEntry]：首次挂载时是否播放单条入场动画 /
  ///   Whether to play the single-item entry transition upon initial mount.
  ChatItemSlot({
    required this.id,
    required T initialItem,
    bool showTimeDivider = false,
    String? formattedTime,
    DateTime? timestamp,
    this.shouldAnimateEntry = false,
  }) : itemNotifier = ValueNotifier<T>(initialItem),
       contentRevisionNotifier = ValueNotifier<int>(0),
       highlightNotifier = ValueNotifier<double>(0.0),
       showTimeDividerNotifier = ValueNotifier<bool>(showTimeDivider),
       isRemovingNotifier = ValueNotifier<bool>(false) {
    _formattedTime = formattedTime;
    _timestamp = timestamp;
  }

  /// 该插槽绑定的稳定唯一消息标识。
  ///
  /// Stable unique message identifier bound to this slot.
  final String id;

  /// 仅持有当前单条消息对象的局部响应式通知器。
  ///
  /// Per-item [ValueNotifier] holding only this message's domain object.
  final ValueNotifier<T> itemNotifier;

  /// 内容修订版本号通知器（仅当业务数据或构建元信息发生实质变更时自增）。
  ///
  /// Content revision notifier incremented strictly when payload or build
  /// metadata meaningfully changes.
  final ValueNotifier<int> contentRevisionNotifier;

  /// 落点高亮脉冲归一化强度通知器（`0.0` 为静止，`1.0` 为峰值高亮）。
  ///
  /// Normalized landing highlight intensity notifier (`0.0` idle to `1.0` peak).
  final ValueNotifier<double> highlightNotifier;

  /// 是否在当前消息顶部渲染自动时间分隔条的独立通知器。
  ///
  /// Per-item notifier controlling whether a time divider renders above this item.
  final ValueNotifier<bool> showTimeDividerNotifier;

  /// 是否正处于折叠退场销毁动画周期的通知器。
  ///
  /// Notifier indicating whether this slot is currently animating removal collapse.
  final ValueNotifier<bool> isRemovingNotifier;

  /// 首次挂载到渲染树时是否需要播放入场过渡动画（挂载消费后即重置为 `false`）。
  ///
  /// Whether this slot should play its entry animation on first mount.
  bool shouldAnimateEntry;

  /// 当前插槽是否已挂载在视口渲染树中（用于离屏删除时瞬时回收免等待）。
  ///
  /// Whether a `ChatItemSlotHost` is currently mounted for this slot.
  bool isMounted = false;

  /// 是否允许在后续内容更新时触发原地平滑尺寸过渡（首次挂载完成后激活）。
  ///
  /// Whether subsequent payload updates should use smooth in-place size morphing.
  bool allowMorphTransition = false;

  String? _formattedTime;
  DateTime? _timestamp;
  bool _isHighlighted = false;
  bool _isDisposed = false;

  /// 当前插槽持有的最新业务消息对象快照。
  ///
  /// Current domain message object stored in this slot.
  T get item => itemNotifier.value;

  /// 当前消息关联的格式化时间文本。
  ///
  /// Current formatted timestamp text associated with this item.
  String? get formattedTime => _formattedTime;

  /// 当前消息关联的原始时间戳。
  ///
  /// Current raw [DateTime] extracted from this item, if available.
  DateTime? get timestamp => _timestamp;

  /// 当前插槽是否处于落点高亮激活态。
  ///
  /// Whether this slot is currently in an active highlight pulse state.
  bool get isHighlighted => _isHighlighted;

  /// 当前插槽是否已被销毁释放。
  ///
  /// Whether this slot has already been disposed.
  bool get isDisposed => _isDisposed;

  /// 局部更新当前插槽的业务消息数据对象（绝不触发列表结构级重建）。
  ///
  /// Updates this slot's domain message payload locally without triggering
  /// list-level or sibling rebuilds.
  ///
  /// 参数说明 / Parameters:
  /// - [newItem]：替换后的新业务消息实例 / New domain message payload.
  /// - [timestamp]：新消息提取的时间戳 / Updated raw timestamp.
  /// - [formattedTime]：新消息对应的格式化时间 / Updated formatted time string.
  void updatePayload({
    required T newItem,
    DateTime? timestamp,
    String? formattedTime,
  }) {
    if (_isDisposed) {
      return;
    }
    _timestamp = timestamp;
    final bool timeTextChanged = _formattedTime != formattedTime;
    _formattedTime = formattedTime;
    final bool itemIdentical = identical(itemNotifier.value, newItem);
    itemNotifier.value = newItem;
    if (itemIdentical || timeTextChanged) {
      contentRevisionNotifier.value += 1;
    } else {
      contentRevisionNotifier.value += 1;
    }
  }

  /// 更新当前插槽的时间分隔条显示状态与格式化时间文本。
  ///
  /// Updates time divider visibility and formatted label for this slot if changed.
  ///
  /// 参数说明 / Parameters:
  /// - [showDivider]：是否应显示时间分隔条 / Whether the divider should be visible.
  /// - [formattedTime]：可选更新后的格式化时间 / Optional updated formatted time.
  void updateTimeGrouping({required bool showDivider, String? formattedTime}) {
    if (_isDisposed) {
      return;
    }
    var changed = false;
    if (formattedTime != null && _formattedTime != formattedTime) {
      _formattedTime = formattedTime;
      changed = true;
    }
    if (showTimeDividerNotifier.value != showDivider) {
      showTimeDividerNotifier.value = showDivider;
      changed = true;
    }
    if (changed) {
      contentRevisionNotifier.value += 1;
    }
  }

  /// 更新当前插槽的高亮布尔标记（仅在高亮开始与结束边缘变更时递增内容修订号）。
  ///
  /// Sets the boolean highlight state, bumping content revision only on edge
  /// transitions.
  ///
  /// 参数说明 / Parameters:
  /// - [highlighted]：是否处于高亮脉冲周期内 / Whether highlight pulse is active.
  void setHighlighted(bool highlighted) {
    if (_isDisposed || _isHighlighted == highlighted) {
      return;
    }
    _isHighlighted = highlighted;
    contentRevisionNotifier.value += 1;
  }

  /// 消费并返回首次挂载入场动画标记（确保滑出视口再滑回时不会重复播放入场动画）。
  ///
  /// Consumes and returns the one-shot entry animation flag on first mount.
  ///
  /// 返回值 / Returns:
  /// - `bool`：若本次挂载需执行入场动画则返回 `true` / `true` if entry should animate.
  bool consumeEntryAnimationFlag() {
    final bool shouldAnimate = shouldAnimateEntry;
    shouldAnimateEntry = false;
    return shouldAnimate;
  }

  /// 释放当前插槽持有的全部底层 `ValueNotifier` 监听资源。
  ///
  /// Disposes all underlying [ValueNotifier] instances owned by this slot.
  void dispose() {
    if (_isDisposed) {
      return;
    }
    _isDisposed = true;
    itemNotifier.dispose();
    contentRevisionNotifier.dispose();
    highlightNotifier.dispose();
    showTimeDividerNotifier.dispose();
    isRemovingNotifier.dispose();
  }
}
