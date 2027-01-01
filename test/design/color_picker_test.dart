import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/color_picker.dart';
import 'package:pilinarafuture/design/motion/modal.dart';
import 'package:pilinarafuture/domain/rgb.dart';
import 'package:pilinarafuture/i18n/strings.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadChineseStrings);
  test('RGB storage is opaque, fixed width, case insensitive and independent per channel', () {
    expect(Rgb24.fromArgb(0x02010002).hex, '010002');
    final rgb = Rgb24.tryParse('0Bcd01')!;
    expect(rgb.argb, 0xff0bcd01);
    expect(rgb[ColorChannel.green], 0xcd);
    expect(rgb.withChannel(ColorChannel.green, 12).hex, '0b0c01');
    expect(() => rgb.withChannel(ColorChannel.blue, 256), throwsRangeError);
    for (final hex in ['a', 'fffff', 'zzzzzz', '-12345', '0000012']) {
      expect(Rgb24.tryParse(hex), isNull);
    }
  });

  testWidgets(
    'hex cursor, invalid draft, and RGB sliders agree at confirmation',
    (tester) async {
      Color? selected;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => showAppDialog<void>(
                  context: context,
                  builder: (_) => MediaQuery(
                    data: const MediaQueryData(
                      textScaler: TextScaler.linear(1.7),
                    ),
                    child: AlertDialog(
                      contentPadding: const .symmetric(vertical: 16),
                      content: SlideColorPicker(
                        color: const Color(0xff000005),
                        showResetBtn: true,
                        onChanged: (value) => selected = value,
                      ),
                    ),
                  ),
                ),
                child: const Text('edit'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('edit'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'abc');
      await tester.pumpAndSettle();
      final confirm = find.widgetWithText(
        TextButton,
        tr('pages.setting.slide_color_picker.text_fac2a67a'),
      );
      expect(find.text(tr('color.incomplete')), findsOneWidget);
      expect(tester.widget<TextButton>(confirm).onPressed, isNull);
      tester.testTextInput.updateEditingValue(
        const TextEditingValue(
          text: '00cdfe',
          selection: TextSelection.collapsed(offset: 4),
        ),
      );
      await tester.pump();
      final controller = tester
          .widget<TextField>(find.byType(TextField))
          .controller!;
      expect(controller.text, '00CDFE');
      expect(controller.selection.baseOffset, 4);
      final sliders = tester.widgetList<Slider>(find.byType(Slider)).toList();
      expect(sliders.map((e) => e.value), [0, 205, 254]);
      sliders.first.onChanged!(42);
      await tester.pumpAndSettle();
      expect(controller.text, '2ACDFE');
      await tester.ensureVisible(confirm);
      await tester.tap(confirm);
      await tester.pumpAndSettle();
      expect(selected, const Color(0xff2acdfe));
    },
  );
}
