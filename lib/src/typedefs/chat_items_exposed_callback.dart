/// 批量上报已满足可视面积比例与驻留防抖时长的曝光消息 ID 回调函数签名。
///
/// Callback signature reporting batches of item IDs that satisfied visibility
/// fraction and dwell duration requirements.
///
/// 参数说明 / Parameters:
/// - [exposedIds]：本批次确认有效曝光的消息唯一标识列表 /
///   Batch of unique item IDs newly confirmed as exposed.
typedef ChatItemsExposedCallback = void Function(List<String> exposedIds);
