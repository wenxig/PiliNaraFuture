import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/features/video/domain/directory.dart';
import 'package:pilinarafuture/models_new/video/video_detail/data.dart';
import 'package:pilinarafuture/models_new/video/video_detail/page.dart';
import 'package:pilinarafuture/models_new/video/video_detail/section.dart';
import 'package:pilinarafuture/models_new/video/video_detail/ugc_season.dart';
import 'package:pilinarafuture/pages/video/introduction/ugc/controller.dart';
import 'package:pilinarafuture/pages/video/introduction/ugc/widgets/page.dart';
import 'package:pilinarafuture/pages/video/introduction/ugc/widgets/season.dart';
import 'package:pilinarafuture/state/signals.dart';

class _Intro extends Fake implements UgcIntroController {
  @override
  String get bvid => 'b';
  @override
  final videoDetail = signal(
    VideoDetailData(
      cid: 1,
      bvid: 'b',
      pages: [
        for (var i = 1; i <= 16; i++) Part(cid: i, part: 'part $i', page: i),
      ],
      ugcSeason: UgcSeason(
        id: 33,
        title: 'season',
        sections: [
          SectionItem.fromJson({
            'episodes': [
              {'cid': 90},
              {'cid': 1},
              {'cid': 42},
            ],
          }),
        ],
      ),
    ),
  );
  @override
  late final Signal<EpisodeDirectory> directory = signal(
    EpisodeDirectory.read(videoDetail.peek(), 16),
  );
  @override
  int get partIndex => directory.peek().partIndex;
}

void main() {
  for (final reduced in [true, false]) {
    testWidgets(
      'panels follow the same directory through reorder, unmount and removal, reduced=$reduced',
      (tester) async {
        final intro = _Intro();
        await tester.pumpWidget(
          MaterialApp(
            home: MediaQuery(
              data: MediaQueryData(disableAnimations: reduced),
              child: Scaffold(
                body: SizedBox(
                  width: 340,
                  child: Column(
                    children: [
                      PagePanel(ugcIntroController: intro),
                      SeasonPanel(
                        showEpisodes: ({required type, episodeType}) {},
                        ugcIntroController: intro,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('2/3'), findsOneWidget);
        expect(find.text('16').hitTestable(), findsOneWidget);
        final position = tester
            .state<ScrollableState>(find.byType(Scrollable))
            .position;
        expect(position.pixels, position.maxScrollExtent);
        intro.directory.value = intro.directory.peek().rotate(season: false);
        await tester.pump();
        if (reduced) expect(position.pixels, 0);
        await tester.pumpAndSettle();
        expect(position.pixels, 0);
        expect(find.text('16').hitTestable(), findsOneWidget);
        intro.directory.value = intro.directory.peek().at(1);
        intro.directory.value = intro.directory.peek().at(16);
        await tester.pumpAndSettle();
        expect(position.pixels, 0);
        intro.directory.value = EpisodeDirectory.read(VideoDetailData(), 1);
        await tester.pumpAndSettle();
        expect(find.byType(Scrollable), findsNothing);
        expect(find.text('2/3'), findsNothing);
        intro.directory.value = EpisodeDirectory.read(
          intro.videoDetail.peek(),
          16,
        );
        await tester.pumpWidget(const SizedBox.shrink());
        expect(tester.takeException(), isNull);
      },
    );
  }
}
