import 'package:pilinarafuture/pages/webview/view.dart';
import 'package:pilinarafuture/router/route_input.dart';

WebviewPage webview(RouteInput input) {
  final options = input.arguments;
  return WebviewPage(
    url: input.params['url']!,
    standalone: true,
    uaType: input.params['uaType'],
    inApp: options is Map && options['inApp'] == true,
    off: options is Map && options['off'] == true,
  );
}
