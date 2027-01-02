import 'package:web/web.dart' as web;

void back() => web.window.history.back();
void consumeSource() {
  final url = Uri.base;
  if (!url.queryParameters.containsKey('source')) return;
  final params = {...url.queryParameters}..remove('source');
  final history = web.window.history;
  history.replaceState(
    history.state,
    '',
    url.replace(queryParameters: params).toString(),
  );
}

void newTab(Uri uri) {
  web.window.open(uri.toString(), '_blank', 'noopener');
}
