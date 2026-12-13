import 'package:xue_hua_chat_list_view/xue_hua_chat_list_view.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

class _JumpMsg {
  const _JumpMsg(this.id, this.height);
  final String id;
  final double height;
}

void main() {
  group('Short-list zero-shrinkWrap gravity, keyboard delta, and O(1) jump', () {
    testWidgets(
      'short list aligns top (WeChat) and bottom (Telegram) without ShrinkWrappingViewport',
      (WidgetTester tester) async {
        final controller = ChatListController<_JumpMsg>(
          idMapper: (_JumpMsg m) => m.id,
          initialItems: const <_JumpMsg>[
            _JumpMsg('m_0', 80), // newest
            _JumpMsg('m_1', 80),
            _JumpMsg('m_2', 80), // oldest
          ],
        );

        Widget buildHarness(ChatShortListGravity gravity, {double inset = 0}) {
          return Directionality(
            textDirection: TextDirection.ltr,
            child: Align(
              alignment: Alignment.topLeft,
              child: SizedBox(
                width: 400,
                height: 600,
                child: ChatListView<_JumpMsg>(
                  controller: controller,
                  bottomInset: inset,
                  showOverlays: false,
                  config: ChatListConfig(shortListGravity: gravity),
                  itemBuilder: (BuildContext ctx, _JumpMsg item, _) {
                    return SizedBox(
                      key: ValueKey<String>('box_${item.id}'),
                      height: item.height,
                      child: Text(item.id),
                    );
                  },
                ),
              ),
            ),
          );
        }

        await tester.pumpWidget(buildHarness(ChatShortListGravity.top));
        await tester.pump();

        // Ensure zero RenderShrinkWrappingViewport exists in render tree.
        final Iterable<RenderObject> allRenderObjects = tester.allRenderObjects;
        expect(
          allRenderObjects.whereType<RenderShrinkWrappingViewport>(),
          isEmpty,
        );
        expect(allRenderObjects.whereType<RenderChatViewport>(), isNotEmpty);

        // Gravity.top: oldest m_2 at [0..80], m_1 at [80..160], newest m_0 at [160..240].
        expect(
          tester.getTopLeft(find.byKey(const ValueKey<String>('box_m_2'))).dy,
          closeTo(0.0, 0.1),
        );
        expect(
          tester
              .getBottomLeft(find.byKey(const ValueKey<String>('box_m_0')))
              .dy,
          closeTo(240.0, 0.1),
        );

        // Keyboard pops up 300px -> newViewport = 300 > total 240 -> 0px shift!
        await tester.pumpWidget(
          buildHarness(ChatShortListGravity.top, inset: 300),
        );
        await tester.pump();
        expect(
          tester.getTopLeft(find.byKey(const ValueKey<String>('box_m_2'))).dy,
          closeTo(0.0, 0.1),
        );
        expect(
          tester
              .getBottomLeft(find.byKey(const ValueKey<String>('box_m_0')))
              .dy,
          closeTo(240.0, 0.1),
        );

        // Now Keyboard pops up 420px -> newViewport = 180 < total 240 -> pushes up by exact 60px!
        await tester.pumpWidget(
          buildHarness(ChatShortListGravity.top, inset: 420),
        );
        await tester.pump();
        expect(
          tester
              .getBottomLeft(find.byKey(const ValueKey<String>('box_m_0')))
              .dy,
          closeTo(180.0, 0.1),
        );
        expect(
          tester.getTopLeft(find.byKey(const ValueKey<String>('box_m_2'))).dy,
          closeTo(-60.0, 0.1),
        );

        // Switch to Gravity.bottom with inset 0: items stick to bottom [360..600].
        await tester.pumpWidget(buildHarness(ChatShortListGravity.bottom));
        await tester.pump();
        expect(
          tester.getTopLeft(find.byKey(const ValueKey<String>('box_m_2'))).dy,
          closeTo(360.0, 0.1),
        );
        expect(
          tester
              .getBottomLeft(find.byKey(const ValueKey<String>('box_m_0')))
              .dy,
          closeTo(600.0, 0.1),
        );

        controller.dispose();
      },
    );

    testWidgets(
      'O(1) single-frame jumpToId across 1000 items with dead-space-free edge clamping',
      (WidgetTester tester) async {
        final items = List<_JumpMsg>.generate(
          1000,
          (int i) => _JumpMsg('id_$i', 60.0 + (i % 5) * 10.0),
        );
        final controller = ChatListController<_JumpMsg>(
          idMapper: (_JumpMsg m) => m.id,
          initialItems: items,
        );

        await tester.pumpWidget(
          Directionality(
            textDirection: TextDirection.ltr,
            child: Align(
              alignment: Alignment.topLeft,
              child: SizedBox(
                width: 400,
                height: 600,
                child: ChatListView<_JumpMsg>(
                  controller: controller,
                  showOverlays: false,
                  itemBuilder: (BuildContext ctx, _JumpMsg item, _) {
                    return SizedBox(
                      key: ValueKey<String>('item_${item.id}'),
                      height: item.height,
                      child: Text(item.id),
                    );
                  },
                ),
              ),
            ),
          ),
        );
        await tester.pump();

        // Single-frame jump across 500 items to center alignment (0.5).
        final bool found = await controller.jumpToId(
          'id_500',
          alignment: 0.5,
          highlight: true,
        );
        expect(found, isTrue);
        await tester.pump(); // Exactly 1 frame!

        final Finder target500 = find.byKey(
          const ValueKey<String>('item_id_500'),
        );
        expect(target500, findsOneWidget);
        expect(tester.getCenter(target500).dy, closeTo(300.0, 0.5));
        expect(controller.store.slotById('id_500')!.isHighlighted, isTrue);

        // Jump to 2nd oldest item (id_998) with alignment 0.0 (would leave top blank in Flutter Viewport):
        // RenderChatViewport must clamp top so id_999 top edge is flush at 0.0px!
        await controller.jumpToId('id_998', alignment: 0.0);
        await tester.pump();
        final Finder oldest999 = find.byKey(
          const ValueKey<String>('item_id_999'),
        );
        expect(oldest999, findsOneWidget);
        expect(tester.getTopLeft(oldest999).dy, closeTo(0.0, 0.5));

        // Jump to 2nd newest item (id_1) with alignment 1.0:
        // RenderChatViewport must clamp bottom so id_0 bottom edge is flush at 600.0px!
        await controller.jumpToId('id_1', alignment: 1.0);
        await tester.pump();
        final Finder newest0 = find.byKey(const ValueKey<String>('item_id_0'));
        expect(newest0, findsOneWidget);
        expect(tester.getBottomLeft(newest0).dy, closeTo(600.0, 0.5));

        // Bridged smooth animateToId across 600 items lands centered on id_600.
        final Future<bool> animFuture = controller.animateToId(
          'id_600',
          alignment: 0.5,
          highlight: true,
        );
        await tester.pumpAndSettle();
        expect(await animFuture, isTrue);
        final Finder target600 = find.byKey(
          const ValueKey<String>('item_id_600'),
        );
        expect(target600, findsOneWidget);
        expect(tester.getCenter(target600).dy, closeTo(300.0, 0.5));

        controller.dispose();
      },
    );
  });
}
