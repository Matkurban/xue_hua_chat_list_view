# ChatListController\<T\> & Models

- Import: `package:xue_hua_chat_list_view/xue_hua_chat_list_view.dart`
- Ordering invariant: `index 0` is **newest** (bottom edge), `index length - 1` is **oldest** (top edge).

## Constructor

```dart
ChatListController<T>({
  required ChatItemIdMapper<T> idMapper,
  ChatItemTimestampMapper<T>? timestampMapper,
  ChatItemEqualityChecker<T>? equalityChecker,
  List<T> initialItems = const [],
  ChatListConfig config = const ChatListConfig(),
  ChatPageLoader<T>? onLoadOlder,
  ChatPageLoader<T>? onLoadNewer,
  ChatItemsExposedCallback? onItemsExposed,
  Future<List<T>?> Function(String targetId)? onResolveMissingItemWindow,
  DateTime Function()? burstClock,
})
```

- `onResolveMissingItemWindow`: Optional async callback invoked by `jumpToId` / `animateToId` when `targetId` is not currently in memory. If it returns a non-empty context slice containing `targetId`, the controller automatically enters `ChatWindowMode.detached` and lands on `targetId`.

## Reactive Listenables & Getters

- `items` (`List<T>`), `length` (`int`), `isEmpty` (`bool`), `isNotEmpty` (`bool`)
- `isNearBottom` (`bool`), `unreadState` (`ChatUnreadState`), `unreadStateListenable` (`ValueListenable<ChatUnreadState>`)
- `mentionIds` (`List<String>`), `mentionIdsListenable` (`ValueListenable<List<String>>`)
- `windowMode` (`ChatWindowMode`), `windowModeListenable` (`ValueListenable<ChatWindowMode>`)
- `olderPaginationListenable` (`ValueListenable<ChatPaginationStatus>`)
- `newerPaginationListenable` (`ValueListenable<ChatPaginationStatus>`)
- `visibilityReportListenable` (`ValueListenable<ChatVisibilityReport>`)
- `topVisibleDateNotifier` (`ValueNotifier<DateTime?>`)
- `scrollSourceNotifier` (`ValueNotifier<ChatScrollSource>`)
- `sessionEpoch` (`int`), `isBurstSuppressingAnimations` (`bool`)

## `O(1)` Lookup Methods

- `T? itemById(String id)`
- `T itemAt(int index)`
- `int indexOfId(String id)` (returns `-1` if absent)
- `bool containsId(String id)`

## Mutation Methods

- `void setInitialItems(List<T> initialItems)` — `0ms` batch-suppressed replacement anchored at newest (`index 0`).
- `void insertBottom(T item, {bool isSelf = false, ChatInsertScrollPolicy? policy, bool isMention = false})` — Inserts single newest item at `index 0`. Defaults to `alwaysScrollToBottom` when `isSelf == true`, or `autoWhenNearBottom` when `isSelf == false` (retaining off-bottom visual anchor and incrementing unread count when `!isNearBottom`).
- `void insertBatchBottom(List<T> batchItems, {ChatInsertScrollPolicy policy = ChatInsertScrollPolicy.autoWhenNearBottom, List<String> mentionIds = const []})` — Inserts batch (`[newest, ..., oldestOfBatch]`) at `index 0` in `0ms` burst-suppressed mode.
- `void appendOlder(List<T> olderItems)` — Appends older history (`[newerHistory, ..., oldestHistory]`) to tail with `0.0px` off-bottom drift.
- `void prependNewer(List<T> newerItems)` — Prepends newer slice items at `index 0` in `detached` mode.
- `bool updateById(String id, T newItem)` — `O(1)` single-slot update; **0** sibling rebuilds.
- `bool updateWhere(String id, T Function(T current) updater)` — `O(1)` closure update; **0** sibling rebuilds.
- `bool removeById(String id, {bool animate = true})` — Collapses mounted items smoothly before removal; removes offscreen items immediately.
- `void syncSnapshot(List<T> snapshot)` — `O(N)` keyed diff synchronization reusing surviving slots.
- `void addMentions(List<String> ids)` & `void clearUnread()`.

## Navigation & Window Methods

- `Future<bool> jumpToId(String id, {double alignment = 0.5, bool highlight = false})` — Single-frame `O(1)` re-anchored jump (`alignment`: `0.0` bottom edge, `0.5` center, `1.0` top edge).
- `Future<bool> animateToId(String id, {double alignment = 0.5, Duration duration = const Duration(milliseconds: 360), Curve curve = Curves.easeOutCubic, bool highlight = true})` — Direct pixel scroll for nearby items (`<= 22` slots) or two-stage bridged smooth scroll across thousands of items.
- `Future<void> scrollToBottom({bool animate = true})`
- `Future<bool> jumpToFirstUnread({bool animate = true, bool highlight = true})`
- `Future<bool> jumpToNextMention({bool animate = true, bool highlight = true})`
- `void highlightItem(String id)`
- `Future<void> loadOlder()` & `Future<void> loadNewer()`
- `void enterDetachedWindow({required List<T> items, required String anchorId, double alignment = 0.5, bool highlight = true})`
- `void returnToLiveWindow({List<T>? latestItems, bool highlightNewest = false})`
- `void resetForNewConversation({List<T> initialItems = const []})` — Increments `sessionEpoch` so any in-flight pagination Futures from the previous conversation are silently discarded.
- `void dispose()`
