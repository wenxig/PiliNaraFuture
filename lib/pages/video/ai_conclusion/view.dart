import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/widgets/gesture/linked_content.dart';
import 'package:pilinarafuture/models_new/video/video_ai_conclusion/model_result.dart';
import 'package:pilinarafuture/models_new/video/video_ai_conclusion/part_outline.dart';
import 'package:pilinarafuture/pages/common/slide/common_slide_page.dart';
import 'package:pilinarafuture/utils/duration_utils.dart';

class AiConclusionPanel extends CommonSlidePage {
  final AiConclusionResult item;
  final ValueChanged<Duration> onSeek;

  const AiConclusionPanel({
    super.key,
    required this.item,
    required this.onSeek,
  });

  @override
  State<AiConclusionPanel> createState() => _AiDetailState();

  static Widget _outlineLine(
    PartOutline part,
    ThemeData theme,
    TextLinks links,
    ValueChanged<Duration>? onSeek,
  ) {
    final seconds = part.timestamp;
    final text = part.content ?? '';
    final hasTime = seconds != null && seconds >= 0;
    if (!hasTime && text.isEmpty) return const SizedBox.shrink();
    return Text.rich(
      TextSpan(
        style: TextStyle(
          fontSize: 14,
          color: theme.colorScheme.onSurface,
          height: 1.5,
        ),
        children: [
          if (hasTime) ...[
            TextSpan(
              text: DurationUtils.formatDuration(seconds),
              style: onSeek == null
                  ? null
                  : TextStyle(color: theme.colorScheme.primary),
              recognizer: onSeek == null
                  ? null
                  : (links.tap()
                      ..onTap = () => onSeek(Duration(seconds: seconds))),
            ),
            if (text.isNotEmpty) const TextSpan(text: ' '),
          ],
          if (text.isNotEmpty) TextSpan(text: text),
        ],
      ),
    );
  }

  static Widget buildContent(
    BuildContext context,
    ThemeData theme,
    AiConclusionResult res, {
    Key? key,
    ValueChanged<Duration>? onSeek,
  }) {
    final tap = onSeek != null;
    final outline = res.outline;
    final hasOutline = outline != null && outline.isNotEmpty;
    return SelectionArea(
      child: CustomScrollView(
        key: key,
        shrinkWrap: !tap,
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          if (res.summary?.isNotEmpty == true) ...[
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Text(
                  res.summary!,
                  style: const TextStyle(fontSize: 15, height: 1.5),
                ),
              ),
            ),
            if (hasOutline)
              SliverToBoxAdapter(
                child: Divider(
                  height: 20,
                  color: theme.dividerColor.withValues(alpha: 0.1),
                  thickness: 6,
                ),
              ),
          ],
          if (hasOutline)
            SliverPadding(
              padding: EdgeInsets.only(
                left: 14,
                right: 14,
                bottom: !tap
                    ? 0
                    : MediaQuery.viewPaddingOf(context).bottom + 100,
              ),
              sliver: SliverList.builder(
                itemCount: outline.length,
                itemBuilder: (context, index) {
                  final item = outline[index];
                  return LinkBuilder(
                    linkOwner: item,
                    builder: (context, links) => Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (index != 0) const SizedBox(height: 10),
                        if (item.title case final title?
                            when title.isNotEmpty) ...[
                          Text(
                            title,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              height: 1.5,
                            ),
                          ),
                          const SizedBox(height: 6),
                        ],
                        for (final part
                            in item.partOutline ?? const <PartOutline>[])
                          _outlineLine(part, theme, links, onSeek),
                      ],
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}

class _AiDetailState extends State<AiConclusionPanel> with CommonSlideMixin {
  @override
  Widget buildPage() {
    return Material(
      color: theme.colorScheme.surface,
      clipBehavior: Clip.antiAlias,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      child: Column(
        children: [
          GestureDetector(
            onTap: () => Navigator.of(context).pop(),
            child: SizedBox(
              height: 35,
              child: Center(
                child: Container(
                  width: 32,
                  height: 3,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primary,
                    borderRadius: const BorderRadius.all(Radius.circular(3)),
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: buildList(),
          ),
        ],
      ),
    );
  }

  late Key _key;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final controller = PrimaryScrollController.of(context);
    _key = ValueKey(controller.hashCode);
  }

  @override
  Widget buildList() {
    return AiConclusionPanel.buildContent(
      context,
      theme,
      widget.item,
      key: _key,
      onSeek: widget.onSeek,
    );
  }
}
