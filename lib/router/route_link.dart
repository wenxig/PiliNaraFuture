import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pilinarafuture/router/browser_stub.dart'
    if (dart.library.js_interop) 'package:pilinarafuture/router/browser_web.dart'
    as browser;

typedef LinkBuilder = Widget Function(VoidCallback onTap);

/// Keep the outer extension/userscript address intact when opening a new tab.
Widget routeLink(
  Uri? Function() address,
  VoidCallback onTap,
  LinkBuilder build,
) {
  if (!kIsWeb) return build(onTap);
  final target = address();
  if (target == null) return build(onTap);
  final url = Uri.parse('${Uri.base.removeFragment()}#$target');
  void open() => browser.newTab(url);
  return Semantics(
    link: true,
    linkUrl: url,
    child: GestureDetector(
      onTertiaryTapUp: (_) => open(),
      child: build(() {
        final keyboard = HardwareKeyboard.instance;
        if (keyboard.isMetaPressed || keyboard.isControlPressed) {
          open();
        } else {
          onTap();
        }
      }),
    ),
  );
}
