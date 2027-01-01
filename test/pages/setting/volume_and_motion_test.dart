import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/widgets/scroll_physics.dart';
import 'package:pilinarafuture/design/motion/modal.dart';
import 'package:pilinarafuture/features/player/presentation/volume_setting.dart';
import 'package:pilinarafuture/pages/setting/widgets/tab_spring_dialog.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/settings/sound.dart';
import 'package:pilinarafuture/settings/tab_spring.dart';
import 'package:pilinarafuture/storage/boxes.dart';

void main() {
  setUpAll(() async {
    localBoxes.setting = await Hive.openBox('setting', bytes: Uint8List(0));
    addTearDown(Hive.close);
  });
  setUp(() async {
    await localBoxes.setting.clear();
  });

  test(
    'desktop limit never raises the current gain and saves a clamp together',
    () async {
      await prefs.write(K.desktopVolume.to(2.4));
      final seen = <({double limit, double gain})>[];
      void update() =>
          seen.add((limit: prefs.maxVolume, gain: prefs.desktopVolume));
      final stop = prefs.observe({
        K.maxVolume: update,
        K.desktopVolume: update,
      });
      addTearDown(stop);
      await prefs.setVolumeLimit(1.45);
      await Future<void>.delayed(Duration.zero);
      expect(seen, isNotEmpty);
      expect(seen.every((e) => e == (limit: 1.45, gain: 1.45)), true);
      await prefs.setVolumeLimit(2);
      expect(prefs.desktopVolume, 1.45);
      expect(() => prefs.setVolumeLimit(double.infinity), throwsArgumentError);
      expect(prefs.maxVolume, 2);
    },
  );

  testWidgets('audio and video labels update from a shared persisted volume', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Column(
            children: [PlayerVolumeLabel(), PlayerVolumeLabel(subtitle: true)],
          ),
        ),
      ),
    );
    expect(find.textContaining('100%'), findsNWidgets(2));
    await tester.runAsync(() => prefs.write(K.playerVolume.to(165)));
    await tester.pumpAndSettle();
    expect(find.textContaining('165%'), findsNWidgets(2));
    await tester.runAsync(() => prefs.write(K.enableAppVolume.to(true)));
    await tester.pumpAndSettle();
    expect(find.textContaining('165%'), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('cancel and save use the visible rounded amount exactly once', (
    tester,
  ) async {
    final applied = <double>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => FilledButton(
              onPressed: () =>
                  showPlayerVolumeDialog(context, onChanged: applied.add),
              child: const Text('edit'),
            ),
          ),
        ),
      ),
    );
    for (final confirm in [false, true]) {
      await tester.tap(find.text('edit'));
      await tester.pumpAndSettle();
      final slider = tester.widget<Slider>(find.byType(Slider));
      expect(slider.divisions, 40);
      slider.onChanged!(159.999999);
      await tester.pump();
      expect(find.text('160%'), findsOneWidget);
      await tester.tap(
        confirm ? find.byType(TextButton).last : find.byType(TextButton).first,
      );
      await tester.pumpAndSettle();
      expect(prefs.playerVolume, confirm ? 160 : 100);
      expect(applied, confirm ? [160] : isEmpty);
    }
  });

  test('spring uses the current setting, resets immediately and rejects malformed backups', () async {
    await localBoxes.setting.put('springDescription', [7, 425, 35]);
    expect(tabBarScrollPhysics.spring.mass, 7);
    await prefs.remove(K.springDescription);
    expect(tabBarScrollPhysics.spring, same(TabSpring.standard));
    for (final value in [
      <num>[],
      [1, 2],
      [-1, 500, 40],
      [1, 0, 2],
      [1, 2, double.nan],
      [1, 2, 0],
      [1, 2, 3, 4],
    ]) {
      expect(TabSpring.decode(value), same(TabSpring.standard));
    }
    for (final spring in [
      TabSpring.physical(7, 438.1234, 31.23)!,
      TabSpring.physical(.5, 100, 30)!,
    ]) {
      final next = TabSpring.timing(
        TabSpring.seconds(spring),
        spring.bounce,
        mass: spring.mass,
      )!;
      expect(next.mass, spring.mass);
      expect(next.stiffness, closeTo(spring.stiffness, 1e-8));
      expect(next.damping, closeTo(spring.damping, 1e-8));
    }
    expect(TabSpring.timing(.3, 1), isNull);
    expect(TabSpring.timing(.3, -1), isNull);
    expect(TabSpring.timing(0, 0), isNull);
    expect(TabSpring.timing(double.infinity, 0), isNull);
    expect(
      TabSpring.seconds(TabSpring.timing(.300345, .05)!),
      closeTo(.300345, 1e-12),
    );
  });

  testWidgets('invalid spring edits stay in the dialog and may be corrected', (
    tester,
  ) async {
    Change? returned;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: FilledButton(
              onPressed: () async {
                returned = await showAppDialog<Change>(
                  context: context,
                  builder: (_) => TabSpringDialog(initial: TabSpring.standard),
                );
              },
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    final fields = find.byType(TextFormField);
    expect(fields, findsNWidgets(3));
    await tester.enterText(fields.first, '0');
    await tester.tap(find.byType(TextButton).last);
    await tester.pumpAndSettle();
    expect(returned, isNull);
    expect(fields, findsNWidgets(3));
    await tester.enterText(fields.first, '2');
    await tester.tap(find.byType(TextButton).first);
    await tester.pumpAndSettle();
    expect(fields, findsNWidgets(2));
    await tester.enterText(fields.first, '0,35');
    await tester.enterText(fields.last, '0.2');
    await tester.tap(find.byType(TextButton).last);
    await tester.pumpAndSettle();
    final spring = TabSpring.decode(returned!.value as List<num>);
    expect(spring.mass, 2);
    expect(spring.bounce, closeTo(.2, 1e-10));
    expect(TabSpring.seconds(spring), closeTo(.35, 1e-10));
  });
}
