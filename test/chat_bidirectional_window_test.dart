import 'dart:async';

import 'package:xue_hua_chat_list_view/xue_hua_chat_list_view.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

class _PageMsg {
  const _PageMsg(this.id);
  final String id;
}

void main() {
  group('Bidirectional pagination, soft-empty retry, epoch isolation, detached window', () {
    test('soft-empty page retries automatically up to configured limit before succeeding', () async {
      var loadCalls = 0;
      final controller = ChatListController<_PageMsg>(
        idMapper: (_PageMsg m) => m.id,
        initialItems: const <_PageMsg>[_PageMsg('m_10')],
        config: const ChatListConfig(
          paginationConfig: ChatPaginationConfig(
            maxSoftEmptyRetries: 3,
            softEmptyRetryDelay: Duration.zero,
          ),
        ),
        onLoadOlder: (_PageMsg? cursor) async {
          loadCalls += 1;
          if (loadCalls < 3) {
            // Soft-empty response: items empty while hasMore == true.
            return const ChatPageResult<_PageMsg>(
              items: <_PageMsg>[],
              hasMore: true,
            );
          }
          return const ChatPageResult<_PageMsg>(
            items: <_PageMsg>[_PageMsg('m_9'), _PageMsg('m_8')],
            hasMore: true,
          );
        },
      );

      // Concurrent loadOlder calls must coalesce into one active flight.
      await Future.wait(<Future<void>>[
        controller.loadOlder(),
        controller.loadOlder(),
      ]);

      expect(loadCalls, 3);
      expect(controller.length, 3);
      expect(
        controller.olderPaginationListenable.value,
        ChatPaginationStatus.idle,
      );
      controller.dispose();
    });

    test('session epoch token silently discards stale in-flight pagination results', () async {
      final completer = Completer<ChatPageResult<_PageMsg>>();
      final controller = ChatListController<_PageMsg>(
        idMapper: (_PageMsg m) => m.id,
        initialItems: const <_PageMsg>[_PageMsg('convA_1')],
        onLoadOlder: (_) => completer.future,
      );

      final int epochBefore = controller.sessionEpoch;
      final Future<void> staleLoad = controller.loadOlder();

      // Switch conversation while staleLoad is still in flight.
      controller.resetForNewConversation(
        initialItems: const <_PageMsg>[_PageMsg('convB_1')],
      );
      expect(controller.sessionEpoch, greaterThan(epochBefore));

      // Complete old conversation's page request.
      completer.complete(
        const ChatPageResult<_PageMsg>(
          items: <_PageMsg>[_PageMsg('convA_old_polluted')],
          hasMore: false,
        ),
      );
      await staleLoad;

      // Old items must never pollute new conversation B.
      expect(controller.length, 1);
      expect(controller.containsId('convB_1'), isTrue);
      expect(controller.containsId('convA_old_polluted'), isFalse);
      controller.dispose();
    });

    testWidgets(
      'Detached window supports bidirectional loading and auto-promotes back to Live mode',
      (WidgetTester tester) async {
        final controller = ChatListController<_PageMsg>(
          idMapper: (_PageMsg m) => m.id,
          initialItems: const <_PageMsg>[_PageMsg('live_0')],
          onLoadOlder: (_PageMsg? cursor) async {
            return const ChatPageResult<_PageMsg>(
              items: <_PageMsg>[_PageMsg('hist_98'), _PageMsg('hist_97')],
              hasMore: true,
            );
          },
          onLoadNewer: (_PageMsg? cursor) async {
            return const ChatPageResult<_PageMsg>(
              items: <_PageMsg>[_PageMsg('hist_102'), _PageMsg('hist_101')],
              hasMore: false, // Caught up to live tail!
            );
          },
        );

        await tester.pumpWidget(
          Directionality(
            textDirection: TextDirection.ltr,
            child: SizedBox(
              width: 400,
              height: 500,
              child: ChatListView<_PageMsg>(
                controller: controller,
                itemBuilder: (BuildContext ctx, _PageMsg item, _) =>
                    SizedBox(height: 80, child: Text(item.id)),
              ),
            ),
          ),
        );
        await tester.pump();
        expect(controller.windowMode, ChatWindowMode.live);

        // Enter detached slice around hist_100.
        controller.enterDetachedWindow(
          items: const <_PageMsg>[_PageMsg('hist_100'), _PageMsg('hist_99')],
          anchorId: 'hist_100',
        );
        await tester.pump();
        expect(controller.windowMode, ChatWindowMode.detached);
        expect(find.text('hist_100'), findsOneWidget);

        // Load older history in detached mode.
        await controller.loadOlder();
        await tester.pump();
        expect(controller.containsId('hist_97'), isTrue);
        expect(controller.windowMode, ChatWindowMode.detached);

        // Load newer direction with hasMore: false -> auto-promotes to live!
        await controller.loadNewer();
        await tester.pump();
        expect(controller.containsId('hist_102'), isTrue);
        expect(controller.windowMode, ChatWindowMode.live);

        // Re-enter detached and test explicit returnToLiveWindow.
        controller.enterDetachedWindow(
          items: const <_PageMsg>[_PageMsg('hist_50')],
          anchorId: 'hist_50',
        );
        await tester.pump();
        expect(controller.windowMode, ChatWindowMode.detached);

        controller.returnToLiveWindow(
          latestItems: const <_PageMsg>[_PageMsg('latest_head')],
        );
        await tester.pump();
        expect(controller.windowMode, ChatWindowMode.live);
        expect(find.text('latest_head'), findsOneWidget);

        controller.dispose();
      },
    );
  });
}
