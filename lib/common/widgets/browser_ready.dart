import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/widgets/loading_widget/m3e_loading_indicator.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/observability/performance.dart';
import 'package:pilinarafuture/platform/browser_startup.dart';

/// Construct the native surface only after proxy and login setup. A retry
/// leaves the surrounding page controls and close gestures available.
class BrowserReady extends StatefulWidget {
  const BrowserReady({super.key, required this.builder, this.onReady});

  final WidgetBuilder builder;
  final Future<void> Function()? onReady;

  @override
  State<BrowserReady> createState() => _BrowserReadyState();
}

class _BrowserReadyState extends State<BrowserReady> {
  late Future<void> _task = _start();

  Future<void> _start() =>
      appPerformance.measure(Operation.browserSetup, () async {
        await browserStartup.prepare();
        if (mounted) await widget.onReady?.call();
      });

  @override
  Widget build(BuildContext context) => FutureBuilder<void>(
    future: _task,
    builder: (context, status) {
      if (status.connectionState != ConnectionState.done) {
        return Center(
          child: Semantics(
            label: tr('pagination.loading'),
            child: MediaQuery.disableAnimationsOf(context)
                ? const Icon(Icons.hourglass_empty)
                : const M3ELoadingIndicator(),
          ),
        );
      }
      if (status.hasError) {
        return Center(
          child: FilledButton.tonalIcon(
            icon: const Icon(Icons.refresh),
            onPressed: () => setState(() {
              _task = _start();
            }),
            label: Text(tr('collection.retry')),
          ),
        );
      }
      return widget.builder(context);
    },
  );
}
