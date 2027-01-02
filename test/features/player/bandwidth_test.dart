import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/features/player/application/bandwidth.dart';
import 'package:pilinarafuture/features/player/presentation/download_speed.dart';
import 'package:pilinarafuture/plugin/pl_player/controller.dart';
import 'package:pilinarafuture/plugin/pl_player/platform/player.dart';

class _Player extends Fake implements NativePlayer {
  @override
  final state = PlayerState()..playing = true;
  @override
  bool disposed = false;
  int reads = 0;
  String speed = '1024';
  @override
  String getProperty(String property) {
    expectSync(property, 'cache-speed');
    reads++;
    return speed;
  }
}

class _Controller extends Fake implements PlPlayerController {
  _Controller(this.bandwidth);
  @override
  final PlaybackBandwidth bandwidth;
}

void main() {
  testWidgets(
    'inline and fullscreen share the polling timer, offstage stops it',
    (tester) async {
      final player = _Player();
      player.state.position = const Duration(seconds: 1);
      final controller = _Controller(PlaybackBandwidth(() => player));
      addTearDown(controller.bandwidth.dispose);
      Widget readouts(bool visible, bool fullscreen) => MaterialApp(
        home: TickerMode(
          enabled: visible,
          child: Column(
            children: [
              PlaybackDownloadSpeed(
                controller: controller,
                inlineColor: Colors.black,
              ),
              if (fullscreen)
                PlaybackDownloadSpeed(
                  controller: controller,
                  alwaysVisible: true,
                ),
            ],
          ),
        ),
      );
      await tester.pumpWidget(readouts(true, true));
      expect(player.reads, 1);
      expect(find.textContaining('1 KiB/s'), findsNWidgets(2));
      player.speed = '2097152';
      await tester.pump(const Duration(seconds: 1));
      expect(player.reads, 2);
      expect(find.textContaining('2.0 MiB/s'), findsNWidgets(2));
      await tester.pumpWidget(readouts(false, false));
      expect(controller.bandwidth.value, isNull);
      await tester.pump(const Duration(seconds: 3));
      expect(player.reads, 2);
      await tester.pumpWidget(readouts(true, false));
      expect(player.reads, 3);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 2));
      expect(player.reads, 3);
    },
  );

  testWidgets(
    'delayed platform samples never cross source changes or a lost listener',
    (tester) async {
      var now = 0;
      final player = _Player();
      final samples = <Completer<int?>>[];
      final meter = PlaybackBandwidth(
        () => player,
        elapsedUs: () => now,
        readApplicationBytes: () {
          final reply = Completer<int?>();
          samples.add(reply);
          return reply.future;
        },
      );
      addTearDown(meter.dispose);
      void update() {}
      Future<void> step() async {
        now += 1000000;
        await tester.pump(const Duration(seconds: 1));
      }

      meter.addListener(update);
      expect(player.reads, 0);
      expect(samples, hasLength(1));
      await step();
      expect(samples, hasLength(1));
      meter.reset();
      await step();
      samples[1].complete(900);
      await tester.pump();
      samples.first.complete(50);
      await tester.pump();
      expect(meter.value, isNull);
      await step();
      samples.last.complete(1050);
      await tester.pump();
      expect(meter.value, (bytesPerSecond: 150.0, application: true));
      await step();
      samples.last.complete(999);
      await tester.pump();
      expect(meter.value, isNull);
      await step();
      meter.removeListener(update);
      samples.last.complete(2000);
      await tester.pump();
      expect(meter.value, isNull);
      expect(player.reads, 0);
    },
  );

  testWidgets(
    'app counter unavailable and invalid decoder rates do not keep stale values',
    (tester) async {
      final player = _Player();
      player.state.position = const Duration(milliseconds: 500);
      var requests = 0;
      final meter = PlaybackBandwidth(
        () => player,
        readApplicationBytes: () {
          requests++;
          if (requests == 1) throw MissingPluginException();
          throw PlatformException(code: 'unavailable');
        },
      );
      addTearDown(meter.dispose);
      void update() {}
      meter.addListener(update);
      expect(meter.value, (bytesPerSecond: 1024.0, application: false));
      for (final value in ['NaN', '-1', '']) {
        player.speed = value;
        await tester.pump(const Duration(seconds: 1));
        expect(meter.value, isNull);
      }
      player.disposed = true;
      await tester.pump(const Duration(seconds: 1));
      expect(player.reads, 4);
      expect(requests, 3);
      meter.removeListener(update);
    },
  );
}
