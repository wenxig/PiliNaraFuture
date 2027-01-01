import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/design/motion/modal.dart';
import 'package:pilinarafuture/design/motion/size.dart';
import 'package:pilinarafuture/design/route_result.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/settings/tab_spring.dart';

Future<void> showSpringDialog(BuildContext context) async {
  final edit = await showAppDialog<Change>(
    context: context,
    builder: (_) => TabSpringDialog(initial: prefs.tabSpring),
  );
  if (edit == null) return;
  final saved = await saveLocalChange(() => prefs.write(edit));
  if (!saved || !context.mounted) return;
  SmartDialog.showToast(
    edit.value == null
        ? tr('pages.setting.models.style_settings.showtoast_245040c5')
        : tr('pages.setting.models.style_settings.showtoast_c48405ac'),
  );
}

class TabSpringDialog extends StatefulWidget {
  const TabSpringDialog({super.key, required this.initial});
  final SpringDescription initial;
  @override
  State<TabSpringDialog> createState() => _TabSpringDialogState();
}

class _TabSpringDialogState extends State<TabSpringDialog> {
  bool _physical = true;
  bool _error = false;
  late double _mass = widget.initial.mass;
  late List<String> _text = TabSpring.encode(widget.initial)
      .map((e) => e.toString())
      .toList();

  SpringDescription? _parse() {
    final values = _text
        .map(
          (s) => double.tryParse(s.trim().replaceAll(',', '.')) ?? double.nan,
        )
        .toList(growable: false);
    final spring = _physical
        ? TabSpring.physical(values[0], values[1], values[2])
        : TabSpring.timing(values[0], values[1], mass: _mass);
    if (spring == null) setState(() => _error = true);
    return spring;
  }

  void _units() {
    final spring = _parse();
    if (spring == null) return;
    setState(() {
      _mass = spring.mass;
      _physical = !_physical;
      _error = false;
      _text =
          (_physical
                  ? TabSpring.encode(spring)
                  : [TabSpring.seconds(spring), spring.bounce])
              .map((x) => x.toString())
              .toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    final labels = _physical
        ? [
            tr('pages.setting.models.style_settings.labeltext_4084a32b'),
            tr('pages.setting.models.style_settings.labeltext_019deb15'),
            tr('pages.setting.models.style_settings.labeltext_fc738e51'),
          ]
        : [
            tr('pages.setting.models.style_settings.labeltext_caa79af4'),
            tr('pages.setting.models.style_settings.labeltext_4d6723e5'),
          ];
    return AlertDialog(
      scrollable: true,
      title: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(tr('pages.setting.models.style_settings.text_2a2a466d')),
          TextButton(
            onPressed: _units,
            child: Text(
              _physical
                  ? tr('pages.setting.models.style_settings.text_3230df7f')
                  : tr('pages.setting.models.style_settings.text_ea1c89e4'),
            ),
          ),
        ],
      ),
      content: MotionSize(
        alignment: Alignment.topCenter,
        child: Column(
          key: ValueKey(_physical),
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final (index, label) in labels.indexed)
              TextFormField(
                autofocus: index == 0,
                initialValue: _text[index],
                keyboardType: TextInputType.numberWithOptions(
                  signed: !_physical && index == 1,
                  decimal: true,
                ),
                onChanged: (value) {
                  _text[index] = value;
                  if (_error) setState(() => _error = false);
                },
                decoration: InputDecoration(
                  labelText: label,
                  suffixText: !_physical && index == 0
                      ? tr(
                          'pages.setting.models.style_settings.suffixtext_043a7187',
                        )
                      : null,
                ),
              ),
            if (_error)
              Semantics(
                liveRegion: true,
                child: Text(
                  tr(
                    _physical
                        ? 'spring.invalidPhysical'
                        : 'spring.invalidTiming',
                  ),
                  style: TextStyle(color: ColorScheme.of(context).error),
                ),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => finishRoute(context, K.springDescription.clear),
          child: Text(tr('pages.setting.models.style_settings.text_cb5d682b')),
        ),
        TextButton(
          onPressed: () => dismissRoute(context),
          child: Text(
            tr('pages.setting.models.style_settings.text_2cd0f3be'),
            style: TextStyle(color: ColorScheme.of(context).outline),
          ),
        ),
        TextButton(
          onPressed: () {
            final spring = _parse();
            if (spring != null) {
              finishRoute(
                context,
                K.springDescription.to(TabSpring.encode(spring)),
              );
            }
          },
          child: Text(tr('pages.setting.models.style_settings.text_fac2a67a')),
        ),
      ],
    );
  }
}
