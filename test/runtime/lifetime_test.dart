import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/runtime/app_host.dart';
import 'package:pilinarafuture/runtime/lifetime.dart';

void main() {
  test('关闭只执行一次，等待在途保存，并在诊断失败后继续释放其他资源', () async {
    final events = <String>[];
    final issues = <(String, Type)>[];
    final flushing = Completer<void>();
    late AppLifetime lifetime;
    lifetime = AppLifetime(
      flush: () async {
        events.add('flush');
        await flushing.future;
        events.add('saved');
      },
      resume: () => events.add('resume'),
      release: {
        'stop': () {
          events.add('stop');
          unawaited(lifetime.close());
        },
        'compact': () => throw StateError('sensitive payload'),
        'boxes': () => events.add('boxes'),
      },
      exit: () => events.add('exit'),
      onFailure: (step, type) {
        issues.add((step, type));
        throw Exception('log unavailable');
      },
    );
    final flush = lifetime.background();
    final close = lifetime.close();
    expect(lifetime.close(), same(close));
    final quit = lifetime.quit();
    expect(lifetime.quit(), same(quit));
    expect(events, ['flush']);
    flushing.complete();
    await Future.wait([
      flush,
      quit,
      close,
      lifetime.resume(),
      lifetime.background(),
    ]);
    expect(events, ['flush', 'saved', 'stop', 'boxes', 'exit']);
    expect(issues, [('compact', StateError)]);
  });

  testWidgets('更换可见页面不释放全局资源，遮挡和恢复仍可执行，根销毁不强制退出', (tester) async {
    final events = <String>[];
    final lifetime = AppLifetime(
      flush: () => events.add('flush'),
      resume: () => events.add('resume'),
      release: {'close': () => events.add('close')},
      exit: () => events.add('exit'),
      onFailure: (step, type) => events.add('error'),
    );
    final states = <AppLifecycleState>[];
    AppHost host(Widget child) => AppHost(
      onLifecycle: states.add,
      lifetime: lifetime,
      onAttach: () => events.add('attach'),
      child: child,
    );
    final binding = tester.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpWidget(host(const SizedBox()));
    await tester.pumpWidget(host(const Placeholder()));
    expect(events, ['attach']);
    binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.hidden)
      ..handleAppLifecycleStateChanged(AppLifecycleState.paused)
      ..handleAppLifecycleStateChanged(AppLifecycleState.hidden)
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(events, ['attach', 'flush', 'flush', 'resume']);
    expect(states, <AppLifecycleState>[
      .inactive,
      .hidden,
      .paused,
      .hidden,
      .inactive,
      .resumed,
    ]);
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
    binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    expect(states, hasLength(6));
    expect(events.last, 'close');
    expect(events, isNot(contains('exit')));
  });
}
