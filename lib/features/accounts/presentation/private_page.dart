import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/widgets/scaffold/simple_scaffold.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/i18n/strings.dart';

/// Remove the old account's content and dispose its models even when a
/// detail route remains in the navigator behind an account switcher.
class PrivatePage extends StatefulWidget {
  const PrivatePage({super.key, required this.child});

  final Widget child;

  @override
  State<PrivatePage> createState() => _PrivatePageState();
}

class _PrivatePageState extends State<PrivatePage> {
  final session = activeAccounts.captureMain();

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<int>(
    valueListenable: activeAccounts.mainRevision,
    child: widget.child,
    builder: (context, _, child) => session.current
        ? child!
        : SimpleScaffold(
            appBar: AppBar(),
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  tr('account.viewExpired'),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ),
  );
}
