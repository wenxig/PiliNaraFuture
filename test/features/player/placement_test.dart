import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/features/player/domain/layout.dart';

void main() {
  final initial = FullscreenLayout.defaults(isMobile: true);
  test(
    'the original preference shape survives until free placement is used',
    () {
      expect(initial.toJson().containsKey('placement'), isFalse);
      expect(initial.placement.enabled, isFalse);
      expect(initial.placement.snap, isTrue);
      expect(initial.placement.positions, isEmpty);
      final moved = initial.move(.share, .actions, 0);
      final floating = moved.withPlacement(
        moved.placement
            .configure(enabled: true)
            .place(.like, (x: .5, y: .25))
            .place(.qa, (x: .3, y: .1)),
      );
      expect(floating.shows(.like), isTrue);
      expect(floating.showInBar(.like), isFalse);
      expect(floating.showInBar(.favorite), isTrue);
      final hidden = floating.toggle(.like).move(.coin, .actions, 0);
      final disabled = hidden.withPlacement(
        hidden.placement.configure(enabled: false, snap: false),
      );
      final read = FullscreenLayout.fromJson(
        jsonDecode(jsonEncode(disabled.toJson())),
        fallback: initial,
      );
      expect(read.items(.actions).take(2), [
        PlayerLayoutControl.coin,
        PlayerLayoutControl.share,
      ]);
      expect(read.placement.snap, isFalse);
      expect(read.placement.enabled, isFalse);
      expect(read.docked(.like), isTrue);
      expect(read.shows(.like), isFalse);
      expect(read.showInBar(.qa), isTrue);
      final again = read.withPlacement(read.placement.configure(enabled: true));
      expect(again.showInBar(.qa), isFalse);
      expect(again.placement.positions[PlayerLayoutControl.like], (
        x: .5,
        y: .25,
      ));
      expect(
        again.placement
            .place(.qa, null)
            .positions
            .containsKey(PlayerLayoutControl.qa),
        isFalse,
      );
      expect(again.placement.positions.clear, throwsUnsupportedError);
      expect(again.placement.reset().positions, isEmpty);
      expect(again.placement.positions, hasLength(2));
    },
  );

  test('corrupt coordinates and fixed or unknown controls cannot displace other items', () {
    final read = ControlPlacement.read({
      'enabled': true,
      'positions': {
        'clock': [.5, .1],
        'online': [.1, .2],
        'unknown': [.2, .3],
        'lock': [1, 'zero'],
        'like': [double.infinity, 0],
        'coin': [.2, double.nan],
        'fit': [0],
        'screenshot': true,
        'qa': [-10, 1.1],
        'pip': [1, 0],
      },
    });
    expect(read.positions, {
      PlayerLayoutControl.qa: (x: 0.0, y: 1.0),
      PlayerLayoutControl.pip: (x: 1.0, y: 0.0),
    });
    expect(read.place(.clock, (x: .2, y: .6)), same(read));
    expect(read.place(.lock, (x: .2, y: double.nan)), same(read));
    expect(read.floating(.qa), isTrue);
    expect(read.floating(.battery), isFalse);
    expect(ControlPlacement.read('bad').isDefault, isTrue);
    expect(
      ControlPlacement.read({
        'positions': ['speed'],
      }).isDefault,
      isTrue,
    );
  });
}
