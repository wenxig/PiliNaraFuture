import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pilinarafuture/pages/login/view.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pretty_qr_code/pretty_qr_code.dart';

void main() {
  testWidgets('replace QR without overlap or layout changes', (t) async {
    final key = GlobalKey();
    var retries = 0;
    Future<void> show(
      LoadingState<({String authCode, String url})> state, {
      bool reduced = false,
    }) => t.pumpWidget(
      MaterialApp(
        home: Material(
          child: Center(
            child: MediaQuery(
              data: MediaQueryData(disableAnimations: reduced),
              child: LoginQrDisplay(
                state: state,
                boundaryKey: key,
                onReload: () => retries++,
              ),
            ),
          ),
        ),
      ),
    );
    final loading = LoadingState<({String authCode, String url})>.loading();
    await show(loading);
    expect(t.getSize(find.byKey(key)), const Size.square(200));
    for (final url in ['one', 'two']) {
      await show(Success((authCode: 'code', url: url)));
      expect(find.byType(PrettyQrView), findsOneWidget);
      await t.pump(const Duration(milliseconds: 75));
      expect(find.byType(PrettyQrView), findsOneWidget);
      expect(t.getSize(find.byKey(key)), const Size.square(200));
      final boundary = t.renderObject<RenderRepaintBoundary>(find.byKey(key));
      final image = boundary.toImageSync(pixelRatio: 3);
      expect((image.width, image.height), (600, 600));
      image.dispose();
      await t.pump(const Duration(milliseconds: 75));
      await show(loading);
      expect(find.byType(PrettyQrView), findsNothing);
    }
    await show(Failure('network ' * 80), reduced: true);
    await t.pump();
    expect(t.getSize(find.byKey(key)), const Size.square(200));
    await t.ensureVisible(find.bySubtype<FilledButton>());
    await t.pump();
    await t.tap(find.bySubtype<FilledButton>());
    expect(retries, 1);
  });
}
