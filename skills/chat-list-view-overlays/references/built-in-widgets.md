# Built-in Default Widgets & `ChatDateFormatter`

All default widgets live in `package:xue_hua_chat_list_view/xue_hua_chat_list_view.dart` and require zero Material or Cupertino dependencies.

## 1. `ChatUnreadFloatingPill`

```dart
const ChatUnreadFloatingPill({
  Key? key,
  required ChatUnreadState state,
  required VoidCallback onTap,
  String Function(int unreadCount)? labelBuilder, // default: '$count new' / '99+ new'
  int maxCount = 99,
  bool showWhenNoUnread = true,
  Color accentColor = const Color(0xFF2563EB),
  Color backgroundColor = const Color(0xF5FFFFFF),
  Color? badgeBackgroundColor,
  Color badgeTextColor = const Color(0xFFFFFFFF),
  BorderRadiusGeometry borderRadius = const BorderRadius.all(Radius.circular(20)),
  BorderRadiusGeometry badgeBorderRadius = const BorderRadius.all(Radius.circular(10)),
  EdgeInsetsGeometry? padding,
  EdgeInsetsGeometry badgePadding = const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
  TextStyle? badgeTextStyle,
  List<BoxShadow>? boxShadow,
  double arrowSize = 14.0,
})
```

## 2. `ChatMentionFloatingPill`

```dart
const ChatMentionFloatingPill({
  Key? key,
  required List<String> mentionIds,
  required VoidCallback onTapNext,
  String Function(int count)? labelBuilder, // default: '@ 1 mention' / '@ N mentions'
  Color accentColor = const Color(0xFFDC2626),
  Color backgroundColor = const Color(0xF5FFFFFF),
  Color? borderColor,
  BorderRadiusGeometry borderRadius = const BorderRadius.all(Radius.circular(20)),
  EdgeInsetsGeometry padding = const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
  TextStyle? textStyle,
  List<BoxShadow>? boxShadow,
  bool showArrow = true,
  double arrowSize = 12.0,
})
```

## 3. `ChatDetachedBanner`

```dart
const ChatDetachedBanner({
  Key? key,
  required VoidCallback onReturnToLive,
  String label = 'Viewing older messages · Return to latest',
  Color accentColor = const Color(0xFF1D4ED8),
  Color backgroundColor = const Color(0xF5EFF6FF),
  Color? borderColor,
  BorderRadiusGeometry borderRadius = const BorderRadius.all(Radius.circular(18)),
  EdgeInsetsGeometry padding = const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
  TextStyle? textStyle,
  List<BoxShadow>? boxShadow,
  bool showArrow = true,
  double arrowSize = 13.0,
})
```

## 4. `ChatEdgeLoadingIndicator`

```dart
const ChatEdgeLoadingIndicator({
  Key? key,
  required ValueListenable<ChatPaginationStatus> statusListenable,
  VoidCallback? onRetry,
  String errorLabel = 'Failed to load · Tap to retry',
  Color accentColor = const Color(0xFF2563EB),
  Color backgroundColor = const Color(0xEBFFFFFF),
  Color errorBackgroundColor = const Color(0xFFFEF2F2),
  BorderRadiusGeometry borderRadius = const BorderRadius.all(Radius.circular(14)),
  EdgeInsetsGeometry padding = const EdgeInsets.all(6),
  EdgeInsetsGeometry errorPadding = const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
  TextStyle? errorTextStyle,
  double spinnerSize = 16.0,
  double strokeWidth = 2.0,
  List<BoxShadow>? boxShadow,
})
```

## 5. `ChatAutoTimeDivider`

```dart
const ChatAutoTimeDivider({
  Key? key,
  required String label,
  Color backgroundColor = const Color(0x14000000),
  Color textColor = const Color(0xFF64748B),
  TextStyle? textStyle,
  BorderRadiusGeometry borderRadius = const BorderRadius.all(Radius.circular(10)),
  EdgeInsetsGeometry padding = const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
  EdgeInsetsGeometry margin = const EdgeInsets.symmetric(vertical: 8),
  AlignmentGeometry alignment = Alignment.center,
})
```

## 6. `ChatFloatingDateCapsule`

```dart
const ChatFloatingDateCapsule({
  Key? key,
  required ValueListenable<DateTime?> dateListenable,
  required ValueListenable<bool> scrollingListenable,
  required ChatTimeGroupingConfig config,
  ChatDateCapsuleBuilder? capsuleBuilder,
  String Function(DateTime date)? dateFormatter,
  Color backgroundColor = const Color(0xD91E293B),
  Color textColor = const Color(0xFFFFFFFF),
  TextStyle? textStyle,
  BorderRadiusGeometry borderRadius = const BorderRadius.all(Radius.circular(12)),
  EdgeInsetsGeometry padding = const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
  List<BoxShadow>? boxShadow,
  Duration fadeDuration = const Duration(milliseconds: 180),
})
```

## 7. `ChatSlotHighlightWrapper`

```dart
const ChatSlotHighlightWrapper({
  Key? key,
  required ValueListenable<double> highlightListenable,
  required Widget child,
  ChatHighlightBuilder? highlightBuilder,
  Color highlightColor = const Color(0xFFF59E0B),
  double peakAlpha = 0.24,
  BorderRadiusGeometry borderRadius = const BorderRadius.all(Radius.circular(8)),
})
```

## 8. `ChatDateFormatter`

- `ChatDateFormatter.shouldShowDivider({required DateTime? current, required DateTime? older, required Duration interval})`
- `ChatDateFormatter.formatDividerTime(DateTime timestamp, {DateTime? now})` -> `'HH:mm'`, `'MM-dd HH:mm'`, or `'yyyy-MM-dd HH:mm'`.
- `ChatDateFormatter.formatCapsuleDate(DateTime date, {DateTime? now, String todayLabel = 'Today', String yesterdayLabel = 'Yesterday'})` -> `'Today'`, `'Yesterday'`, or `'yyyy-MM-dd'`.
