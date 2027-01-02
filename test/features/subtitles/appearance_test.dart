import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/features/subtitles/application/appearance.dart';
import 'package:pilinarafuture/features/subtitles/presentation/appearance_sheet.dart';
import 'package:pilinarafuture/features/subtitles/presentation/layer.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/settings/catalog_index.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/storage/boxes.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late SubtitleAppearance appearance;
  var errors = 0;
  setUpAll(() async {
    localBoxes.setting = await Hive.openBox(
      'subtitle_appearance',
      bytes: Uint8List(0),
    );
    await loadChineseStrings();
    addTearDown(Hive.close);
  });
  setUp(() async {
    await localBoxes.setting.clear();
    errors = 0;
    appearance = SubtitleAppearance(prefs, onError: () => errors++);
    addTearDown(() {
      appearance.close();
      expect(errors, 0);
    });
  });

  test(
    'each setting has exactly one field, from the catalog and using its range',
    () {
      expect(SubtitleLane.allFields.toSet().length, 13);
      for (final field in SubtitleLane.allFields) {
        expect(findSettingNode(field.address)?.field, same(field));
        expect(field.divisions, greaterThan(0));
        expect(appearance[field], field.initial);
        expect(field.fromSlider(field.min!.toDouble()).value, field.min);
        expect(field.fromSlider(field.max!.toDouble()).value, field.max);
      }
      expect(K.subtitleSecondaryFontScaleFS.initial, 1.1);
      expect(K.subtitleSecondarySpacing.divisions, 400);
      expect(K.subtitleStrokeWidth.divisions, 50);
    },
  );

  test(
    'control clearance is never committed, even when editing another lane',
    () async {
      final above = subtitleConfiguration(
        appearance,
        fullscreen: true,
        avoidControls: true,
      );
      final below = subtitleConfiguration(
        appearance,
        fullscreen: false,
        avoidControls: false,
      );
      expect(above.padding.bottom, 70);
      expect(below.padding.bottom, 24);
      expect(above.style.fontSize, 24);
      expect(below.secondaryStyle!.fontSize, closeTo(12.8, 1e-6));
      expect(above.secondaryStyle!.fontSize, closeTo(17.6, 1e-6));
      appearance
        ..preview(K.subtitleSecondaryFontScaleFS, 1.137)
        ..preview(K.subtitleSecondaryBgOpacity, 0)
        ..preview(K.subtitleSecondaryStrokeWidth, 1.9)
        ..preview(K.subtitlePaddingH, 12);
      final full = subtitleConfiguration(
        appearance,
        fullscreen: true,
        avoidControls: true,
      );
      expect(full.secondaryStyle!.fontSize, closeTo(1.14 * 16, 1e-6));
      expect(full.style.backgroundColor, isNotNull);
      expect(full.strokeStyle, isNull);
      expect(
        full.secondaryStrokeStyle!.foreground!.strokeWidth,
        closeTo(1.9, 1e-6),
      );
      expect(full.secondaryStyle!.backgroundColor, isNull);
      expect(full.padding, const EdgeInsets.fromLTRB(12, 0, 12, 70));
      expect(localBoxes.setting.isEmpty, isTrue);
      await appearance.save();
      expect(prefs.contains(K.subtitlePaddingB), isFalse);
      expect(prefs.read(K.subtitleSecondaryFontScaleFS), 1.14);
      expect(prefs.read(K.subtitleSecondaryStrokeWidth), 1.9);
      expect(localBoxes.setting.length, 4);
      await appearance.move(99.5);
      expect(
        subtitleConfiguration(
          appearance,
          fullscreen: false,
          avoidControls: true,
        ).padding.bottom,
        100,
      );
      expect(prefs.read(K.subtitlePaddingB), 100);
    },
  );

  test('external edits, cancelled previews, legacy opacity, and late input remain independent', () async {
    expect(appearance[K.subtitlePaddingB], 24);
    appearance
      ..preview(K.subtitleFontScale, 1.26)
      ..preview(K.subtitleFontScale, 1)
      ..preview(K.subtitleBgOpacity, .33)
      ..preview(K.subtitleSecondaryFontScale, double.nan);
    await prefs.write(K.subtitlePaddingB.to(16));
    await Future<void>.delayed(Duration.zero);
    expect(appearance[K.subtitlePaddingB], 16);
    await appearance.save();
    expect(localBoxes.setting.toMap(), {
      'subtitlePaddingB': 16,
      'subtitleBgOpaticy': .33,
    });
    await appearance.move(-18);
    expect(prefs.read(K.subtitlePaddingB), 0);
    appearance.close();
    await appearance.move(44);
    expect(prefs.read(K.subtitlePaddingB), 0);
  });

  Widget host({double width = 480, double scale = 1, bool reduced = false}) =>
      MaterialApp(
        home: Scaffold(
          body: MediaQuery(
            data: MediaQueryData(
              textScaler: TextScaler.linear(scale),
              disableAnimations: reduced,
            ),
            child: Center(
              child: SizedBox(
                width: width,
                child: SubtitleAppearanceSheet(appearance: appearance),
              ),
            ),
          ),
        ),
      );
  Finder slider(NumericKey<num> field) => find.descendant(
    of: find.byKey(ValueKey(field)),
    matching: find.byType(Slider),
  );

  testWidgets(
    'release, interruption and segment selection use the visible lane',
    (t) async {
      await t.pumpWidget(host());
      final first = slider(K.subtitleFontScale);
      expect(t.widget<Slider>(first).label, '100.0%');
      expect(t.widget<Slider>(first).divisions, 200);
      final gesture = await t.startGesture(t.getCenter(first));
      await gesture.moveBy(const Offset(35, 0));
      await t.pump(const Duration(milliseconds: 45));
      expect(appearance[K.subtitleFontScale], greaterThan(1.5));
      await gesture.cancel();
      await t.pumpAndSettle();
      expect(appearance[K.subtitleFontScale], 1);
      await t.tap(find.text('副字幕'));
      await t.pumpAndSettle();
      expect(first, findsNothing);
      final second = slider(K.subtitleSecondaryFontScaleFS);
      expect(t.widget<Slider>(second).label, '110.0%');
      await t.tap(second);
      await t.pumpAndSettle();
      expect(appearance[K.subtitleSecondaryFontScaleFS], 1.5);
      expect(appearance[K.subtitleFontScale], 1);
      await t.runAsync(appearance.save);
      expect(localBoxes.setting.toMap(), {'subtitleSecondaryFontScaleFS': 1.5});
      await t.tap(
        find.descendant(
          of: find.byKey(
            const ValueKey<NumericKey<num>>(K.subtitleSecondaryFontScaleFS),
          ),
          matching: find.byIcon(Icons.refresh),
        ),
      );
      await t.pumpAndSettle();
      expect(appearance[K.subtitleSecondaryFontScaleFS], 1.1);
      expect(t.takeException(), isNull);
    },
  );

  testWidgets('narrow screens and large fonts leave both lanes operable', (
    t,
  ) async {
    for (final locale in [chineseLocale, englishLocale]) {
      await t.runAsync(() => loadAppStrings([locale]));
      await t.pumpWidget(host(width: 260, scale: 2.5, reduced: true));
      await t.pumpAndSettle();
      final secondary = find.text(
        tr('pages.video.widgets.header_control.text_ea3b8c9e'),
      );
      await t.ensureVisible(secondary);
      await t.tap(secondary);
      await t.pumpAndSettle();
      expect(
        t
            .widget<SegmentedButton<SubtitleLane>>(
              find.byType(SegmentedButton<SubtitleLane>),
            )
            .selected,
        {SubtitleLane.secondary},
      );
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox());
    }
  });
}
