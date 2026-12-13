/// 从业务消息对象中提取可选发送时间戳的映射函数签名。
///
/// Function signature extracting an optional timestamp from a domain message
/// item for automatic time dividers and floating date capsules.
///
/// 参数说明 / Parameters:
/// - [item]：待提取时间的业务消息对象 / Domain message item to inspect.
///
/// 返回值 / Returns:
/// - `DateTime?`：消息对应的时间戳，无时间属性的系统节点可返回 `null` /
///   Timestamp of the message, or `null` if not applicable.
typedef ChatItemTimestampMapper<T> = DateTime? Function(T item);
