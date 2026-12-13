import 'package:flutter/foundation.dart';

/// 单次双向分页拉取返回的数据结果模型。
///
/// Immutable result payload returned by a directional pagination page loader.
@immutable
class ChatPageResult<T> {
  /// 创建分页加载结果实例（支持 `items` 为空且 `hasMore: true` 的软空页状态）。
  ///
  /// Creates a [ChatPageResult] instance, supporting soft-empty pages where
  /// [items] is empty while [hasMore] remains `true`.
  ///
  /// 参数说明 / Parameters:
  /// - [items]：本次拉取到的消息列表（遵循统一时序：索引 `0` 为该批次最新项） /
  ///   Fetched message items ordered from newest to oldest within the batch.
  /// - [hasMore]：该分页方向是否仍存在更多可继续加载的消息 /
  ///   Whether additional messages remain available in that pagination direction.
  const ChatPageResult({required this.items, required this.hasMore});

  /// 创建表示已无更多数据的空分页结果常量构造器。
  ///
  /// Creates an empty terminal [ChatPageResult] indicating no more data exists.
  const ChatPageResult.empty() : items = const [], hasMore = false;

  /// 本页拉取到的消息集合。
  ///
  /// Collection of message items fetched in this page.
  final List<T> items;

  /// 该方向服务端或本地数据库是否还有更多后续数据。
  ///
  /// Whether further items remain available in this pagination direction.
  final bool hasMore;
}
