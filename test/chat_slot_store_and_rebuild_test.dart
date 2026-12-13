import 'package:xue_hua_chat_list_view/xue_hua_chat_list_view.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

class _TestMsg {
  const _TestMsg({required this.id, required this.text, this.progress = 0});

  final String id;
  final String text;
  final int progress;

  _TestMsg copyWith({String? text, int? progress}) {
    return _TestMsg(
      id: id,
      text: text ?? this.text,
      progress: progress ?? this.progress,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is _TestMsg &&
          other.id == id &&
          other.text == text &&
          other.progress == progress);

  @override
  int get hashCode => Object.hash(id, text, progress);
}

void main() {
  group('ChatSlotStore O(1) index, dual-slice, and zero sibling rebuilds', () {
    test(
      'provides O(1) ID lookup, deduplication, and dynamic center slicing',
      () {
        final store = ChatSlotStore<_TestMsg>(idMapper: (_TestMsg m) => m.id);
        final items = List<_TestMsg>.generate(
          10,
          (int i) => _TestMsg(id: 'm_$i', text: 'Item $i'),
        );
        store.replaceAll(items);

        expect(store.length, 10);
        expect(store.indexOfId('m_0'), 0);
        expect(store.indexOfId('m_9'), 9);
        expect(store.itemById('m_4')?.text, 'Item 4');
        expect(store.table.newerSliceCount, 0);
        expect(store.table.olderSliceCount, 10);

        store.setCenterSlotId('m_4');
        expect(store.table.centerIndex, 4);
        expect(store.table.newerSliceCount, 4);
        expect(store.table.olderSliceCount, 6);
        expect(store.table.newerSlotAt(0).id, 'm_3');
        expect(store.table.newerSlotAt(3).id, 'm_0');
        expect(store.table.olderSlotAt(0).id, 'm_4');
        expect(store.table.olderSlotAt(5).id, 'm_9');

        // Duplicate IDs must be ignored cleanly.
        final inserted = store.prependNewest(<_TestMsg>[
          const _TestMsg(id: 'm_0', text: 'Duplicate'),
          const _TestMsg(id: 'm_new', text: 'Fresh'),
        ]);
        expect(inserted, <String>['m_new']);
        expect(store.length, 11);
        expect(store.indexOfId('m_new'), 0);
        store.dispose();
      },
    );

    testWidgets(
      'updating 1 item 50 times in a 1000-item list causes 0 sibling rebuilds',
      (WidgetTester tester) async {
        final buildCounts = <String, int>{};
        final items = List<_TestMsg>.generate(
          1000,
          (int i) => _TestMsg(id: 'msg_$i', text: 'Message $i'),
        );
        final controller = ChatListController<_TestMsg>(
          idMapper: (_TestMsg m) => m.id,
          initialItems: items,
          config: const ChatListConfig(cacheExtent: 0),
        );

        await tester.pumpWidget(
          Directionality(
            textDirection: TextDirection.ltr,
            child: SizedBox(
              width: 400,
              height: 600,
              child: ChatListView<_TestMsg>(
                controller: controller,
                config: const ChatListConfig(cacheExtent: 0),
                showOverlays: false,
                itemBuilder:
                    (
                      BuildContext context,
                      _TestMsg item,
                      ChatItemBuildMeta meta,
                    ) {
                      buildCounts[item.id] = (buildCounts[item.id] ?? 0) + 1;
                      return SizedBox(
                        height: 50,
                        child: Text('${item.id}:${item.progress}'),
                      );
                    },
              ),
            ),
          ),
        );
        await tester.pump();

        // With 600px viewport and 50px items, 12 items (msg_0..msg_11) are visible.
        for (int i = 0; i < 12; i++) {
          expect(buildCounts['msg_$i'], 1);
        }

        // Update msg_3 50 consecutive times across frames.
        for (int step = 1; step <= 50; step++) {
          controller.updateById(
            'msg_3',
            _TestMsg(id: 'msg_3', text: 'Message 3', progress: step),
          );
          await tester.pump();
        }

        expect(find.text('msg_3:50'), findsOneWidget);
        expect(buildCounts['msg_3'], 51);
        for (int i = 0; i < 12; i++) {
          if (i == 3) continue;
          expect(
            buildCounts['msg_$i'],
            1,
            reason: 'Visible sibling msg_$i must have 0 extra rebuilds',
          );
        }

        // Inserting a new message at bottom also must not rebuild existing siblings.
        controller.insertBottom(
          const _TestMsg(id: 'msg_live', text: 'Live'),
          isSelf: true,
        );
        await tester.pumpAndSettle();
        expect(buildCounts['msg_live'], 1);
        for (int i = 0; i < 10; i++) {
          if (i == 3) continue;
          expect(buildCounts['msg_$i'], 1);
        }

        controller.dispose();
      },
    );

    testWidgets('syncSnapshot diffs in O(N) and preserves unchanged slots', (
      WidgetTester tester,
    ) async {
      final buildCounts = <String, int>{};
      final controller = ChatListController<_TestMsg>(
        idMapper: (_TestMsg m) => m.id,
        initialItems: const <_TestMsg>[
          _TestMsg(id: 'a', text: 'A'),
          _TestMsg(id: 'b', text: 'B'),
          _TestMsg(id: 'c', text: 'C'),
        ],
      );

      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: SizedBox(
            width: 400,
            height: 500,
            child: ChatListView<_TestMsg>(
              controller: controller,
              showOverlays: false,
              itemBuilder: (BuildContext ctx, _TestMsg item, _) {
                buildCounts[item.id] = (buildCounts[item.id] ?? 0) + 1;
                return SizedBox(height: 60, child: Text(item.text));
              },
            ),
          ),
        ),
      );
      await tester.pump();
      expect(buildCounts['a'], 1);
      expect(buildCounts['b'], 1);
      expect(buildCounts['c'], 1);

      // Modify only 'b', insert 'd' at top, keep 'a' and 'c' unchanged.
      controller.syncSnapshot(const <_TestMsg>[
        _TestMsg(id: 'd', text: 'D'),
        _TestMsg(id: 'a', text: 'A'),
        _TestMsg(id: 'b', text: 'B_updated'),
        _TestMsg(id: 'c', text: 'C'),
      ]);
      await tester.pump();

      expect(find.text('B_updated'), findsOneWidget);
      expect(find.text('D'), findsOneWidget);
      expect(buildCounts['a'], 1);
      expect(buildCounts['c'], 1);
      expect(buildCounts['b'], 2);
      expect(buildCounts['d'], 1);

      controller.dispose();
    });
  });
}
