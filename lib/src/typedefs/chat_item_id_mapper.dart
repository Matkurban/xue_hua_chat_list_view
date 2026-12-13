/// 从业务消息对象中提取全局唯一字符串标识的映射函数签名。
///
/// Function signature extracting a globally unique string identifier from a
/// domain message item.
///
/// 参数说明 / Parameters:
/// - [item]：待提取唯一标识的业务消息对象 / Domain message object to identify.
///
/// 返回值 / Returns:
/// - `String`：该消息的稳定唯一业务 ID / Stable unique business ID of the item.
typedef ChatItemIdMapper<T> = String Function(T item);
