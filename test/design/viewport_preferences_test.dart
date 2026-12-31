import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';

import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/settings/viewport.dart';
import 'package:pilinarafuture/storage/boxes.dart';
import 'package:pilinarafuture/utils/storage_pref.dart';

void main() {
  setUpAll(() async {
    final folder = await Directory.systemTemp.createTemp('viewport_settings_');
    Hive.init(folder.path);
    localBoxes.setting = await Hive.openBox('setting');
    addTearDown(() async {
      await Hive.close();
      await folder.delete(recursive: true);
    });
  });
  setUp(() => localBoxes.setting.clear());

  testWidgets(
    'a live viewport follows grouped changes and stops listening on disposal',
    (tester) async {
      final inputScale = <double>[];
      late MediaQueryData media;
      final focus = FocusNode();
      addTearDown(focus.dispose);
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(
            size: Size(400, 800),
            devicePixelRatio: 2,
            textScaler: TextScaler.linear(1.4),
          ),
          child: ViewportPreferences(
            android: true,
            applyScale: inputScale.add,
            child: Focus(
              focusNode: focus,
              autofocus: true,
              child: Builder(
                builder: (context) {
                  media = MediaQuery.of(context);
                  return const SizedBox.shrink();
                },
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(media.size, const Size(400, 800));
      expect(media.textScaler.scale(20), 28);
      await tester.runAsync(
        () => prefs.writeAll([K.uiScale.to(1.25), K.defaultTextScale.to(1.1)]),
      );
      await tester.pumpAndSettle();
      expect(inputScale, [1.25]);
      expect(media.size, const Size(320, 640));
      expect(media.devicePixelRatio, 2.5);
      expect(media.textScaler.scale(20), 22);
      expect(focus.hasFocus, isTrue);
      await tester.runAsync(() => prefs.reset(K.defaultTextScale));
      await tester.pumpAndSettle();
      expect(inputScale, [1.25]);
      expect(media.textScaler.scale(20), 28);

      await tester.runAsync(() => prefs.reset(K.uiScale));
      await tester.pumpAndSettle();
      expect(media.size, const Size(400, 800));
      expect(inputScale, [1.25, 1.0]);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.runAsync(() => prefs.write(K.uiScale.to(1.5)));
      await tester.pump();
      expect(inputScale, [1.25, 1.0]);
    },
  );
  test(
    'invalid restored values fall back without modifying the original storage',
    () async {
      await prefs.writeAll([K.uiScale.to(-1), K.defaultTextScale.to(50)]);
      expect(Pref.uiScale, 1.0);
      expect(Pref.defaultTextScale, 1.0);
      expect(prefs.read(K.uiScale), -1);
      expect(prefs.read(K.defaultTextScale), 50);
    },
  );
}
