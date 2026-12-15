---
name: xue-hua-chat-list-view-overlays
description: >-
  Customize chat_list_view default overlays, time dividers, date capsules, and
  highlight wrappers, or supply custom builder typedefs. Use when styling
  ChatUnreadFloatingPill, ChatMentionFloatingPill, ChatDetachedBanner,
  ChatEdgeLoadingIndicator, ChatAutoTimeDivider, ChatFloatingDateCapsule, or
  ChatSlotHighlightWrapper.
---

# chat_list_view overlays & chrome widgets

Authoritative customization guide for all built-in default UI components and builder typedefs exported by `package:xue_hua_chat_list_view/xue_hua_chat_list_view.dart`.

All built-in widgets use **pure English defaults** and expose granular styling and text/formatter properties so you can reuse the built-in widget inside a `*Builder` callback while tweaking only 1 or 2 properties (such as localized labels or brand colors).

## Reusing Built-in Widgets with Custom Properties

Instead of rewriting overlays from scratch, return the built-in widget inside `ChatListView`'s builder callbacks with only the properties you want to override:

```dart
ChatListView<MyMessage>(
  controller: controller,
  itemBuilder: (context, msg, meta) => MyBubble(msg: msg),
  unreadOverlayBuilder: (context, state, onTap) => ChatUnreadFloatingPill(
    state: state,
    onTap: onTap,
    accentColor: const Color(0xFF0D9488),
    labelBuilder: (count) => '$count unread',
    showWhenNoUnread: true,
  ),
  mentionOverlayBuilder: (context, mentionIds, onTapNext) =>
      ChatMentionFloatingPill(
        mentionIds: mentionIds,
        onTapNext: onTapNext,
        labelBuilder: (count) => '@ $count mentions',
      ),
  detachedOverlayBuilder: (context, onReturnToLive) => ChatDetachedBanner(
    onReturnToLive: onReturnToLive,
    label: 'Viewing search archive · Back to latest',
    accentColor: const Color(0xFF0D9488),
  ),
  timeDividerBuilder: (context, timestamp) => ChatAutoTimeDivider(
    label: ChatDateFormatter.formatDividerTime(timestamp),
    backgroundColor: const Color(0x18000000),
  ),
  dateCapsuleBuilder: (context, date) => DecoratedBox(
    decoration: const BoxDecoration(
      color: Color(0xCC0F172A),
      borderRadius: BorderRadius.all(Radius.circular(12)),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: Text(
        ChatDateFormatter.formatCapsuleDate(
          date,
          todayLabel: 'Today',
          yesterdayLabel: 'Yesterday',
        ),
        style: const TextStyle(color: Color(0xFFFFFFFF), fontSize: 11.5),
      ),
    ),
  ),
)
```

## Exported Builder Typedefs

| Typedef | Signature | `ChatListView` Parameter |
| --- | --- | --- |
| `ChatItemWidgetBuilder<T>` | `Widget Function(BuildContext, T item, ChatItemBuildMeta meta)` | `itemBuilder` |
| `ChatUnreadOverlayBuilder` | `Widget Function(BuildContext, ChatUnreadState state, VoidCallback onTap)` | `unreadOverlayBuilder` |
| `ChatMentionOverlayBuilder` | `Widget Function(BuildContext, List<String> mentionIds, VoidCallback onTapNext)` | `mentionOverlayBuilder` |
| `ChatDetachedOverlayBuilder` | `Widget Function(BuildContext, VoidCallback onReturnToLive)` | `detachedOverlayBuilder` |
| `ChatTimeDividerBuilder` | `Widget Function(BuildContext, DateTime timestamp)` | `timeDividerBuilder` |
| `ChatDateCapsuleBuilder` | `Widget Function(BuildContext, DateTime date)` | `dateCapsuleBuilder` |
| `ChatHighlightBuilder` | `Widget Function(BuildContext, Animation<double> animation, Widget child)` | `highlightBuilder` |
| `ChatItemTransitionBuilder` | `Widget Function(BuildContext, Animation<double> animation, Widget child)` | `insertTransitionBuilder` / `removeTransitionBuilder` |

## Important Notes

- Always pass through and render the `Widget child` parameter inside `highlightBuilder`, `insertTransitionBuilder`, and `removeTransitionBuilder` — `child` is pre-cached by `ChatSlotContentScope` so 60/120fps animations never re-invoke `itemBuilder`.
- `ChatUnreadFloatingPill` automatically returns `SizedBox.shrink()` when `state.isNearBottom && state.unreadCount == 0`. Set `showWhenNoUnread: false` if you also want it hidden when scrolled up with `0` unread messages.
- If you supply `timeDividerBuilder`, `ChatItemSlotHost` automatically renders it above messages whose `meta.showTimeDivider` is `true` — do **not** render a second duplicate time divider inside `itemBuilder` unless you set `ChatTimeGroupingConfig(enableAutoTimeDivider: false)`.

## Full Widget Property Reference

- [Built-in Widgets & ChatDateFormatter](references/built-in-widgets.md)
