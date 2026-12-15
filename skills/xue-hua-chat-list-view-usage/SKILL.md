---
name: xue-hua-chat-list-view-usage
description: >-
  Integrate and control ChatListView and ChatListController from chat_list_view.
  Use when building an IM or AI chat message list, inserting or updating single
  messages without sibling rebuilds, handling short-list top/bottom gravity,
  compensating keyboard insets, jumping by message ID, or wiring bidirectional
  Live/Detached pagination and dwell exposure read receipts.
---

# chat_list_view usage

Authoritative usage guide for `ChatListView<T>` and `ChatListController<T>` in `xue_hua_chat_list_view` 1.0.0.

Import:

```dart
import 'package:xue_hua_chat_list_view/xue_hua_chat_list_view.dart';
```

`chat_list_view` depends purely on `flutter: sdk: flutter` (`package:flutter/widgets.dart` & `rendering.dart`) with zero third-party dependencies and zero `material_ui` coupling.

## Core Rules & Guidelines

1. **Strict Chronological Index Convention (`0` = Newest)**:
   - Across **every** API (`initialItems`, `setInitialItems`, `insertBatchBottom`, `appendOlder`, `prependNewer`, `syncSnapshot`, `ChatPageResult.items`, `enterDetachedWindow`), **`index 0` is ALWAYS the newest message** (closest to the bottom composer), and **`index length - 1` is ALWAYS the oldest message** (closest to the top history edge).
   - Never pass ascending `[oldest -> newest]` lists; reverse ascending DB results (`list.reversed.toList()`) before passing them in.
2. **Stable Unique String IDs (`idMapper`)**:
   - `idMapper: (T item) => String` MUST return a globally unique, immutable string ID per message. If an optimistic local message swaps temporary ID for server ID, either keep a stable client UUID as the `idMapper` key or sync via `syncSnapshot`.
3. **Own & Dispose `ChatListController<T>` in `State`**:
   - Create `ChatListController<T>` in `State.initState` and ALWAYS call `controller.dispose()` in `State.dispose` to release per-item `ValueNotifier` slots, dwell exposure timers, and highlight frame callbacks.
4. **Zero Sibling Rebuilds via Per-Slot Updates**:
   - Use `controller.updateById(id, newItem)` or `controller.updateWhere(id, (old) => old.copyWith(...))` for upload progress, streaming AI tokens, recall morphing, translation expansion, or burn-after-reading countdowns. Only that single `ChatItemSlot<T>` rebuilds; all sibling visible items rebuild **0** times.
   - If you use declarative state (Bloc / Riverpod / Signals), call `controller.syncSnapshot(newestFirstList)` and provide immutable `==` (or `equalityChecker`) on `T` so unchanged surviving slots do not rebuild.
5. **Keyboard & Emoji Panel Inset Compensation (Never Double-Apply)**:
   - If the parent `Scaffold(resizeToAvoidBottomInset: true)` or a `Column` with an inline emoji panel already shrinks `ChatListView`'s layout height by `Δh`, keep `bottomInset: 0.0` (the default) — `RenderChatViewport` automatically detects constraint shrinkage `Δh` in the same layout pass!
   - Pass `bottomInset: MediaQuery.viewInsetsOf(context).bottom` **only** when the keyboard overlays `ChatListView` without shrinking its parent layout constraints (e.g., `resizeToAvoidBottomInset: false`).
6. **`Live` vs `Detached` Window Contract**:
   - Default mode is `ChatWindowMode.live` (upward scroll calls `onLoadOlder(oldestItem)`).
   - To open an old search hit or deep reply thousands of messages back without loading intermediate pages, call `controller.enterDetachedWindow(items: sliceNewestFirst, anchorId: targetId)`. In `detached` mode, scrolling up calls `onLoadOlder(oldestItem)` and scrolling down calls `onLoadNewer(newestItem)`. When `onLoadNewer` returns `hasMore: false`, the controller automatically promotes back to `ChatWindowMode.live`.
   - While `controller.windowMode == ChatWindowMode.detached`, **do not** call `insertBottom` with live incoming socket messages (that would splice newest live messages onto an old historical slice). Instead, persist incoming messages in your repository, and if the local user sends a message, call `controller.returnToLiveWindow(latestItems: latestSlice)` first.
7. **Dismiss Keyboard Cleanly on Real User History Drag**:
   - Wire `onUserScrollTowardHistory: () => FocusScope.of(context).unfocus()`. It fires strictly on real touch, mouse-drag, or trackpad gestures toward older history — never on `jumpToId`, `animateToId`, `scrollToBottom`, `insertBottom`, or visual anchor corrections.

## Do Not Use (Anti-Patterns)

- Do **not** wrap `ChatListView` in `SingleChildScrollView`, `CustomScrollView`, or `IntrinsicHeight` (`ChatListView` must receive bounded height constraints, such as inside `Expanded` or `Scaffold.body`).
- Do **not** enable or look for `shrinkWrap: true` — use `ChatListConfig(shortListGravity: ChatShortListGravity.top)` (WeChat top-aligned default) or `ChatShortListGravity.bottom` (Telegram bottom-aligned).
- Do **not** manually call `controller.scrollController.jumpTo(...)` to fight anchor retention; use `controller.jumpToId(...)`, `controller.animateToId(...)`, `controller.scrollToBottom(...)`, `controller.jumpToFirstUnread()`, or `controller.jumpToNextMention()`.
- Do **not** import internal files under `package:chat_list_view/src/...`. Only import `package:chat_list_view/chat_list_view.dart`.

## Minimal Compiling Example

```dart
import 'package:xue_hua_chat_list_view/xue_hua_chat_list_view.dart';
import 'package:flutter/widgets.dart';

class ChatMsg {
  const ChatMsg({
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

class ChatRoomView extends StatefulWidget {
  const ChatRoomView({super.key, required this.initialNewestFirst});

  final List<ChatMsg> initialNewestFirst;

  @override
  State<ChatRoomView> createState() => _ChatRoomViewState();
}

class _ChatRoomViewState extends State<ChatRoomView> {
  late final ChatListController<ChatMsg> _controller;

  @override
  void initState() {
    super.initState();
    _controller = ChatListController<ChatMsg>(
      idMapper: (ChatMsg m) => m.id,
      timestampMapper: (ChatMsg m) => m.createdAt,
      initialItems: widget.initialNewestFirst,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ChatListView<ChatMsg>(
      controller: _controller,
      timestampMapper: (ChatMsg m) => m.createdAt,
      onUserScrollTowardHistory: () => FocusScope.of(context).unfocus(),
      config: const ChatListConfig(
        shortListGravity: ChatShortListGravity.top,
        showScrollbar: true,
      ),
      itemBuilder: (BuildContext context, ChatMsg item, ChatItemBuildMeta meta) {
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Text(item.text),
        );
      },
    );
  }
}
```

## Full API References

- [ChatListView & Configs](references/chat-list-view.md) — `ChatListView<T>` constructor, callbacks, and all 6 immutable configuration classes.
- [ChatListController & Models](references/chat-list-controller.md) — `ChatListController<T>` CRUD, navigation, pagination, detached slices, and reactive listenables.
- For styling or customizing the default floating pills, banners, loading spinner, time divider, and date capsule, load the `chat-list-view-overlays` skill.
