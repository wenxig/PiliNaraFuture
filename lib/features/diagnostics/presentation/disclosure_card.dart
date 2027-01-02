import 'dart:math' show pi;

import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/design/icon_button.dart';
import 'package:pilinarafuture/design/motion/disclosure.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/state/signals.dart';

/// Expansion lives with the report, including while its sliver child is gone.
/// A single progress value drives the arrow and details through reversals.
class DisclosureCard extends StatelessWidget {
  const DisclosureCard({
    required this.expanded,
    required this.header,
    required this.copy,
    required this.child,
    super.key,
  });
  final Signal<bool> expanded;
  final Widget header;
  final VoidCallback copy;
  final Widget child;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const .all(12),
      child: SignalBuilder(
        builder: (context) {
          final open = expanded.value;
          final origin = AlignmentDirectional.topEnd.resolve(
            Directionality.of(context),
          );
          return DisclosureMotion(
            open: open,
            child: child,
            builder: (context, t, details) => Column(
              crossAxisAlignment: .stretch,
              children: [
                Row(
                  children: [
                    Expanded(child: header),
                    iconButton(
                      size: 34,
                      iconSize: 22,
                      tooltip: tr('pages.setting.pages.logs.tooltip_63d90d97'),
                      onPressed: copy,
                      icon: const Icon(Icons.copy_outlined, size: 16),
                    ),
                    Semantics(
                      expanded: open,
                      child: iconButton(
                        size: 34,
                        iconSize: 22,
                        tooltip: open
                            ? tr('pages.setting.pages.logs.tooltip_afd4b783')
                            : tr('pages.setting.pages.logs.tooltip_00bd3960'),
                        icon: Transform.rotate(
                          angle: pi * t,
                          child: const Icon(Icons.expand_more),
                        ),
                        onPressed: expanded.invert,
                      ),
                    ),
                  ],
                ),
                MorphBody(
                  open: open,
                  progress: t,
                  origin: origin,
                  child: details!,
                ),
              ],
            ),
          );
        },
      ),
    ),
  );
}
