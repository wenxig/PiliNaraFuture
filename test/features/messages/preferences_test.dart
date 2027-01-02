import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/messages/application/preferences.dart';
import 'package:pilinarafuture/grpc/bilibili/app/im/v1.pb.dart';

void main() {
  test('switches are single-flight per preference and failing one preserves another', () async {
    final a = Setting(switch_1: SettingSwitch(switchOn: false));
    final b = Setting(switch_1: SettingSwitch(switchOn: true));
    final barrier = Completer<LoadingState<void>>();
    final sent = <Setting>[];
    final first = MessagePreference(12, a, (values) {
      sent.add(values[12]!);
      return barrier.future;
    }, () => true);
    final second = MessagePreference(
      17,
      b,
      (_) async => const Success(null),
      () => true,
    );
    final request = first.update(a);
    expect(first.state.peek().saving, isTrue);
    expect(first.state.peek().item.switch_1.switchOn, isTrue);
    expect(a.switch_1.switchOn, isFalse);
    expect((await first.update(a)).isSuccess, isFalse);
    expect((await first.update(first.state.peek().item)).isSuccess, isFalse);
    expect(sent, hasLength(1));
    expect((await second.update(b)).isSuccess, isTrue);
    barrier.complete(const Failure('offline'));
    expect(await request, const Failure('offline'));
    expect(first.state.peek().item, same(a));
    expect(first.state.peek().saving, isFalse);
    expect(second.state.peek().item.switch_1.switchOn, isFalse);
  });

  test(
    'a rejected popup restores an absent selection and custom summary',
    () async {
      final item = Setting(
        redirect: SettingRedirect(
          windowSelect: redirectWindowSelect(
            item: [
              SelectItem(text: 'A'),
              SelectItem(text: 'B'),
            ],
          ),
          selectedSummary: 'custom',
        ),
      );
      final pref = MessagePreference(3, item, (changes) async {
        final redirect = changes.values.single.redirect;
        expect(redirect.selectedSummary, 'B');
        expect(redirect.windowSelect.item.map((item) => item.selected), [
          false,
          true,
        ]);
        return const Failure('offline');
      }, () => true);
      expect(
        await pref.update(item, item.redirect.windowSelect.item.last),
        const Failure('offline'),
      );
      expect(pref.state.peek().item.redirect.selectedSummary, 'custom');
      expect(
        item.redirect.windowSelect.item.where((item) => item.selected),
        isEmpty,
      );
    },
  );

  test('identical labels use stable option identity, an old menu cannot edit the next choice', () async {
    final first = SelectItem(text: 'same', selected: true);
    final second = SelectItem(text: 'same');
    final item = Setting(select: SettingSelect(item: [first, second]));
    final pref = MessagePreference(
      1,
      item,
      (_) async => const Success(null),
      () => true,
    );
    expect((await pref.update(item, second)).isSuccess, isTrue);
    expect(pref.state.peek().item.select.item.map((e) => e.selected), [
      false,
      true,
    ]);
    expect((await pref.update(item, first)).isSuccess, isFalse);
    expect(
      (await pref.update(pref.state.peek().item, second)).isSuccess,
      isFalse,
    );
    expect(first.selected, isTrue);
  });

  test(
    'an expired child cannot write to its parent after a page replacement',
    () {
      final item = Setting(
        redirect: SettingRedirect(settingPage: redirect2SettingPage()),
      );
      var current = true;
      final pref = MessagePreference(
        2,
        item,
        (_) async => const Success(null),
        () => current,
      )..children({10: Setting(switch_1: SettingSwitch(switchOn: true))});
      expect(item.redirect.settingPage.subSettings, isEmpty);
      current = false;
      pref.children({11: Setting()});
      expect(pref.state.peek().item.redirect.settingPage.subSettings.keys, [
        10,
      ]);
    },
  );
}
