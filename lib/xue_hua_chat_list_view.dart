/// 企业级纯 Flutter SDK 零第三方依赖通用高性能双向聊天消息列表引擎 `chat_list_view`。
///
/// Enterprise-grade, zero-dependency high-performance bidirectional chat
/// message list engine for Flutter, featuring dynamic center-anchor dual
/// slivers, zero-`shrinkWrap` short-list gravity, per-item slot isolation,
/// `O(1)` target jumping, and same-frame visual anchor retention.
library;

export 'src/animation/chat_animation_burst_gate.dart';
export 'src/animation/chat_highlight_driver.dart';
export 'src/config/chat_auto_scroll_config.dart';
export 'src/config/chat_item_animation_config.dart';
export 'src/config/chat_list_config.dart';
export 'src/config/chat_pagination_config.dart';
export 'src/config/chat_time_grouping_config.dart';
export 'src/config/chat_visibility_config.dart';
export 'src/controller/chat_exposure_tracker.dart';
export 'src/controller/chat_list_controller.dart';
export 'src/controller/chat_scroll_navigator.dart';
export 'src/controller/chat_unread_tracker.dart';
export 'src/data/chat_item_slot.dart';
export 'src/data/chat_keyed_differ.dart';
export 'src/data/chat_slot_store.dart';
export 'src/enums/chat_insert_scroll_policy.dart';
export 'src/enums/chat_pagination_direction.dart';
export 'src/enums/chat_pagination_status.dart';
export 'src/enums/chat_scroll_source.dart';
export 'src/enums/chat_short_list_gravity.dart';
export 'src/enums/chat_window_mode.dart';
export 'src/models/chat_diff_patch.dart';
export 'src/models/chat_item_build_meta.dart';
export 'src/models/chat_page_result.dart';
export 'src/models/chat_unread_state.dart';
export 'src/models/chat_visibility_report.dart';
export 'src/models/chat_visible_item_metric.dart';
export 'src/models/chat_visual_anchor.dart';
export 'src/pagination/chat_pagination_coordinator.dart';
export 'src/physics/chat_scroll_physics.dart';
export 'src/rendering/chat_anchor_retainer.dart';
export 'src/rendering/chat_sliver_child_parent_data.dart';
export 'src/rendering/render_chat_sliver_list.dart';
export 'src/rendering/render_chat_viewport.dart';
export 'src/typedefs/chat_date_capsule_builder.dart';
export 'src/typedefs/chat_detached_overlay_builder.dart';
export 'src/typedefs/chat_highlight_builder.dart';
export 'src/typedefs/chat_item_equality_checker.dart';
export 'src/typedefs/chat_item_id_mapper.dart';
export 'src/typedefs/chat_item_timestamp_mapper.dart';
export 'src/typedefs/chat_item_transition_builder.dart';
export 'src/typedefs/chat_item_widget_builder.dart';
export 'src/typedefs/chat_items_exposed_callback.dart';
export 'src/typedefs/chat_mention_overlay_builder.dart';
export 'src/typedefs/chat_page_loader.dart';
export 'src/typedefs/chat_time_divider_builder.dart';
export 'src/typedefs/chat_unread_overlay_builder.dart';
export 'src/utils/chat_date_formatter.dart';
export 'src/widgets/chat_auto_time_divider.dart';
export 'src/widgets/chat_floating_date_capsule.dart';
export 'src/widgets/chat_item_slot_host.dart';
export 'src/widgets/chat_list_view_widget.dart';
export 'src/widgets/chat_sliver_list_widget.dart';
export 'src/widgets/chat_slot_highlight_wrapper.dart';
export 'src/widgets/chat_viewport_widget.dart';
export 'src/widgets/overlays/chat_detached_banner.dart';
export 'src/widgets/overlays/chat_edge_loading_indicator.dart';
export 'src/widgets/overlays/chat_mention_floating_pill.dart';
export 'src/widgets/overlays/chat_unread_floating_pill.dart';
