# ChatListView\<T\> & Configurations

- Import: `package:xue_hua_chat_list_view/xue_hua_chat_list_view.dart`
- Kind: public `StatefulWidget` (`ChatListView<T>`) + `const` immutable configuration classes.

## `ChatListView<T>` Constructor

```dart
const ChatListView({
  Key? key,
  required ChatListController<T> controller,
  required ChatItemWidgetBuilder<T> itemBuilder,
  ChatListConfig config = const ChatListConfig(),
  double bottomInset = 0.0,
  ChatItemTimestampMapper<T>? timestampMapper,
  ChatPageLoader<T>? onLoadOlder,
  ChatPageLoader<T>? onLoadNewer,
  ChatItemsExposedCallback? onItemsExposed,
  VoidCallback? onUserScrollTowardHistory,
  VoidCallback? onReturnToLiveRequested,
  bool showOverlays = true,
  Widget? emptyPlaceholder,
  ChatHighlightBuilder? highlightBuilder,
  ChatItemTransitionBuilder? insertTransitionBuilder,
  ChatItemTransitionBuilder? removeTransitionBuilder,
  ChatDateCapsuleBuilder? dateCapsuleBuilder,
  ChatTimeDividerBuilder? timeDividerBuilder,
  ChatUnreadOverlayBuilder? unreadOverlayBuilder,
  ChatMentionOverlayBuilder? mentionOverlayBuilder,
  ChatDetachedOverlayBuilder? detachedOverlayBuilder,
})
```

### Key Parameters

- **`controller`** — `ChatListController<T>` (required). Owns slots, scroll state, pagination epoch, unread/mention queues, and exposure timers.
- **`itemBuilder`** — `Widget Function(BuildContext context, T item, ChatItemBuildMeta meta)` (required). Builds a single message widget. `meta` provides `index` (`0` = newest), `showTimeDivider`, `formattedTime`, and `isHighlighted`.
- **`config`** — `ChatListConfig`, default `const ChatListConfig()`.
- **`bottomInset`** — `double` (`>= 0.0`), default `0.0`. Additional bottom padding for overlaying keyboards/panels. Keep `0.0` if parent layout constraints already shrink when the keyboard opens.
- **`timestampMapper`** — `DateTime? Function(T item)?`. Enables automatic inline time dividers and the floating sticky date capsule.
- **`onLoadOlder`** — `Future<ChatPageResult<T>> Function(T? oldestCursor)?`. Triggered near the top history edge in both `live` and `detached` modes.
- **`onLoadNewer`** — `Future<ChatPageResult<T>> Function(T? newestCursor)?`. Triggered near the bottom edge in `detached` mode. Returning `ChatPageResult(items: ..., hasMore: false)` automatically promotes the window back to `ChatWindowMode.live`.
- **`onItemsExposed`** — `void Function(List<String> exposedIds)?`. Batched read-receipt / burn-after-reading callback after items stay above `minVisibleFraction` for `dwellDuration`.
- **`onUserScrollTowardHistory`** — `VoidCallback?`. Fired once per real user touch/mouse/trackpad drag toward older history.
- **`onReturnToLiveRequested`** — `VoidCallback?`. Custom handler when tapping the detached-mode banner (defaults to `controller.returnToLiveWindow`).
- **`showOverlays`** — `bool`, default `true`. Toggles the entire built-in overlay stack.
- **`emptyPlaceholder`** — `Widget?`. Displayed when `controller.isEmpty` is `true`.

---

## Configuration Classes (All `const` with `copyWith`)

### 1. `ChatListConfig`

```dart
const ChatListConfig({
  ChatShortListGravity shortListGravity = ChatShortListGravity.top,
  double cacheExtent = 300.0,
  EdgeInsets padding = EdgeInsets.zero,
  bool showScrollbar = false,
  ScrollPhysics? physics, // defaults to ChatScrollPhysics()
  ChatAutoScrollConfig autoScrollConfig = const ChatAutoScrollConfig(),
  ChatItemAnimationConfig animationConfig = const ChatItemAnimationConfig(),
  ChatVisibilityConfig visibilityConfig = const ChatVisibilityConfig(),
  ChatTimeGroupingConfig timeGroupingConfig = const ChatTimeGroupingConfig(),
  ChatPaginationConfig paginationConfig = const ChatPaginationConfig(),
})
```

### 2. `ChatAutoScrollConfig`

- `nearBottomThreshold` (`double`, default `50.0`): Max distance in pixels from bottom edge considered `isNearBottom == true`.
- `scrollDuration` (`Duration`, default `220ms`) & `scrollCurve` (`Curve`, default `Curves.easeOutCubic`).
- `compensateViewportShrink` (`bool`, default `true`): Same-frame scroll compensation when keyboard shrinks viewport.
- `followBottomItemGrowth` (`bool`, default `true`): Stay pinned to bottom when newest item grows taller (AI streaming).
- `unreadPillNavigatesToFirstUnread` (`bool`, default `false`): When `true`, tapping the default unread pill jumps to `firstUnreadId` instead of scrolling straight to bottom.

### 3. `ChatItemAnimationConfig`

- `enableInsertAnimation` (`bool`, default `true`), `insertDuration` (`200ms`), `insertCurve` (`Curves.easeOutCubic`).
- `enableRemoveAnimation` (`bool`, default `true`), `removeDuration` (`220ms`), `removeCurve` (`Curves.easeInOutCubic`).
- `enableMorphAnimation` (`bool`, default `true`), `morphDuration` (`180ms`), `morphCurve` (`Curves.easeOutCubic`).
- `highlightDuration` (`Duration`, default `1100ms`).
- `burstWindow` (`Duration`, default `150ms`) & `burstMaxItems` (`int`, default `3`): More than 3 single live insertions within `150ms` automatically trips the burst gate to skip animations and lock 60/120fps.

### 4. `ChatVisibilityConfig`

- `enabled` (`bool`, default `true`).
- `minVisibleFraction` (`double`, default `0.5`, range `(0.0, 1.0]`).
- `dwellDuration` (`Duration`, default `200ms`).

### 5. `ChatTimeGroupingConfig`

- `enableAutoTimeDivider` (`bool`, default `true`).
- `dividerInterval` (`Duration`, default `5 minutes`).
- `enableFloatingDateCapsule` (`bool`, default `true`).
- `floatingCapsuleHideDelay` (`Duration`, default `1200ms`).

### 6. `ChatPaginationConfig`

- `preloadTriggerDistance` (`double`, default `240.0`).
- `maxSoftEmptyRetries` (`int`, default `3`): Max automatic retries when `ChatPageLoader` returns `items: []` with `hasMore: true`.
- `softEmptyRetryDelay` (`Duration`, default `120ms`).
