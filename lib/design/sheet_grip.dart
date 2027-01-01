import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/route_result.dart';
import 'package:pilinarafuture/design/style.dart';

class SheetGrip extends StatelessWidget {
  const SheetGrip({super.key});
  @override
  Widget build(BuildContext context) => InkWell(
    borderRadius: Style.bottomSheetRadius,
    onTap: () => dismissRoute(context),
    child: Semantics(
      label: MaterialLocalizations.of(context).closeButtonLabel,
      button: true,
      child: SizedBox(
        height: 35,
        width: double.infinity,
        child: Center(
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: ColorScheme.of(context).outline,
              borderRadius: const .all(.circular(3)),
            ),
            child: const SizedBox(width: 32, height: 3),
          ),
        ),
      ),
    ),
  );
}
