import 'package:pilinarafuture/i18n/strings.dart';
import 'package:material_ui/material_ui.dart';

class RouteFailurePage extends StatelessWidget {
  const RouteFailurePage({
    super.key,
    required this.message,
    required this.home,
    this.retry,
  });
  final String message;
  final VoidCallback home;
  final VoidCallback? retry;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(),
    body: Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(message),
          if (retry != null)
            TextButton(
              onPressed: retry,
              child: Text(tr('routes.not_found.text_b8784c8d')),
            ),
          TextButton(
            onPressed: home,
            child: Text(tr('routes.not_found.text_6774a77d')),
          ),
        ],
      ),
    ),
  );
}
