## 1.0.1

* Improve `AnimatedSize` zero-duration compatibility across Flutter 3.47–3.52 stable releases, convert all built-in default widget labels to English with rich customization properties, and add standard Dart package `skills/`.

## 1.0.0

* Initial enterprise release of `chat_list_view` with zero third-party dependencies.
* Custom `RenderChatViewport` and `RenderChatSliverList` with zero-`shrinkWrap` short-list `top` / `bottom` gravity, dead-space-free edge clamping, and same-frame visual anchor retention.
* Per-item `ChatItemSlot` and `ChatSlotContentScope` isolation ensuring `0` sibling rebuilds on single-item and structural updates.
* Single-frame `O(1)` `jumpToId`, bridged smooth `animateToId`, `Live` / `Detached` bidirectional pagination with soft-empty page retries and session epoch isolation.
* High-frequency `ChatAnimationBurstGate`, dwell-debounced `ChatExposureTracker`, automatic time dividers, floating date capsule, unread/`@mention` pills, and real user drag-toward-history gesture detection.
