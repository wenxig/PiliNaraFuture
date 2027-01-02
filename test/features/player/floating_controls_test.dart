import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/features/player/domain/layout.dart';
import 'package:pilinarafuture/features/player/presentation/control_plane.dart';
import 'package:pilinarafuture/features/player/presentation/floating_controls.dart';

void main() {
  testWidgets(
    'a floating button keeps secondary gestures and video hit tests outside its bounds',
    (t) async {
      final start = FullscreenLayout.defaults(isMobile: true);
      final controls = AnimationController(vsync: t, value: 1);
      final sides = AnimationController(vsync: t, value: 1);
      addTearDown(controls.dispose);
      addTearDown(sides.dispose);
      final enabled = start.placement
          .configure(enabled: true)
          .place(.like, (x: .5, y: .5))
          .place(.lock, (x: .2, y: .4))
          .place(.pip, (x: .7, y: .5))
          .place(.fit, (x: .15, y: .56));
      final layout = start.withPlacement(enabled).toggle(.lock);
      final events = <String>[];
      Widget tree(bool locked, Size size) => MaterialApp(
        home: Scaffold(
          body: Align(
            alignment: Alignment.topLeft,
            child: SizedBox.fromSize(
              size: size,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => events.add('surface'),
                  ),
                  FloatingControls(
                    controls: controls,
                    sides: sides,
                    locked: locked,
                    layout: layout,
                    buttons: {
                      PlayerLayoutControl.like: InkWell(
                        onTap: () => events.add('like'),
                        onLongPress: () => events.add('triple'),
                        child: const SizedBox.square(
                          dimension: 40,
                          child: Icon(Icons.favorite),
                        ),
                      ),
                      PlayerLayoutControl.lock: IconButton(
                        onPressed: () => events.add('unlock'),
                        icon: const Icon(Icons.lock),
                      ),
                      PlayerLayoutControl.pip: null,
                      PlayerLayoutControl.fit: const SizedBox.shrink(),
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      for (final size in [const Size(720, 380), const Size(340, 580)]) {
        events.clear();
        controls.value = 1;
        await t.pumpWidget(tree(false, size));
        final frames = ControlPlane(size, layout).frames;
        final like = find.byIcon(Icons.favorite);
        expect(t.getCenter(like), frames[PlayerLayoutControl.like]!.center);
        await t.tap(like);
        await t.longPress(like);
        for (final item in [PlayerLayoutControl.pip, PlayerLayoutControl.fit]) {
          await t.tapAt(frames[item]!.center);
        }
        expect(find.byIcon(Icons.lock), findsNothing);
        expect(events, ['like', 'triple', 'surface', 'surface']);
        controls.value = 0;
        await t.pumpWidget(tree(true, size));
        await t.tapAt(frames[PlayerLayoutControl.like]!.center);
        await t.tap(find.byIcon(Icons.lock));
        expect(events.skip(4), ['surface', 'unlock']);
        expect(t.takeException(), isNull);
      }
      await t.pumpWidget(const SizedBox.shrink());
    },
  );
}
