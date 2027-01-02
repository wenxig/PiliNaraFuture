import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/widgets/gesture/linked_content.dart';
import 'package:pilinarafuture/common/widgets/selection_text.dart';
import 'package:pilinarafuture/features/segments/application/reupload.dart';
import 'package:pilinarafuture/features/segments/presentation/reupload.dart';
import 'package:pilinarafuture/features/video/application/description.dart';
import 'package:pilinarafuture/models_new/video/video_detail/desc_v2.dart';
import 'package:pilinarafuture/router/navigation.dart';

class VideoDescription extends LinkedContent {
  const VideoDescription({
    super.key,
    required this.items,
    required this.onSeek,
    required this.reupload,
    this.launch = openLink,
  });

  final List<DescV2> items;
  final ValueChanged<Duration> onSeek;
  final Reupload? Function() reupload;
  final ValueChanged<String> launch;

  @override
  Object get linkOwner => items;

  @override
  Widget buildContent(BuildContext context, TextLinks links) {
    final style = TextStyle(color: Theme.of(context).colorScheme.primary);
    return SelectionText.rich(
      TextSpan(
        children: [
          for (final part in descriptionParts(items))
            if (part is DescriptionText)
              TextSpan(text: part.text)
            else
              TextSpan(
                text: part.text,
                style: style,
                recognizer: links.tap()
                  ..onTap = () => _tap(context, links, part),
              ),
        ],
      ),
      style: const TextStyle(height: 1.4),
    );
  }

  void _tap(BuildContext context, TextLinks links, DescriptionPart part) {
    final current = links.begin();
    switch (part) {
      case DescriptionText():
        return;
      case Mention(:final mid):
        nav.space(mid);
      case VideoReference(:final aid, :final bvid):
        nav.links.video(aid, bvid);
      case ChapterTime(:final position):
        onSeek(position);
      case DescriptionUrl(:final text, :final youtubeId):
        final offer = youtubeId == null ? null : reupload();
        if (offer == null || youtubeId == null) {
          launch(text);
          return;
        }
        offerReupload(
          context,
          offer: offer,
          id: youtubeId,
          current: current,
          open: () => launch(text),
        );
    }
  }
}
