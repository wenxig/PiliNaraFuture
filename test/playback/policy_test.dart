import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/playback/policy.dart';

void main() {
  test('the network sample is shared and explicit play wins over a late mobile response', () async {
    final policy = PlaybackPolicy(autoplay: true);
    final connection = Completer<bool>();
    final result = policy.network(
      wifiOnly: true,
      needsProfile: true,
      wifi: () => connection.future,
      current: () => true,
    );
    policy.autoplay = true;
    connection.complete(false);
    expect(await result, isFalse);
    expect(policy.autoplay, isTrue);
    expect(
      await policy.network(
        wifiOnly: true,
        needsProfile: false,
        wifi: () => fail('repeat network lookup'),
        current: () => true,
      ),
      isNull,
    );
  });
  test('discarded lookups do not consume the initial policy, autoplay only stops once', () async {
    final policy = PlaybackPolicy(autoplay: true);
    var checks = 0;
    Future<bool?> query(bool active) => policy.network(
      wifiOnly: true,
      needsProfile: false,
      wifi: () async {
        checks++;
        return false;
      },
      current: () => active,
    );
    expect(await query(false), isNull);
    expect(policy.autoplay, isTrue);
    expect(await query(true), isFalse);
    expect(policy.autoplay, isFalse);
    policy.autoplay = true;
    expect(await query(true), isNull);
    expect(checks, 2);
    expect(
      PlaybackPolicy.initialQuality(
        preferred: 80,
        halfScreen: 64,
        fullscreen: false,
      ),
      64,
    );
    expect(
      PlaybackPolicy.initialQuality(
        preferred: 32,
        halfScreen: 64,
        fullscreen: false,
      ),
      32,
    );
    expect(
      PlaybackPolicy.initialQuality(
        preferred: 80,
        halfScreen: 64,
        fullscreen: true,
      ),
      80,
    );
  });
  test('manual quality, owner and fullscreen transitions revoke pending promotions', () async {
    final applied = <int>[];
    final cached = <int>[];
    final policy = PlaybackPolicy(autoplay: true);
    Future<void> select(int desired, {bool current = true}) => policy.upgrade(
      wifi: () async => true,
      current: () => current,
      available: (_) => desired,
      selected: 64,
      remember: cached.add,
      apply: applied.add,
    );
    final manual = select(120);
    policy.cancelUpgrade();
    await manual;
    await select(120, current: false);
    await Future.wait([select(116), select(80)]);
    await select(32);
    expect(cached, [80, 64]);
    expect(applied, [80]);
  });
}
