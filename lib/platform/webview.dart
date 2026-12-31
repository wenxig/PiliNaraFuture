import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:path/path.dart' as path;

/// The same WebView2 profile must be shared by login, cookies and browsing.
/// Other platforms use their plugin's default environment.
WebViewEnvironment? get webViewEnvironment => _windows;
WebViewEnvironment? _windows;

Future<void> prepareWindowsWebView({
  required String supportDirectory,
  required String? browserArguments,
}) async {
  if (await WebViewEnvironment.getAvailableVersion() == null) return;
  _windows = await WebViewEnvironment.create(
    settings: WebViewEnvironmentSettings(
      additionalBrowserArguments: browserArguments,
      userDataFolder: path.join(supportDirectory, 'flutter_inappwebview'),
    ),
  );
}
