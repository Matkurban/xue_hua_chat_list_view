import 'package:xue_hua_chat_list_view/xue_hua_chat_list_view.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

class _BurstMsg {
  const _BurstMsg(this.id);
  final String id;
}

void main() {
  group('Burst gate degradation, dwell exposure receipts, and user gesture detection', () {
    test('ChatAnimationBurstGate trips during >3 items/150ms flood and recovers after cooldown', () {
      var now = DateTime(2026, 12, 13, 12, 0, 0);
      final gate = ChatAnimationBurstGate(clock: () => now);
      const animCfg = ChatItemAnimationConfig(
        burstWindow: Duration(milliseconds: 150),
        burstMaxItems: 3,
      );

      // First 3 single insertions within 150ms are allowed to animate.
      expect(gate.registerSingleInsertAndCheckAnimation(animCfg), isTrue);
      now = now.add(const Duration(milliseconds: 20));
      expect(gate.registerSingleInsertAndCheckAnimation(animCfg), isTrue);
      now = now.add(const Duration(milliseconds: 20));
      expect(gate.registerSingleInsertAndCheckAnimation(animCfg), isTrue);

      // 4th..20th within 150ms trip the burst gate!
      for (int i = 0; i < 15; i++) {
        now = now.add(const Duration(milliseconds: 5));
        expect(gate.registerSingleInsertAndCheckAnimation(animCfg), isFalse);
        expect(gate.isSuppressingAnimations, isTrue);
      }

      // Advance clock past 150ms window -> animation smoothly recovers!
      now = now.add(const Duration(milliseconds: 200));
      expect(gate.registerSingleInsertAndCheckAnimation(animCfg), isTrue);
      expect(gate.isSuppressingAnimations, isFalse);

      // Batch suppression scope always suppresses animations.
      gate.runBatchSuppressed(() {
        expect(gate.registerSingleInsertAndCheckAnimation(animCfg), isFalse);
      });
    });

    testWidgets(
      'dwell exposure debounces transient items (<200ms) and reports batched receipts (>=200ms)',
      (WidgetTester tester) async {
        final exposedBatches = <List<String>>[];
        final controller = ChatListController<_BurstMsg>(
          idMapper: (_BurstMsg m) => m.id,
          initialItems: List<_BurstMsg>.generate(
            20,
            (int i) => _BurstMsg('exp_$i'),
          ),
          onItemsExposed: (List<String> ids) => exposedBatches.add(ids),
          config: const ChatListConfig(
            visibilityConfig: ChatVisibilityConfig(
              minVisibleFraction: 0.5,
              dwellDuration: Duration(milliseconds: 200),
            ),
          ),
        );

        await tester.pumpWidget(
          Directionality(
            textDirection: TextDirection.ltr,
            child: SizedBox(
              width: 400,
              height: 400,
              child: ChatListView<_BurstMsg>(
                controller: controller,
                showOverlays: false,
                itemBuilder: (BuildContext ctx, _BurstMsg item, _) =>
                    SizedBox(height: 100, child: Text(item.id)),
              ),
            ),
          ),
        );
        await tester.pump();

        // After only 100ms (< 200ms dwell), zero items should be reported exposed.
        await tester.pump(const Duration(milliseconds: 100));
        expect(exposedBatches, isEmpty);

        // Jump away to exp_15 BEFORE 200ms elapses -> cancels timers for exp_0..exp_3!
        await controller.jumpToId('exp_15', alignment: 0.5);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 120));
        expect(exposedBatches, isEmpty);

        // Hold steady around exp_15 past full 200ms dwell threshold:
        await tester.pump(const Duration(milliseconds: 120));
        expect(exposedBatches, hasLength(1));
        expect(exposedBatches.first, contains('exp_15'));
        expect(exposedBatches.first, isNot(contains('exp_0')));

        // Continuing to stay on exp_15 must not duplicate already-exposed receipts.
        await tester.pump(const Duration(milliseconds: 300));
        expect(exposedBatches, hasLength(1));

        controller.dispose();
      },
    );

    testWidgets(
      'onUserScrollTowardHistory fires only on real user history drag, never on programmatic scroll',
      (WidgetTester tester) async {
        var userHistoryDrags = 0;
        final controller = ChatListController<_BurstMsg>(
          idMapper: (_BurstMsg m) => m.id,
          initialItems: List<_BurstMsg>.generate(
            40,
            (int i) => _BurstMsg('g_$i'),
          ),
        );

        await tester.pumpWidget(
          Directionality(
            textDirection: TextDirection.ltr,
            child: SizedBox(
              width: 400,
              height: 500,
              child: ChatListView<_BurstMsg>(
                controller: controller,
                showOverlays: false,
                onUserScrollTowardHistory: () => userHistoryDrags += 1,
                itemBuilder: (BuildContext ctx, _BurstMsg item, _) =>
                    SizedBox(height: 80, child: Text(item.id)),
              ),
            ),
          ),
        );
        await tester.pump();

        // Programmatic jump, animateToId, and insertBottom must NOT trigger callback.
        await controller.jumpToId('g_15', alignment: 0.5);
        await tester.pump();
        controller.scrollToBottom(animate: true);
        await tester.pumpAndSettle();
        controller.insertBottom(const _BurstMsg('g_live'), isSelf: true);
        await tester.pumpAndSettle();
        expect(userHistoryDrags, 0);

        // Real user finger drag downward on screen (scrolling UP toward older history):
        await tester.drag(
          find.byType(ChatListView<_BurstMsg>),
          const Offset(0, 180),
        );
        await tester.pumpAndSettle();
        expect(userHistoryDrags, 1);

        // Animated collapse removeById removes visible item cleanly after animation.
        expect(controller.containsId('g_live'), isTrue);
        controller.scrollToBottom(animate: false);
        await tester.pump();
        controller.removeById('g_live', animate: true);
        await tester.pumpAndSettle();
        expect(controller.containsId('g_live'), isFalse);

        controller.dispose();
      },
    );

    testWidgets(
      'default built-in widgets render pure English defaults and honor custom properties',
      (WidgetTester tester) async {
        final DateTime now = DateTime(2026, 12, 13, 15, 30);
        expect(ChatDateFormatter.formatCapsuleDate(now, now: now), 'Today');
        expect(
          ChatDateFormatter.formatCapsuleDate(
            now.subtract(const Duration(days: 1)),
            now: now,
          ),
          'Yesterday',
        );
        expect(
          ChatDateFormatter.formatCapsuleDate(
            now,
            now: now,
            todayLabel: 'CustomToday',
          ),
          'CustomToday',
        );

        final status = ValueNotifier<ChatPaginationStatus>(
          ChatPaginationStatus.error,
        );
        await tester.pumpWidget(
          Directionality(
            textDirection: TextDirection.ltr,
            child: Column(
              children: <Widget>[
                ChatUnreadFloatingPill(
                  state: const ChatUnreadState(
                    unreadCount: 5,
                    firstUnreadId: 'm_1',
                    isNearBottom: false,
                  ),
                  onTap: () {},
                ),
                ChatMentionFloatingPill(
                  mentionIds: const <String>['m_1', 'm_2'],
                  onTapNext: () {},
                ),
                ChatDetachedBanner(onReturnToLive: () {}),
                ChatEdgeLoadingIndicator(statusListenable: status),
                const ChatAutoTimeDivider(
                  label: '15:30',
                  backgroundColor: Color(0x22000000),
                ),
              ],
            ),
          ),
        );

        expect(find.text('5 new'), findsOneWidget);
        expect(find.text('@ 2 mentions'), findsOneWidget);
        expect(
          find.text('Viewing older messages · Return to latest'),
          findsOneWidget,
        );
        expect(find.text('Failed to load · Tap to retry'), findsOneWidget);
        expect(find.text('15:30'), findsOneWidget);
        status.dispose();
      },
    );
  });
}
