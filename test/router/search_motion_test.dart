import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:hive_ce/hive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pilinarafuture/app/routing.dart' show configureNavigation;
import 'package:pilinarafuture/pages/search/view.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/storage/boxes.dart';

void main() {
  setUpAll(() async {
    localBoxes.setting = await Hive.openBox('setting', bytes: Uint8List(0));
    localBoxes.historyWord = await Hive.openBox(
      'historyWord',
      bytes: Uint8List(0),
    );
    await localBoxes.setting.putAll({
      'enableHotKey': false,
      'enableSearchRcmd': false,
      'searchSuggestion': false,
    });
    await localBoxes.historyWord.put('cacheList', ['test query']);
  });
  tearDownAll(Hive.close);

  testWidgets('opening search reveals the field and the history together', (
    t,
  ) async {
    final router = AppNavigation(
      builder: (input) =>
          input.id == RouteId.search ? const SearchPage() : const Scaffold(),
    );
    configureNavigation(router);
    await t.pumpWidget(
      GetMaterialApp.router(
        defaultTransition: Transition.native,
        routerDelegate: router,
        routeInformationParser: const AddressParser(),
      ),
    );
    await t.pumpAndSettle();
    router.open(RouteId.search);
    await t.pump();
    await t.pump();
    final field = find.byType(TextField);
    final route = ModalRoute.of(t.element(field))!;
    await t.pump(route.transitionDuration ~/ 2);
    final fade = find
        .ancestor(of: field, matching: find.byType(FadeTransition))
        .first;
    expect(
      t.widget<FadeTransition>(fade).opacity.value,
      inExclusiveRange(0, 1),
    );
    final body = find
        .descendant(
          of: find.byType(RouteAccent),
          matching: find.byType(ClipRect),
        )
        .first;
    final size = t.getSize(body);
    double height() => t.widget<ClipRect>(body).clipper!.getClip(size).height;
    expect(height(), inExclusiveRange(0, size.height));
    await t.pump(route.transitionDuration);
    expect(height(), size.height);
    expect(t.widget<TextField>(field).focusNode!.hasFocus, isTrue);
    expect(find.text('test query'), findsOneWidget);
    Get.back();
    await t.pump();
    await t.pump(route.reverseTransitionDuration ~/ 2);
    expect(height(), inExclusiveRange(0, size.height));
    await t.pumpAndSettle();
  });
}
