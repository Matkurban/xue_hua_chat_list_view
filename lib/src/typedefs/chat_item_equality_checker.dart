/// 判定同一 ID 下新旧两个业务消息对象内容是否等价的比对函数签名。
///
/// Function signature comparing whether two message instances sharing the same
/// ID are semantically equal during snapshot diffing.
///
/// 参数说明 / Parameters:
/// - [oldItem]：仓库中当前持有的旧消息实例 / Previous message instance in store.
/// - [newItem]：新快照中传入的新消息实例 / Incoming message instance in snapshot.
///
/// 返回值 / Returns:
/// - `bool`：若两者业务渲染数据完全一致无需刷新插槽则返回 `true` /
///   `true` if both items are equivalent and require no slot rebuild.
typedef ChatItemEqualityChecker<T> = bool Function(T oldItem, T newItem);
