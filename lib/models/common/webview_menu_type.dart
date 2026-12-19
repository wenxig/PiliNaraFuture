import 'package:pilinarafuture/i18n/strings.dart';

enum WebviewMenuItem {
  refresh('models.webviewMenuItem.refresh'),
  copy('models.webviewMenuItem.copy'),
  openInBrowser('models.webviewMenuItem.openInBrowser'),
  clearCache('models.webviewMenuItem.clearCache'),
  resetCookie('models.webviewMenuItem.resetCookie'),
  goBack('models.webviewMenuItem.goBack');

  String get title => tr(_titleKey);
  final String _titleKey;
  const WebviewMenuItem(this._titleKey);
}
