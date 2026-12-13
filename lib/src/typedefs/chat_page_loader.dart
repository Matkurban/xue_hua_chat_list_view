import '../models/chat_page_result.dart';

/// 双向分页异步拉取下一页消息数据的加载器函数签名。
///
/// Asynchronous page loader signature fetching the next slice of historical or
/// newer messages relative to an optional cursor item.
///
/// 参数说明 / Parameters:
/// - [cursorItem]：当前窗口对应边界侧的游标消息（列表为空时为 `null`） /
///   Boundary cursor item on the requested edge, or `null` when store is empty.
///
/// 返回值 / Returns:
/// - `Future<ChatPageResult<T>>`：包含拉取结果列表与 `hasMore` 标志的异步分页结果 /
///   Asynchronous page result carrying fetched items and `hasMore` indicator.
typedef ChatPageLoader<T> = Future<ChatPageResult<T>> Function(T? cursorItem);
