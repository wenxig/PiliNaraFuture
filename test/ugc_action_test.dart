import 'package:flutter_test/flutter_test.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/features/video/presentation/triple_press.dart';
import 'package:pilinarafuture/pages/video/introduction/ugc/controller.dart';
import 'package:pilinarafuture/pages/video/introduction/ugc/widgets/action_item.dart';
import 'package:pilinarafuture/pages/video/introduction/ugc/widgets/ugc_action.dart';
import 'package:pilinarafuture/runtime/feature_scope.dart';
import 'package:pilinarafuture/state/signals.dart';

class _Intro extends Fake implements UgcIntroController, TripleInput {
  @override
  final hasLike = signal(false);
  @override
  final hasFav = signal(false);
  final coin = signal(false);
  @override
  bool get hasCoin => coin.value;
  @override
  Animation<double> get progress => const AlwaysStoppedAnimation(0);
  final events = <String>[];
  @override
  void start() => events.add('start');
  @override
  void end([bool isTapUp = false]) => events.add('up=$isTapUp');
  @override
  void actionCoinVideo(BuildContext context) => events.add('coin');
  @override
  void showFavBottomSheet(BuildContext context, {bool isLongPress = false}) =>
      events.add('favorite=$isLongPress');
}

void main() {
  for (final overlay in [false, true]) {
    testWidgets(
      'UGC actions share icons, selection and gestures (overlay=$overlay)',
      (tester) async {
        final intro = _Intro();
        var count = 10;
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: FeatureScope<TripleInput>(
                value: intro,
                child: Row(
                  children: [
                    for (final type in UgcActionType.values)
                      UgcAction(
                        type: type,
                        intro: intro,
                        overlay: overlay,
                        count: () => count.toString(),
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
        void checkSizes() {
          for (final icon in tester.widgetList<Icon>(find.byType(Icon))) {
            expect(icon.size, overlay ? 26 : 18);
          }
        }

        checkSizes();
        expect(find.byIcon(FontAwesomeIcons.thumbsUp), findsOneWidget);
        expect(find.byIcon(FontAwesomeIcons.star), findsOneWidget);
        await tester.tap(find.byIcon(FontAwesomeIcons.thumbsUp));
        await tester.tap(find.byIcon(FontAwesomeIcons.b));
        await tester.tap(find.byIcon(FontAwesomeIcons.star));
        await tester.longPress(find.byIcon(FontAwesomeIcons.star));
        expect(intro.events, [
          'start',
          'up=true',
          'coin',
          'favorite=false',
          'favorite=true',
        ]);
        final hold = await tester.startGesture(
          tester.getCenter(find.byIcon(FontAwesomeIcons.thumbsUp)),
        );
        await tester.pump(const Duration(milliseconds: 600));
        expect(intro.events.last, 'start');
        await hold.cancel();
        expect(intro.events.last, 'up=false');
        count++;
        intro.hasLike.value = intro.coin.value = intro.hasFav.value = true;
        await tester.pumpAndSettle();
        checkSizes();
        expect(find.byIcon(FontAwesomeIcons.solidThumbsUp), findsOneWidget);
        expect(find.byIcon(FontAwesomeIcons.solidStar), findsOneWidget);
        for (final action in tester.widgetList<ActionItem>(
          find.byType(ActionItem),
        )) {
          expect(action.selectStatus, isTrue);
          expect(action.animation, same(intro.progress));
          expect(action.text, overlay ? action.semanticsLabel : '11');
        }
      },
    );
  }
}
