import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/common/assets.dart';
import 'package:pilinarafuture/design/image_dimensions.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models_new/video/video_detail/episode.dart';
import 'package:pilinarafuture/pages/video/introduction/ugc/controller.dart';

class SeasonPanel extends StatelessWidget {
  const SeasonPanel({
    super.key,
    this.canTap = true,
    required this.showEpisodes,
    required this.ugcIntroController,
  });

  final bool canTap;
  final ShowEpisodes showEpisodes;
  final UgcIntroController ugcIntroController;

  @override
  Widget build(BuildContext context) => SignalBuilder(
    builder: (context) {
      final colorScheme = ColorScheme.of(context);
      final directory = ugcIntroController.directory.value;
      final section = directory.series(season: true);
      if (section == null || section.items.isEmpty) {
        return const SizedBox.shrink();
      }
      return Padding(
        padding: const .only(top: 8, left: 2, right: 2),
        child: Material(
          color: colorScheme.onInverseSurface,
          borderRadius: const .all(.circular(6)),
          child: InkWell(
            borderRadius: const .all(.circular(6)),
            onTap: canTap ? () => showEpisodes(type: .season) : null,
            child: Padding(
              padding: const .fromLTRB(8, 12, 8, 12),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      tr(
                        'pages.video.introduction.ugc.widgets.season.text_b53c6421',
                        [
                          ugcIntroController.videoDetail
                              .peek()
                              .ugcSeason
                              ?.title,
                        ],
                      ),
                      style: const TextStyle(fontSize: 12),
                      maxLines: 1,
                      overflow: .ellipsis,
                    ),
                  ),
                  const SizedBox(width: 15),
                  Image.asset(
                    Assets.livingStatic,
                    color: colorScheme.primary,
                    height: 12,
                    cacheHeight: 12.cacheSize(context),
                    semanticLabel: tr(
                      'pages.video.introduction.ugc.widgets.season.semanticlabel_0c4880e3',
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    '${directory.cursor.episode + 1}/${section.items.length}',
                    style: const TextStyle(fontSize: 12),
                  ),
                  const SizedBox(width: 6),
                  Icon(
                    Icons.arrow_forward_ios_outlined,
                    size: 13,
                    semanticLabel: tr(
                      'pages.video.introduction.ugc.widgets.season.semanticlabel_db8db053',
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    },
  );
}
