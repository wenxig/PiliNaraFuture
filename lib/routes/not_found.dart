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
            TextButton(onPressed: retry, child: const Text('重试')),
          TextButton(onPressed: home, child: const Text('回到首页')),
        ],
      ),
    ),
  );
}
