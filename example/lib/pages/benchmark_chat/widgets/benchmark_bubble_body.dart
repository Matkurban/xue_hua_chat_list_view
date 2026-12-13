import 'package:material_ui/material_ui.dart';

import '../../../models/benchmark_message.dart';
import '../../../models/benchmark_message_kind.dart';

/// 渲染异构消息气泡内部主体（引用回复条、异步图片占位/解码卡片、上传进度条与可展开 AI 译文）。
///
/// Renders the heterogeneous interior body of a benchmark message bubble
/// including quote bars, async images, upload progress, and AI translations.
class BenchmarkBubbleBody extends StatelessWidget {
  /// 创建异构消息气泡主体内容组件实例。
  ///
  /// Creates a [BenchmarkBubbleBody] widget.
  ///
  /// 参数说明 / Parameters:
  /// - [key]：组件标识键 / Optional widget key.
  /// - [message]：消息业务数据对象 / Benchmark message model.
  /// - [onTapQuote]：点击引用回复条跳转原消息的回调 / Quote jump callback.
  /// - [onToggleImage]：点击切换模拟异步图片解码状态的回调 / Image toggle callback.
  /// - [onToggleTranslation]：点击展开或收起 AI 译文的回调 / Translation toggle.
  /// - [onRecall]：点击原地撤回该条消息的回调 / In-place recall callback.
  /// - [onDelete]：点击折叠销毁该条消息的回调 / Animated delete callback.
  const BenchmarkBubbleBody({
    super.key,
    required this.message,
    required this.onTapQuote,
    required this.onToggleImage,
    required this.onToggleTranslation,
    required this.onRecall,
    required this.onDelete,
  });

  /// 当前消息数据模型 / Message payload model.
  final BenchmarkMessage message;

  /// 点击引用条的回调 / Callback triggered on quote bar tap.
  final VoidCallback onTapQuote;

  /// 切换异步图片加载态回调 / Callback toggling async image decoded height.
  final VoidCallback onToggleImage;

  /// 切换 AI 译文展开态回调 / Callback toggling AI translation card.
  final VoidCallback onToggleTranslation;

  /// 触发原地撤回回调 / Callback morphing message into recalled state.
  final VoidCallback onRecall;

  /// 触发平滑折叠删除回调 / Callback deleting message with collapse animation.
  final VoidCallback onDelete;

  /// 构建对应消息类型的动态高度内容与快捷交互动作栏。
  ///
  /// Builds dynamic-height content blocks and inline test action triggers.
  ///
  /// 参数说明 / Parameters:
  /// - [context]：当前构建上下文 / Active build context.
  ///
  /// 返回值 / Returns:
  /// - `Widget`：消息气泡主体子树 / Bubble interior widget tree.
  @override
  Widget build(BuildContext context) {
    final Color textColor = message.isSelf
        ? const Color(0xFFFFFFFF)
        : const Color(0xFF0F172A);
    final Color subColor = message.isSelf
        ? const Color(0xFFDBEAFE)
        : const Color(0xFF475569);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        if (message.quotedId != null && message.quotedPreview != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: InkWell(
              onTap: onTapQuote,
              borderRadius: const BorderRadius.all(Radius.circular(8)),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                decoration: BoxDecoration(
                  color: message.isSelf
                      ? const Color(0x33FFFFFF)
                      : const Color(0x0F2563EB),
                  borderRadius: const BorderRadius.all(Radius.circular(8)),
                  border: Border(
                    left: BorderSide(
                      color: message.isSelf
                          ? const Color(0xFFFFFFFF)
                          : const Color(0xFF2563EB),
                      width: 3,
                    ),
                  ),
                ),
                child: Text(
                  '↪ ${message.quotedPreview!} (点击跳转)',
                  style: TextStyle(fontSize: 11.5, color: subColor),
                ),
              ),
            ),
          ),
        Text(
          message.text,
          style: TextStyle(fontSize: 13.5, height: 1.38, color: textColor),
        ),
        if (message.kind == BenchmarkMessageKind.asyncImage)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: GestureDetector(
              onTap: onToggleImage,
              child: Container(
                height: message.imageLoaded ? message.resolvedImageHeight : 66,
                width: double.infinity,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: message.imageLoaded
                        ? const <Color>[Color(0xFF1E3A8A), Color(0xFF0EA5E9)]
                        : const <Color>[Color(0xFFE2E8F0), Color(0xFFCBD5E1)],
                  ),
                  borderRadius: const BorderRadius.all(Radius.circular(10)),
                ),
                child: Text(
                  message.imageLoaded
                      ? '高清架构图已解码 (${message.resolvedImageHeight.round()}px) · 点击恢复占位高度'
                      : '未缓存宽高图片占位 (66px) · 点击模拟异步解码撑高',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: message.imageLoaded
                        ? const Color(0xFFFFFFFF)
                        : const Color(0xFF334155),
                  ),
                ),
              ),
            ),
          ),
        if (message.kind == BenchmarkMessageKind.uploadProgress)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: ClipRRect(
              borderRadius: const BorderRadius.all(Radius.circular(4)),
              child: LinearProgressIndicator(
                value: message.progress,
                minHeight: 6,
                backgroundColor: const Color(0x38FFFFFF),
                valueColor: const AlwaysStoppedAnimation<Color>(
                  Color(0xFFFACC15),
                ),
              ),
            ),
          ),
        if (message.translationText != null && message.isTranslationExpanded)
          Container(
            margin: const EdgeInsets.only(top: 8),
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: message.isSelf
                  ? const Color(0x26FFFFFF)
                  : const Color(0xFFF1F5F9),
              borderRadius: const BorderRadius.all(Radius.circular(8)),
            ),
            child: Text(
              message.translationText!,
              style: TextStyle(fontSize: 12, color: subColor),
            ),
          ),
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Wrap(
            spacing: 10,
            runSpacing: 4,
            children: <Widget>[
              if (message.translationText != null)
                GestureDetector(
                  onTap: onToggleTranslation,
                  child: Text(
                    message.isTranslationExpanded ? '收起译文' : 'AI 译文',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: subColor,
                    ),
                  ),
                ),
              GestureDetector(
                onTap: onRecall,
                child: Text(
                  '撤回',
                  style: TextStyle(fontSize: 11, color: subColor),
                ),
              ),
              GestureDetector(
                onTap: onDelete,
                child: Text(
                  '折叠删除',
                  style: TextStyle(fontSize: 11, color: subColor),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
