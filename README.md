# chat_list_view

[English](README.md) | [中文](README_zh.md)

An enterprise-grade, **zero-dependency** pure Flutter SDK bidirectional chat message list engine engineered to Telegram, WeChat, Lark, and Discord standards.

**Live Online Interactive Demo:** https://matkurban.github.io/chat_list_view/

---

## Core Architecture & Features

- **Dynamic `Center` Dual-Sliver Viewport (Zero `shrinkWrap`)**
  Custom `RenderChatViewport` and `RenderChatSliverList` partition items dynamically around `centerSlotId` into a newer reverse slice and an older forward slice. Short lists natively support `ChatShortListGravity.top` (WeChat top-aligned default) and `ChatShortListGravity.bottom` (Telegram bottom-aligned) without `RenderShrinkWrappingViewport`, maintaining `O(visible)` lazy layout at all times and eliminating `CustomScrollView(center:)` edge dead space.
- **Per-Item Reactive Slot Isolation (`0` Sibling Rebuilds)**
  Each message binds to an isolated `ChatItemSlot<T>` and `ChatSlotContentScope<T>`. Updating upload progress `0% -> 100%`, streaming AI tokens, toggling translations, recalling a message, counting down burn-after-reading, or inserting new messages at the head/tail causes **zero** extra `itemBuilder` rebuilds on sibling visible bubbles.
- **Same-Frame Visual Anchor Retention (`0.0px` Reading Drift) & Keyboard Delta Push-Up**
  No manual `standby()` calls required. While reading history off-bottom, head/tail insertions, recalls, deletions, and uncached network images expanding asynchronously are compensated via `ViewportOffset.correctBy` inside the **same `performLayout` pass** (`0.0px` visual jump, `0` frame flicker). When a soft keyboard or emoji panel shrinks the viewport, short lists in `top` gravity stay stationary until content overflows and then push up strictly by `H - newViewport`, while pinned full lists track the composer edge in the same frame.
- **Single-Frame `O(1)` `jumpToId` & Two-Stage Bridged `animateToId`**
  `jumpToId` switches `centerSlotId` and lands at exact `alignment` (`0.0` bottom, `0.5` center, `1.0` top) in **one single layout pass** without frame-loop paging. `animateToId` performs direct pixel animation for nearby items and a Telegram-style two-stage bridged smooth deceleration across thousands of messages, paired with isolated slot highlight pulses.
- **Bidirectional Pagination & `Live` / `Detached` Window State Machine**
  Supports instant entry into historical search or deep-reply slices (`enterDetachedWindow`) thousands of messages back with bidirectional `onLoadOlder` / `onLoadNewer` preloading, automatic promotion back to `ChatWindowMode.live` once caught up (`hasMore: false`), directional concurrency locks, ID deduplication, **soft-empty page backoff retries**, and **session epoch tokens** that silently discard stale cross-conversation responses.
- **Flood Burst Gate, Dwell-Debounced Read Receipts & Customizable Chrome**
  `ChatAnimationBurstGate` automatically skips entry animations during batch loads or message floods (`> 3` single inserts within `150ms`) to lock 60/120fps. `ChatExposureTracker` extracts visible fractions directly from layout with zero extra tree traversal to emit dwell-debounced (`>= 50%` visible for `>= 200ms`) batched `onItemsExposed` callbacks. Ships pure-English, fully customizable built-in overlays (`ChatUnreadFloatingPill`, `ChatMentionFloatingPill`, `ChatDetachedBanner`, `ChatEdgeLoadingIndicator`, `ChatAutoTimeDivider`, `ChatFloatingDateCapsule`, `ChatSlotHighlightWrapper`) and real user history-drag gesture detection (`onUserScrollTowardHistory`).

---

## Requirements

- Dart `^3.13.0`
- Flutter `>=3.47.0`
- Runtime dependencies: **`flutter` SDK only** (zero third-party packages, zero `material_ui` coupling — works seamlessly with Material, Cupertino, or custom design systems).

---

## Getting Started

Add `xue_hua_chat_list_view` to your `pubspec.yaml`:

```yaml
dependencies:
  xue_hua_chat_list_view: ^1.0.0
```

Fetch packages:

```bash
flutter pub get
```

### Install Bundled AI Agent Skills

This package ships standard Dart agent skills (`chat-list-view-usage` and `chat-list-view-overlays`). After adding the dependency, install them into your workspace with:

```bash
dart run skills@ get
```

---

## Quick Start

```dart
import 'package:xue_hua_chat_list_view/chat_list_view.dart';
import 'package:flutter/widgets.dart';

class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.text,
    required this.createdAt,
    this.isSelf = false,
  });

  final String id;
  final String text;
  final DateTime createdAt;
  final bool isSelf;
}

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key, required this.initialNewestFirst});

  /// Ordered from newest (index 0) to oldest (index length - 1).
  final List<ChatMessage> initialNewestFirst;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  late final ChatListController<ChatMessage> _controller;

  @override
  void initState() {
    super.initState();
    _controller = ChatListController<ChatMessage>(
      idMapper: (ChatMessage m) => m.id,
      timestampMapper: (ChatMessage m) => m.createdAt,
      initialItems: widget.initialNewestFirst,
      onLoadOlder: _fetchOlderPage,
      onLoadNewer: _fetchNewerPage,
      onItemsExposed: (List<String> exposedIds) {
        // Report batched read receipts or start burn-after-reading timers.
      },
    );
  }

  Future<ChatPageResult<ChatMessage>> _fetchOlderPage(
    ChatMessage? oldestCursor,
  ) async {
    // Return items ordered from newest-of-page to oldest-of-page.
    return const ChatPageResult<ChatMessage>.empty();
  }

  Future<ChatPageResult<ChatMessage>> _fetchNewerPage(
    ChatMessage? newestCursor,
  ) async {
    return const ChatPageResult<ChatMessage>.empty();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ChatListView<ChatMessage>(
      controller: _controller,
      timestampMapper: (ChatMessage m) => m.createdAt,
      onUserScrollTowardHistory: () => FocusScope.of(context).unfocus(),
      config: const ChatListConfig(
        shortListGravity: ChatShortListGravity.top,
        showScrollbar: true,
      ),
      itemBuilder: (
        BuildContext context,
        ChatMessage item,
        ChatItemBuildMeta meta,
      ) {
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Text(item.text),
        );
      },
    );
  }
}
```

---

## Critical Integration Caveats & Best Practices

Read every item below carefully before integrating into production IM apps:

### 1. Unified Chronological Ordering (`index 0` = Newest Message)
Across **every** method and callback (`initialItems`, `setInitialItems`, `insertBatchBottom`, `appendOlder`, `prependNewer`, `ChatPageResult.items`, `enterDetachedWindow`, `syncSnapshot`, and `controller.items`), **`index 0` is ALWAYS the newest message** (rendered closest to the bottom composer), and **`index length - 1` is ALWAYS the oldest message** (rendered closest to the top history edge).
- If your local SQLite / Isar query returns ascending `[oldest -> newest]` rows, call `.reversed.toList()` before passing them to `ChatListController` or `ChatPageResult`.

### 2. Bounded Height Constraints (Never Wrap in `SingleChildScrollView` or `shrinkWrap`)
`ChatListView` hosts a custom lazy `RenderChatViewport` that expands along the main axis.
- Always place `ChatListView` inside a parent with bounded height constraints (such as `Expanded` inside a `Column`, or directly as `Scaffold.body`).
- Never wrap `ChatListView` in `SingleChildScrollView`, `CustomScrollView`, or `IntrinsicHeight`.
- Do not look for `shrinkWrap: true`. Short lists (`totalContentExtent < viewportHeight`) are aligned natively in `O(visible)` inside `RenderChatViewport` via `ChatListConfig(shortListGravity: ChatShortListGravity.top)` or `ChatShortListGravity.bottom`.

### 3. Keyboard & Bottom Panel Inset Compensation (Do Not Double-Apply `bottomInset`)
`RenderChatViewport` automatically compensates **both** parent layout constraint shrinkage (`Δh`) and the explicit `bottomInset` parameter:
- **Case A (`Scaffold(resizeToAvoidBottomInset: true)` or an inline emoji panel below `Expanded(child: ChatListView(...))`)**: The parent layout already shrinks `ChatListView`'s height when the keyboard or panel opens. Keep `bottomInset: 0.0` (the default). Passing `MediaQuery.viewInsetsOf(context).bottom` here would apply the keyboard height twice!
- **Case B (`Scaffold(resizeToAvoidBottomInset: false)` or floating glass composer overlaying the list)**: Parent height does not change when the keyboard opens. Pass `bottomInset: MediaQuery.viewInsetsOf(context).bottom + composerOverlayHeight` so both the viewport scroll offset and floating overlays lift cleanly above the keyboard.

### 4. Stable Unique IDs (`idMapper`) & Optimistic Message Sending
`ChatSlotStore<T>` binds each `ChatItemSlot<T>`'s lifecycle and element key to `idMapper(item)`.
- Never return mutable indices, timestamps, or non-unique strings from `idMapper`.
- When sending an optimistic message before the server assigns a `serverMsgId`, use a persistent `clientMsgId` (UUID) as the `idMapper` return value (storing `serverMsgId` as a separate field on your model). When the server ACK arrives, calling `controller.updateById(clientMsgId, ackedMessage)` updates status in-place with **0** flicker and **0** sibling rebuilds.

### 5. Handling Real-Time Incoming/Outgoing Messages While in `ChatWindowMode.detached`
When the user jumps to an archive slice thousands of messages back via `controller.enterDetachedWindow(...)`, the in-memory window is intentionally disconnected from the latest live tail:
- **Incoming background socket messages**: Persist them to your database/repository, **do not** call `controller.insertBottom(liveMsg)` while `controller.windowMode == ChatWindowMode.detached` (otherwise you would splice message `#6001` directly next to historical message `#1018`, corrupting the gap for `onLoadNewer`).
- **Outgoing user messages**: If the user submits a new message while viewing a `detached` slice, first call `controller.returnToLiveWindow(latestItems: latestSliceFromDb)` and then `controller.insertBottom(newMsg, isSelf: true)`.

### 6. Value Equality Requirement When Using Declarative `syncSnapshot`
If you drive the list declaratively from external immutable state snapshots via `controller.syncSnapshot(snapshot)`:
- `ChatKeyedDiffer<T>` checks `equalityChecker(oldItem, newItem)` (or `oldItem == newItem` when `equalityChecker` is omitted) to decide which surviving `ChatItemSlot`s need to rebuild.
- Either implement value `operator ==` and `hashCode` on `T`, or pass an explicit `equalityChecker` to `ChatListController`. Without value equality, every `syncSnapshot` call will treat surviving items with new object references as modified.

### 7. Customizing Built-in Default Widgets Without Rewriting From Scratch
Every built-in widget (`ChatUnreadFloatingPill`, `ChatMentionFloatingPill`, `ChatDetachedBanner`, `ChatEdgeLoadingIndicator`, `ChatAutoTimeDivider`, `ChatFloatingDateCapsule`, `ChatSlotHighlightWrapper`) uses **English defaults** and exposes granular properties (`label`, `labelBuilder`, `accentColor`, `backgroundColor`, `borderColor`, `borderRadius`, `padding`, `textStyle`, `boxShadow`, `showArrow`, `arrowSize`, etc.).
- You can instantiate these default widgets directly inside `*OverlayBuilder` callbacks and change just 1–2 properties (for example, localizing text into Chinese, Japanese, or Arabic):

```dart
ChatListView<ChatMessage>(
  controller: _controller,
  itemBuilder: _buildItem,
  unreadOverlayBuilder: (context, state, onTap) => ChatUnreadFloatingPill(
    state: state,
    onTap: onTap,
    accentColor: const Color(0xFF0D9488),
    labelBuilder: (count) => '$count unread messages',
  ),
  mentionOverlayBuilder: (context, mentionIds, onTapNext) =>
      ChatMentionFloatingPill(
        mentionIds: mentionIds,
        onTapNext: onTapNext,
        labelBuilder: (count) => '@ $count mentions',
      ),
  detachedOverlayBuilder: (context, onReturnToLive) => ChatDetachedBanner(
    onReturnToLive: onReturnToLive,
    label: 'Viewing history archive · Back to latest',
  ),
)
```

### 8. Avoiding Duplicate Time Dividers
When `timestampMapper` is provided and `ChatTimeGroupingConfig.enableAutoTimeDivider` is `true` (default), `ChatItemSlotHost` automatically renders `ChatAutoTimeDivider` (or your `timeDividerBuilder`) above qualifying items.
- Do **not** also render another time divider inside `itemBuilder` using `meta.showTimeDivider` unless you first disable the built-in host divider with `ChatTimeGroupingConfig(enableAutoTimeDivider: false)`.

### 9. Preserving Cached `child` in `highlightBuilder` and `*TransitionBuilder`
In `highlightBuilder(context, animation, child)`, `insertTransitionBuilder`, and `removeTransitionBuilder`, always wrap the provided `child` parameter rather than rebuilding the message widget. `child` is cached by `ChatSlotContentScope`, ensuring 60/120fps animations cause **0** `itemBuilder` calls.

### 10. Desktop & Web Mouse-Drag Testing
On Web and desktop platforms, Flutter's default `ScrollBehavior.dragDevices` excludes `PointerDeviceKind.mouse` (mouse wheel and trackpad two-finger pan work automatically, including trackpad `onUserScrollTowardHistory`). If you also want left-click mouse dragging to scroll the list, include `PointerDeviceKind.mouse` in your app's `ScrollBehavior.dragDevices` (as demonstrated in `example/`).

### 11. Controller Disposal & Scroll Control
- Always call `controller.dispose()` in `State.dispose()`.
- Do not call `controller.scrollController.jumpTo(...)` directly for item navigation — use `controller.jumpToId(...)`, `controller.animateToId(...)`, `controller.scrollToBottom(...)`, `controller.jumpToFirstUnread()`, or `controller.jumpToNextMention()`, which coordinate center re-anchoring and temporarily suspend edge pagination during programmatic motion.

---

## Controller API Overview

| Method / Property | Description |
| --- | --- |
| `setInitialItems(items)` | Replaces all items in `0ms` batch-suppressed mode and anchors at bottom (`index 0`). |
| `insertBottom(item, {isSelf, policy, isMention})` | Inserts a single newest message at `index 0`; auto-scrolls or retains off-bottom anchor + increments unread count. |
| `insertBatchBottom(items, {policy, mentionIds})` | Inserts a batch at `index 0` with per-item animations suppressed for 60/120fps stability. |
| `appendOlder(olderItems)` | Appends older history items to the tail with `0.0px` off-bottom visual drift. |
| `prependNewer(newerItems)` | Prepends newer slice items at `index 0` in `detached` mode. |
| `updateById(id, newItem)` / `updateWhere(id, fn)` | `O(1)` single-slot update with **0** sibling rebuilds. |
| `removeById(id, {animate = true})` | Smooth height-collapse removal for mounted items; instant removal for offscreen items. |
| `syncSnapshot(snapshot)` | `O(N)` keyed diff synchronization reusing all surviving `ChatItemSlot` instances. |
| `jumpToId(id, {alignment, highlight})` | Single-frame `O(1)` center-reanchored jump (`0.0` bottom, `0.5` center, `1.0` top). |
| `animateToId(id, {alignment, duration, curve, highlight})` | Direct pixel animation for nearby items or two-stage bridged smooth scroll across thousands of items. |
| `scrollToBottom({animate})` | Scrolls or jumps to newest bottom edge and clears unread count. |
| `jumpToFirstUnread()` / `jumpToNextMention()` | Navigates to locked `firstUnreadId` or pops and navigates to next `@mention` ID. |
| `enterDetachedWindow({items, anchorId, ...})` | Opens an isolated historical slice in 1 frame with bidirectional pagination enabled. |
| `returnToLiveWindow({latestItems, highlightNewest})` | Switches from `detached` mode back to `ChatWindowMode.live`. |
| `resetForNewConversation({initialItems})` | Increments `sessionEpoch` (discarding stale in-flight pagination Futures) and resets all trackers. |

---

## Configuration Classes Overview

- **`ChatListConfig`**: Aggregates `shortListGravity`, `cacheExtent` (`300.0`), `padding`, `showScrollbar`, `physics` (`ChatScrollPhysics`), and all 5 sub-configs below.
- **`ChatAutoScrollConfig`**: `nearBottomThreshold` (`50.0`), `scrollDuration` (`220ms`), `scrollCurve`, `compensateViewportShrink` (`true`), `followBottomItemGrowth` (`true`), `unreadPillNavigatesToFirstUnread` (`false`).
- **`ChatItemAnimationConfig`**: Toggle/duration/curve for `insert`, `remove`, and `morph` animations, `highlightDuration` (`1100ms`), `burstWindow` (`150ms`), and `burstMaxItems` (`3`).
- **`ChatVisibilityConfig`**: `enabled` (`true`), `minVisibleFraction` (`0.5`), `dwellDuration` (`200ms`).
- **`ChatTimeGroupingConfig`**: `enableAutoTimeDivider` (`true`), `dividerInterval` (`5 minutes`), `enableFloatingDateCapsule` (`true`), `floatingCapsuleHideDelay` (`1200ms`).
- **`ChatPaginationConfig`**: `preloadTriggerDistance` (`240.0`), `maxSoftEmptyRetries` (`3`), `softEmptyRetryDelay` (`120ms`).

---

## Running the Benchmark Example & Tests

```bash
# Static analysis (package & example)
flutter analyze
cd example && flutter analyze

# Run all 5 automated test suites
flutter test

# Launch the interactive Material 3 benchmark workbench locally
cd example && flutter run
```

---

## Additional Information

- [中文文档 (Chinese Documentation)](README_zh.md)
- Live Web Benchmark: https://matkurban.github.io/xue_hua_chat_list_view/
- Repository: https://github.com/Matkurban/xue_hua_chat_list_view
