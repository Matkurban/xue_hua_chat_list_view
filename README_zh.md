# chat_list_view

[English](README.md) | [中文](README_zh.md)

企业级纯 Flutter SDK **零第三方依赖**通用高性能双向聊天消息列表引擎（对标 Telegram / 微信 / 飞书 / Discord）。

**在线交互压测演示地址（Live Demo）：** https://matkurban.github.io/chat_list_view/

---

## 核心架构与特性亮点

- **动态 `Center` 双侧切片视口（彻底告别 `shrinkWrap`）**
  自研 `RenderChatViewport` 与 `RenderChatSliverList`，围绕动态锚点 `centerSlotId` 双向展开 `Newer`（反向最新侧）与 `Older`（正向历史侧）双切片。消息不足一屏时原生支持 `ChatShortListGravity.top`（仿微信默认置顶）与 `ChatShortListGravity.bottom`（仿 Telegram 置底），绝不使用 `RenderShrinkWrappingViewport`，全程保持 `O(visible)` 惰性测量并实时收敛首尾滚动边界（彻底消除原生 `CustomScrollView(center:)` 的半屏空白死区问题）。
- **单项独立响应式插槽（兄弟节点严格 `0` 重建）**
  每条消息封装为独立的 `ChatItemSlot<T>` 与 `ChatSlotContentScope<T>`。无论是单条上传进度 `0% -> 100%` 高频刷新、AI 流式逐字输出、展开译文、撤回消息、阅后即焚倒计时，还是头尾插入新消息，其余在屏可见气泡的 `itemBuilder` 重建次数均严格保持 **0 次新增**。
- **同帧全自动视觉锚点保位（`0.0px` 跳动）与软键盘差值顶起**
  无需业务层在修改数据前后手动调用任何 `standby()` 钩子！当用户处于离底阅读历史态时，底部插入 50 条新消息、顶部追加 30 条历史消息、视口上方未缓存尺寸网络图片异步解码撑高 `200px`、消息撤回变矮或被删除，`RenderChatViewport` 均在**同一次 `performLayout` 布局周期内**调用 `ViewportOffset.correctBy` 完成像素级修正，肉眼 **0 闪烁、0.0px 偏移**。软键盘或表情面板弹起收缩视口时，短列表置顶模式下未溢出时零位移、溢出时仅精确向上顶起 `H - newViewport`；满屏贴底模式下同帧同步补偿滚动位置。
- **单帧 `O(1)` 瞬时精准跳转（`jumpToId`）与两阶段跨段平滑桥接（`animateToId`）**
  `jumpToId` 直接重锚定 `centerSlotId` 并在**单次布局帧（1 Frame）**内按目标真实测量高度与 `alignment`（`0.0` 贴底、`0.5` 居中、`1.0` 贴顶）一步到位，彻底摒弃循环 60 次 `endOfFrame` 盲翻页逼近的脆弱方案；`animateToId` 近距走真实像素滚动，跨百/千条远距走仿 Telegram 两阶段跨段视觉桥接平滑减速停靠，并驱动单插槽柔和脉冲高亮。
- **双向分页与 `Live` / `Detached` 历史独立切片状态机**
  支持从全局搜索或深层引用一键秒开数千条前的历史独立切片（`enterDetachedWindow`），内置向上 `onLoadOlder` / 向下 `onLoadNewer` 双向静默预加载、追平最新流（`hasMore: false`）自动无感切回 `ChatWindowMode.live`、同方向并发请求合并锁、基于 `idMapper` 的严格去重、**软空页自动退避重试（Soft-Empty Page Retry）**以及**会话世代令牌（Session Epoch Token）**防跨会话异步结果串扰。
- **万人群洪峰降级门控、可视区驻留防抖曝光与全可定制英文默认组件**
  `ChatAnimationBurstGate` 在批量加载或 `150ms` 滑动窗口内超过 `3` 条高频刷屏时自动跳过逐条入场动画稳锁 60/120fps；`ChatExposureTracker` 直接复用渲染布局阶段测得的可见面积比例（零额外树遍历），在连续驻留达标（默认可见比例 `>= 0.5` 且驻留 `>= 200ms`）后批量回调 `onItemsExposed`；所有内置浮层与分隔条组件均采用纯英文默认文案并开放细粒度样式/文案自定义属性，同时支持真实用户手势上滑识别（`onUserScrollTowardHistory`）优雅收起键盘与面板。

---

## 环境要求

- Dart `^3.13.0`
- Flutter `>=3.47.0`
- 运行时依赖：**仅依赖 `flutter` SDK**（零第三方包依赖，零 `material_ui` 耦合，可无缝接入 Material、Cupertino 或自研 IM 设计体系）。

---

## 安装与接入

在项目的 `pubspec.yaml` 中添加依赖：

```yaml
dependencies:
  xue_hua_chat_list_view: ^1.0.0
```

拉取依赖：

```bash
flutter pub get
```

### 安装随包附带的 Dart 标准 AI Agent Skills

本插件已内置标准 Dart Agent 技能（`chat-list-view-usage` 与 `chat-list-view-overlays`），添加依赖后可执行以下命令一键安装到工程中，辅助 AI 编码助手零幻觉精准接入：

```bash
dart run skills@ get
```

---

## 快速上手示例

```dart
import 'package:xue_hua_chat_list_view/chat_list_view.dart';
import 'package:flutter/widgets.dart';

class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.text,
    required this.createdAt,
    this.isSelf = false,
  });

  final String id;
  final String text;
  final DateTime createdAt;
  final bool isSelf;
}

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key, required this.initialNewestFirst});

  /// 必须按统一时序传入：索引 0 为最新消息，length - 1 为最旧消息。
  final List<ChatMessage> initialNewestFirst;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  late final ChatListController<ChatMessage> _controller;

  @override
  void initState() {
    super.initState();
    _controller = ChatListController<ChatMessage>(
      idMapper: (ChatMessage m) => m.id,
      timestampMapper: (ChatMessage m) => m.createdAt,
      initialItems: widget.initialNewestFirst,
      onLoadOlder: _fetchOlderPage,
      onLoadNewer: _fetchNewerPage,
      onItemsExposed: (List<String> exposedIds) {
        // 批量上报已读回执或启动阅后即焚倒计时
      },
    );
  }

  Future<ChatPageResult<ChatMessage>> _fetchOlderPage(
    ChatMessage? oldestCursor,
  ) async {
    // 返回的分页列表同样遵循：索引 0 为该批次较新项，末尾为该批次最旧项
    return const ChatPageResult<ChatMessage>.empty();
  }

  Future<ChatPageResult<ChatMessage>> _fetchNewerPage(
    ChatMessage? newestCursor,
  ) async {
    return const ChatPageResult<ChatMessage>.empty();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ChatListView<ChatMessage>(
      controller: _controller,
      timestampMapper: (ChatMessage m) => m.createdAt,
      onUserScrollTowardHistory: () => FocusScope.of(context).unfocus(),
      config: const ChatListConfig(
        shortListGravity: ChatShortListGravity.top,
        showScrollbar: true,
      ),
      itemBuilder: (
        BuildContext context,
        ChatMessage item,
        ChatItemBuildMeta meta,
      ) {
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Text(item.text),
        );
      },
    );
  }
}
```

---

## 关键接入注意事项与避坑指南（必读）

在生产级 IM 项目中接入时，请务必注意以下每一项核心规范：

### 1. 严格统一的时序索引约定（`index 0` 永远为最新消息）
在整个插件的所有入口与返回值中（包括 `initialItems`、`setInitialItems`、`insertBatchBottom`、`appendOlder`、`prependNewer`、`ChatPageResult.items`、`enterDetachedWindow`、`syncSnapshot` 以及 `controller.items`），**下标 `0` 始终代表最新的一条消息**（靠近视口底部输入框侧），**下标 `length - 1` 始终代表最旧的一条历史消息**（靠近视口顶部历史侧）。
- 若本地数据库（SQLite / Drift / Isar）查询结果为按时间升序 `[最旧 -> 最新]`，传入前请务必先执行 `.reversed.toList()`。

### 2. 父级必须提供有界主轴高度约束（严禁套入 `SingleChildScrollView` 或寻找 `shrinkWrap`）
`ChatListView` 内部采用惰性 `RenderChatViewport`，主轴方向需要明确的有界高度（Bounded Height Constraints）：
- 请将 `ChatListView` 放置在 `Column` 的 `Expanded` / `Flexible` 内，或直接作为 `Scaffold.body`。
- **严禁**将 `ChatListView` 嵌套在 `SingleChildScrollView`、`CustomScrollView` 或 `IntrinsicHeight` 中。
- 无需也不应寻找 `shrinkWrap: true`：短列表（总高度小于视口高度）由 `RenderChatViewport` 在布局期按 `ChatListConfig(shortListGravity: ChatShortListGravity.top)`（默认微信置顶）或 `ChatShortListGravity.bottom`（Telegram 置底）原生定位，永不退化为全量测量。

### 3. 软键盘与底部表情面板顶起补偿（切勿重复叠加 `bottomInset`）
`RenderChatViewport` 同时支持「父级布局约束收缩 `Δh`」与「显式 `bottomInset` 参数」两种补偿机制，**请勿重复叠加**：
- **场景 A（`Scaffold(resizeToAvoidBottomInset: true)` 或 `Column` 底部内联展开表情面板挤压 `Expanded` 高度）**：父级已经将 `ChatListView` 的布局高度收缩了键盘/面板高度，此时请保持默认的 `bottomInset: 0.0`！若此时再传入 `MediaQuery.viewInsetsOf(context).bottom`，会导致底部被双倍扣除。
- **场景 B（`Scaffold(resizeToAvoidBottomInset: false)` 或悬浮毛玻璃输入框覆盖在列表上方）**：父级约束高度不随键盘变化，此时请传入 `bottomInset: MediaQuery.viewInsetsOf(context).bottom + 悬浮输入栏高度`，视口与右下角未读/`@我` 悬浮胶囊将同步精准上移。

### 4. 稳定唯一的消息 ID（`idMapper`）与乐观发送状态更新
`ChatSlotStore<T>` 将每条消息的 `ChatItemSlot<T>` 实例与 Element Key 严格绑定到 `idMapper(item)`：
- **严禁**使用列表下标、非唯一时间戳或可变字段作为 `idMapper` 返回值。
- 发送新消息（乐观 UI 插入）时，建议使用客户端生成的持久化 `clientMsgId`（UUID）作为 `idMapper` 标识（服务端返回的 `serverMsgId` 作为模型普通属性保存）。当收到服务端发送成功 ACK 时，调用 `controller.updateById(clientMsgId, ackedMsg)` 即可原地无闪烁更新状态，且兄弟节点 `0` 重建。

### 5. `ChatWindowMode.detached`（历史独立切片模式）下的实时新消息处理规范
当用户从全局搜索点击半年前的消息并通过 `controller.enterDetachedWindow(...)` 进入独立历史切片窗口时，当前内存窗口与最新实时尾部之间存在数千条未加载间隙：
- **收到后台 WebSocket 推送的他人新消息时**：请仅写入业务层数据库/缓存仓库，**切勿**在 `controller.windowMode == ChatWindowMode.detached` 期间调用 `controller.insertBottom(liveMsg)`（否则会把 `#6001` 最新消息直接拼接到 `#1018` 历史消息下方，破坏后续 `onLoadNewer` 向下分页游标连续性）。
- **当前用户主动在输入框发送新消息时**：应先调用 `controller.returnToLiveWindow(latestItems: latestPageFromDb)` 切回实时窗口，再调用 `controller.insertBottom(myNewMsg, isSelf: true)`。

### 6. 使用声明式 `syncSnapshot` 时的数据等价性（`==` 或 `equalityChecker`）要求
若业务层采用 Riverpod / Bloc / Signals 等不可变状态流并通过 `controller.syncSnapshot(snapshot)` 同步全量快照：
- `ChatKeyedDiffer<T>` 会通过 `equalityChecker(oldItem, newItem)`（未传时回退为 `oldItem == newItem`）判断存活消息内容是否发生变化。
- 请务必为消息模型 `T` 重写值语义 `operator ==` 与 `hashCode`（或使用 Freezed / Record / 显式传入 `equalityChecker`）；否则每次创建新对象实例都会被识别为内容更新。

### 7. 直接复用默认内置组件并按需修改 1~2 个属性（中文化/主题色定制）
本库所有内置默认组件（`ChatUnreadFloatingPill`、`ChatMentionFloatingPill`、`ChatDetachedBanner`、`ChatEdgeLoadingIndicator`、`ChatAutoTimeDivider`、`ChatFloatingDateCapsule`、`ChatSlotHighlightWrapper`）默认文案均为标准英文，且全部开放了丰富的文案构建器、颜色、圆角、内边距、字体样式、阴影与箭头尺寸属性。
- 若你希望保留内置组件的精致交互与布局，仅把文案改为中文或修改品牌色，可直接在 `*Builder` 中返回内置组件并只传需要覆盖的属性：

```dart
ChatListView<ChatMessage>(
  controller: _controller,
  itemBuilder: _buildItem,
  unreadOverlayBuilder: (context, state, onTap) => ChatUnreadFloatingPill(
    state: state,
    onTap: onTap,
    accentColor: const Color(0xFF0D9488),
    labelBuilder: (count) => '$count 条新消息',
  ),
  mentionOverlayBuilder: (context, mentionIds, onTapNext) =>
      ChatMentionFloatingPill(
        mentionIds: mentionIds,
        onTapNext: onTapNext,
        labelBuilder: (count) => '@ 有人提及你 ($count)',
      ),
  detachedOverlayBuilder: (context, onReturnToLive) => ChatDetachedBanner(
    onReturnToLive: onReturnToLive,
    label: '正在浏览历史上下文 · 点击回到最新消息',
  ),
  dateCapsuleBuilder: (context, date) => DecoratedBox(
    decoration: const BoxDecoration(
      color: Color(0xD91E293B),
      borderRadius: BorderRadius.all(Radius.circular(12)),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: Text(
        ChatDateFormatter.formatCapsuleDate(
          date,
          todayLabel: '今天',
          yesterdayLabel: '昨天',
        ),
        style: const TextStyle(color: Color(0xFFFFFFFF), fontSize: 11.5),
      ),
    ),
  ),
)
```

### 8. 避免重复渲染自动时间分隔条
当传入了 `timestampMapper` 且 `ChatTimeGroupingConfig.enableAutoTimeDivider` 为 `true`（默认开启）时，`ChatItemSlotHost` 会自动在满足时间间隔的消息上方渲染 `ChatAutoTimeDivider`（或 `timeDividerBuilder`）。
- 此时**请勿**在 `itemBuilder` 内部再根据 `meta.showTimeDivider` 手动画一条时间条；若希望完全在气泡组件内部自行布局时间条，请先配置 `ChatTimeGroupingConfig(enableAutoTimeDivider: false)`。

### 9. 自定义 `highlightBuilder` 与 `*TransitionBuilder` 时务必复用 `child` 参数
在 `highlightBuilder(context, animation, child)`、`insertTransitionBuilder` 和 `removeTransitionBuilder` 中，请直接包裹回调传入的 `child` 参数，切勿在动画闭包内重新构造消息组件。`child` 由 `ChatSlotContentScope` 静态缓存，从而保证 60/120fps 脉冲动画期间 `itemBuilder` **0 次重建**。

### 10. Web 与桌面端鼠标左键拖拽测试说明
在 Web 与桌面平台上，Flutter 默认 `ScrollBehavior.dragDevices` 不包含鼠标左键拖拽（鼠标滚轮与触控板双指滑动原生支持，且触控板向历史方向滑动同样支持触发 `onUserScrollTowardHistory`）。若希望在 Web/桌面端支持按住鼠标左键拖拽滚动列表，可在应用的 `ScrollBehavior.dragDevices` 中加入 `PointerDeviceKind.mouse`（参见 `example/` 示例工程）。

### 11. 控制器销毁与滚动控制规范
- 请务必在宿主 `State.dispose()` 中调用 `controller.dispose()`，彻底释放插槽监听器、曝光驻留计时器与帧回调。
- 进行消息定位时请使用 `controller.jumpToId(...)`、`controller.animateToId(...)`、`controller.scrollToBottom(...)`、`controller.jumpToFirstUnread()` 或 `controller.jumpToNextMention()`，切勿直接调用 `controller.scrollController.jumpTo(...)` 破坏动态锚点与分页挂起保护。

---

## `ChatListController<T>` 核心 API 速查表

| 方法 / 属性 | 说明 |
| --- | --- |
| `setInitialItems(items)` | `0ms` 静默替换当前列表数据并锚定在底部最新项（索引 `0`）。 |
| `insertBottom(item, {isSelf, policy, isMention})` | 底部插入单条最新消息；按策略平滑贴底，或离底严格保位并累加未读计数。 |
| `insertBatchBottom(items, {policy, mentionIds})` | 底部批量插入多条消息（自动启用洪峰门控跳过逐条动画稳锁满帧）。 |
| `appendOlder(olderItems)` | 向顶部历史方向静默追加旧消息，离底阅读保持 `0.0px` 偏移。 |
| `prependNewer(newerItems)` | 在 `detached` 历史切片模式下向底部最新侧前置插入消息。 |
| `updateById(id, newItem)` / `updateWhere(id, fn)` | `O(1)` 单插槽局部更新，其余兄弟节点严格 `0` 重建。 |
| `removeById(id, {animate = true})` | 在屏条目执行高度平滑折叠退场后移除，离屏条目立即物理移除。 |
| `syncSnapshot(snapshot)` | `O(N)` 声明式快照差异比对同步，最大化复用全部存活插槽实例。 |
| `jumpToId(id, {alignment, highlight})` | 单布局帧 `O(1)` 动态重锚点瞬时精准跳转（`0.0` 贴底、`0.5` 居中、`1.0` 贴顶）。 |
| `animateToId(id, {alignment, duration, curve, highlight})` | 近距真实像素滚动、远距跨千条两阶段视觉桥接平滑跳转 + 落点高亮。 |
| `scrollToBottom({animate})` | 平滑或瞬时回到最新消息底部并清零未读计数。 |
| `jumpToFirstUnread()` / `jumpToNextMention()` | 一键跳转至锁定的首条未读 `firstUnreadId` 或依次消费 `@我` 提及队列。 |
| `enterDetachedWindow({items, anchorId, ...})` | 单帧秒开独立历史上下文切片并开启双向分页加载。 |
| `returnToLiveWindow({latestItems, highlightNewest})` | 从历史独立切片窗口一键返回实时最新消息流（`ChatWindowMode.live`）。 |
| `resetForNewConversation({initialItems})` | 自增会话世代号 `sessionEpoch`（静默丢弃旧会话在途异步分页结果）并重置全部状态器。 |

---

## 配置体系一览（全部支持 `const` 与 `copyWith`）

- **`ChatListConfig`**：顶层总配置，聚合 `shortListGravity`、`cacheExtent`（默认 `300.0`）、`padding`、`showScrollbar`、`physics`（默认 `ChatScrollPhysics`）及以下五大子配置。
- **`ChatAutoScrollConfig`**：`nearBottomThreshold`（默认 `50.0`）、`scrollDuration`（`220ms`）、`scrollCurve`、`compensateViewportShrink`（`true`）、`followBottomItemGrowth`（`true`）、`unreadPillNavigatesToFirstUnread`（`false`）。
- **`ChatItemAnimationConfig`**：独立控制 `insert`、`remove`、`morph` 三类动画的开关/时长/曲线，以及 `highlightDuration`（`1100ms`）、洪峰窗口 `burstWindow`（`150ms`）与单窗上限 `burstMaxItems`（`3`）。
- **`ChatVisibilityConfig`**：`enabled`（`true`）、最小可见面积比例 `minVisibleFraction`（`0.5`）、防抖驻留时长 `dwellDuration`（`200ms`）。
- **`ChatTimeGroupingConfig`**：`enableAutoTimeDivider`（`true`）、相邻分隔阈值 `dividerInterval`（`5` 分钟）、`enableFloatingDateCapsule`（`true`）、停止滚动淡出延迟 `floatingCapsuleHideDelay`（`1200ms`）。
- **`ChatPaginationConfig`**：触边预加载阈值 `preloadTriggerDistance`（`240.0`）、软空页最大自动重试次数 `maxSoftEmptyRetries`（`3` 次）与重试间隔 `softEmptyRetryDelay`（`120ms`）。

---

## 本地运行交互压测演练场与自动化测试

```bash
# 运行主包与示例工程静态分析
flutter analyze
cd example && flutter analyze

# 运行五大核心自动化验收测试集
flutter test

# 启动 Material 3 全场景交互压测工作台
cd example && flutter run
```

---

## 更多链接

- [English Documentation](README.md)
- 在线交互演示（GitHub Pages）：https://matkurban.github.io/xue_hua_chat_list_view/
- 源码仓库：https://github.com/Matkurban/xue_hua_chat_list_view
