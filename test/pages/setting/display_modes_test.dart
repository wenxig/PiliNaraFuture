import 'dart:async';

import 'package:flutter_displaymode/flutter_displaymode.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/pages/setting/pages/display_mode.dart';
import 'package:pilinarafuture/settings/display_modes.dart';

const _normal = DisplayMode(id: 1, width: 1080, height: 2340, refreshRate: 60);
const _fast = DisplayMode(id: 2, width: 1080, height: 2340, refreshRate: 120);
const _renumbered = DisplayMode(
  id: 6,
  width: 1080,
  height: 2340,
  refreshRate: 120,
);

class _Window {
  var active = _normal, preferred = DisplayMode.auto;
  var modes = [DisplayMode.auto, _normal, _fast];
  bool unavailable = false, reject = false, failSave = false;
  String? saved;
  int reads = 0;
  final applied = <int>[];
  final writes = <String>[];
  Completer<void>? hold;
  late final preferences = DisplayPreferences(
    supported: () async {
      reads++;
      if (unavailable) throw StateError('detached');
      return modes;
    },
    active: () => Future.value(active),
    preferred: () => Future.value(preferred),
    apply: (choice) async {
      applied.add(choice.id);
      if (hold case final pending?) await pending.future;
      if (!reject) preferred = choice;
    },
    saved: () => saved,
    persist: (label) => Future.sync(() {
      if (failSave) throw StateError('disk');
      saved = label;
      writes.add(label);
    }),
  );
}

void main() {
  test(
    'restore only uses supported choices and does not erase older settings',
    () async {
      final device = _Window();
      await device.preferences.restore();
      expect(device.reads, 0);
      device.saved = _renumbered.toString();
      await device.preferences.restore();
      expect(device.applied, [_fast.id]);
      expect(device.writes, isEmpty);
      expect(device.saved, _renumbered.toString());
      expect(
        DisplayPreferences.resolve([
          _renumbered,
          _fast,
        ], '#9 1080x2340 @ 120Hz'),
        DisplayMode.auto,
      );
      expect(
        DisplayPreferences.resolve([_renumbered, _fast], _fast.toString()).id,
        _fast.id,
      );
      expect(
        DisplayPreferences.resolve([_fast], 'unknown 1080x2340 @ 120Hz'),
        DisplayMode.auto,
      );
      device.unavailable = true;
      await device.preferences.restore();
      await expectLater(device.preferences.read(), throwsA(anything));
      device.unavailable = false;
      expect((await device.preferences.read()).preferred, _fast);
    },
  );

  test('earlier restore cannot win over a newer choice and active remains independent', () async {
    final device = _Window()
      ..saved = _fast.toString()
      ..hold = Completer<void>();
    final restore = device.preferences.restore();
    final selected = device.preferences.select(_normal);
    device.hold!.complete();
    await restore;
    final snapshot = await selected;
    expect(snapshot.preferred, _normal);
    expect(device.applied, [_fast.id, _normal.id]);
    expect(device.writes, [_normal.toString()]);
    final newest = await device.preferences.select(_fast);
    expect(newest.preferred, _fast);
    expect(newest.active, _normal);
    expect(device.saved, _fast.toString());
  });

  test('stale or rejected selections never persist, storage failure restores the old preference', () async {
    final device = _Window();
    await expectLater(device.preferences.select(_renumbered), throwsStateError);
    expect(device.applied, isEmpty);
    device.reject = true;
    await expectLater(device.preferences.select(_fast), throwsStateError);
    device
      ..reject = false
      ..failSave = true;
    await expectLater(device.preferences.select(_fast), throwsStateError);
    expect(device.writes, isEmpty);
    expect(device.preferred, DisplayMode.auto);
    device.failSave = false;
    await device.preferences.select(_fast);
    expect(device.writes, [_fast.toString()]);
  });

  testWidgets(
    'opening is read-only and manual refresh and resume recheck the system selection',
    (tester) async {
      final device = _Window()
        ..preferred = _fast
        ..modes = [_normal, _fast, _renumbered];
      await tester.pumpWidget(
        MaterialApp(home: SetDisplayMode(preferences: device.preferences)),
      );
      await tester.pumpAndSettle();
      expect(find.byType(RadioListTile<DisplayMode>), findsNWidgets(3));
      expect(device.writes, isEmpty);
      expect(device.applied, isEmpty);
      expect(find.text('$_normal  [系统]'), findsOneWidget);
      device.active = _fast;
      await tester.tap(find.byIcon(Icons.refresh));
      await tester.pumpAndSettle();
      expect(find.text('$_fast  [系统]'), findsOneWidget);
      device.active = _normal;
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(find.text('$_normal  [系统]'), findsOneWidget);
      await tester.tap(find.text('自动'));
      await tester.pumpAndSettle();
      expect(device.writes, [DisplayMode.auto.toString()]);
      device.reject = true;
      await tester.tap(find.text('$_fast'));
      await tester.pumpAndSettle();
      expect(find.textContaining('无法切换显示模式'), findsOneWidget);
      expect(device.writes, hasLength(1));
    },
  );

  testWidgets('a detached display can recover without a timer or navigation', (
    tester,
  ) async {
    final device = _Window()..unavailable = true;
    await tester.pumpWidget(
      MaterialApp(home: SetDisplayMode(preferences: device.preferences)),
    );
    await tester.pumpAndSettle();
    expect(find.text('加载失败，点击重试'), findsOneWidget);
    device.unavailable = false;
    await tester.tap(find.text('加载失败，点击重试'));
    await tester.pumpAndSettle();
    expect(find.text('自动'), findsOneWidget);
    expect(device.applied, isEmpty);
    device.hold = Completer<void>();
    await tester.tap(find.text('$_fast'));
    await tester.pump();
    await tester.pumpWidget(const SizedBox());
    device.hold!.complete();
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
