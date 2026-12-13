import 'package:xue_hua_chat_list_view/xue_hua_chat_list_view.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

class _AnchorMsg {
  const _AnchorMsg(this.id, this.height);
  final String id;
  final double height;
}

void main() {
  group('Same-frame off-bottom visual anchor retention (0.0px drift)', () {
    testWidgets(
      'retains exact 0.0px pixel position on head/tail insert, recall shrink, delete, and async image growth',
      (WidgetTester tester) async {
        final initial = List<_AnchorMsg>.generate(
          80,
          (int i) => _AnchorMsg('m_$i', 80.0),
        );
        final controller = ChatListController<_AnchorMsg>(
          idMapper: (_AnchorMsg m) => m.id,
          initialItems: initial,
          config: const ChatListConfig(
            animationConfig: ChatItemAnimationConfig(
              enableMorphAnimation: false,
              enableRemoveAnimation: false,
            ),
          ),
        );

        await tester.pumpWidget(
          Directionality(
            textDirection: TextDirection.ltr,
            child: Align(
              alignment: Alignment.topLeft,
              child: SizedBox(
                width: 400,
                height: 600,
                child: ChatListView<_AnchorMsg>(
                  controller: controller,
                  showOverlays: false,
                  config: const ChatListConfig(
                    animationConfig: ChatItemAnimationConfig(
                      enableMorphAnimation: false,
                      enableRemoveAnimation: false,
                    ),
                  ),
                  itemBuilder: (BuildContext ctx, _AnchorMsg item, _) {
                    return SizedBox(
                      key: ValueKey<String>('k_${item.id}'),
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

        // Jump off-bottom to m_30 centered in the viewport.
        await controller.jumpToId('m_30', alignment: 0.5);
        await tester.pump();

        final Finder readingTarget = find.byKey(
          const ValueKey<String>('k_m_30'),
        );
        expect(readingTarget, findsOneWidget);
        final double baselineTop = tester.getTopLeft(readingTarget).dy;
        expect(controller.isNearBottom, isFalse);

        // 1. Insert 1 single incoming message & 25 batch messages at bottom:
        controller.insertBottom(const _AnchorMsg('new_single', 90.0));
        await tester.pump();
        expect(tester.getTopLeft(readingTarget).dy, closeTo(baselineTop, 0.01));
        expect(controller.unreadState.unreadCount, 1);
        expect(controller.unreadState.firstUnreadId, 'new_single');

        controller.insertBatchBottom(
          List<_AnchorMsg>.generate(
            25,
            (int i) => _AnchorMsg('new_batch_$i', 75.0),
          ),
        );
        await tester.pump();
        expect(tester.getTopLeft(readingTarget).dy, closeTo(baselineTop, 0.01));
        expect(controller.unreadState.unreadCount, 26);
        expect(controller.unreadState.firstUnreadId, 'new_single');

        // 2. Append 30 older history messages at top:
        controller.appendOlder(
          List<_AnchorMsg>.generate(30, (int i) => _AnchorMsg('old_$i', 85.0)),
        );
        await tester.pump();
        expect(tester.getTopLeft(readingTarget).dy, closeTo(baselineTop, 0.01));

        // 3. Async network image above reading target (m_32) grows +200px (80 -> 280):
        controller.updateById('m_32', const _AnchorMsg('m_32', 280.0));
        await tester.pump();
        expect(tester.getTopLeft(readingTarget).dy, closeTo(baselineTop, 0.01));

        // 4. Async image below reading target (m_29, in reverse sliver!) grows +180px:
        controller.updateById('m_29', const _AnchorMsg('m_29', 260.0));
        await tester.pump();
        expect(tester.getTopLeft(readingTarget).dy, closeTo(baselineTop, 0.01));

        // 5. Recall message m_32 shrinking height (280 -> 36) and delete m_31:
        controller.updateById('m_32', const _AnchorMsg('m_32', 36.0));
        await tester.pump();
        expect(tester.getTopLeft(readingTarget).dy, closeTo(baselineTop, 0.01));

        controller.removeById('m_31', animate: false);
        await tester.pump();
        expect(tester.getTopLeft(readingTarget).dy, closeTo(baselineTop, 0.01));

        controller.dispose();
      },
    );
  });
}
