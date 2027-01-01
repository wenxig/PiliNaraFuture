import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/platform/android_pip.dart';
import 'package:pilinarafuture/platform/ios_pip.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  const ios = MethodChannel('io.github.wenxig.pilinarafuture/pip');
  const android = MethodChannel('PiliNaraFuture');

  Future<void> send(MethodChannel channel, String method, Object? value) async {
    final result = await messenger.handlePlatformMessage(
      channel.name,
      channel.codec.encodeMethodCall(MethodCall(method, value)),
      null,
    );
    if (result != null) channel.codec.decodeEnvelope(result);
  }

  test(
    'Android PiP only accepts boolean state changes until detached',
    () async {
      final events = <bool>[];
      listenForAndroidPip(android, events.add);
      await send(android, 'onPipChanged', true);
      await send(android, 'onPipChanged', null);
      await send(android, 'other', false);
      await send(android, 'onPipChanged', false);
      listenForAndroidPip(android, null);
      await send(android, 'onPipChanged', true);
      expect(events, [true, false]);
    },
  );

  group('iOS PiP', () {
    final events = <Object>[];
    final activity = <bool>[];
    final requests = <String>[];
    var resumed = true;
    setUp(() async {
      resumed = true;
      events.clear();
      activity.clear();
      requests.clear();
      messenger.setMockMethodCallHandler(ios, (call) async {
        requests.add(call.method);
        return call.method == 'isAvailable' ? true : null;
      });
      await IOSPipHelper.init(
        resumed: () => resumed,
        onActive: activity.add,
        onFailure: () => events.add('error'),
        onBackgroundClose: () => events.add('stop'),
        onPlayback: events.add,
        onSkip: events.add,
      );
    });
    tearDown(() {
      IOSPipHelper.disconnect();
      messenger.setMockMethodCallHandler(ios, null);
    });
    void enter({bool auto = false}) => IOSPipHelper.enter(
      12,
      width: 640,
      height: 360,
      autoEnter: auto,
      state: const {},
    );
    test(
      'a detached player cannot receive playback or seek commands',
      () async {
        expect(IOSPipHelper.isAvailable, isTrue);
        await send(ios, 'setPlaying', true);
        enter();
        await send(ios, 'onStateChanged', {'active': true});
        expect(IOSPipHelper.isActive, isTrue);
        await send(ios, 'onStateChanged', {'active': true});
        await send(ios, 'setPlaying', false);
        await send(ios, 'skip', -1500);
        await send(ios, 'skip', 'not a number');
        IOSPipHelper.dispose();
        await send(ios, 'onStateChanged', {'active': true});
        await send(ios, 'setPlaying', true);
        expect(events, [false, const Duration(milliseconds: -1500)]);
        expect(IOSPipHelper.isActive, isFalse);
        expect(IOSPipHelper.needsUpdate, isFalse);
        expect(requests, ['isAvailable', 'enter', 'dispose']);
        expect(activity, [true]);
      },
    );
    test('an armed session survives a background close until auto-enter is disabled', () async {
      enter(auto: true);
      resumed = false;
      await send(ios, 'onStateChanged', {'active': true});
      await send(ios, 'onStateChanged', {'active': false, 'closed': true});
      expect(IOSPipHelper.needsUpdate, isTrue);
      await send(ios, 'onStateChanged', {'active': true});
      IOSPipHelper.disableAutoEnter();
      expect(IOSPipHelper.needsUpdate, isTrue);
      resumed = true;
      await send(ios, 'onStateChanged', {
        'active': false,
        'error': 'native failure',
      });
      await send(ios, 'setPlaying', true);
      expect(IOSPipHelper.needsUpdate, isFalse);
      expect(events, ['stop', 'error']);
      expect(activity, [true, false, true, false]);
    });
  });
}
