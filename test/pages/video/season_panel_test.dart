import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/models_new/pgc/pgc_info_model/result.dart';
import 'package:pilinarafuture/pages/video/introduction/pgc/controller.dart';
import 'package:pilinarafuture/pages/video/introduction/pgc/widgets/season.dart';

class _Seasons extends Fake implements PgcIntroController {
  @override
  int seasonIndex = 12;
  @override
  final pgcItem = PgcInfoModel.fromJson({
    'seasons': [
      for (var i = 0; i < 13; i++)
        {'season_id': i, 'season_title': 'season $i'},
    ],
  });
  @override
  Future<bool> changeSeason(int seasonId) async {
    seasonIndex = seasonId;
    return true;
  }
}

void main() {
  for (final reduced in [true, false]) {
    testWidgets(
      'intro and side season rows own their positions and detach during selection, reduced=$reduced',
      (tester) async {
        final intro = _Seasons();
        Widget app(int count) => MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(disableAnimations: reduced),
            child: Scaffold(
              body: SizedBox(
                width: 330,
                child: Column(
                  children: [
                    for (var i = 0; i < count; i++)
                      SeasonPanel(key: ValueKey(i), pgcController: intro),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.pumpWidget(app(2));
        await tester.pumpAndSettle();
        final bars = tester
            .stateList<ScrollableState>(find.byType(Scrollable))
            .toList();
        expect(bars, hasLength(2));
        expect(bars[0].position, isNot(same(bars[1].position)));
        for (final bar in bars) {
          expect(bar.position.pixels, bar.position.maxScrollExtent);
        }
        intro.seasonIndex = 0;
        await tester.pumpWidget(app(2));
        if (reduced) {
          expect(bars[0].position.pixels, 0);
        } else {
          expect(bars[0].position.isScrollingNotifier.value, isTrue);
        }
        await tester.pumpWidget(app(1));
        await tester.pumpAndSettle();
        expect(bars[0].position.pixels, 0);
        await tester.tap(find.text('season 1'));
        expect(intro.seasonIndex, 1);
        await tester.pumpWidget(app(0));
        expect(tester.takeException(), isNull);
      },
    );
  }
}
