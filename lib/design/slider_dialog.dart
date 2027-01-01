import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/route_result.dart';
import 'package:pilinarafuture/domain/numbers.dart';
import 'package:pilinarafuture/i18n/strings.dart';

/// Construction keeps dialog results typed. A single value and a pair use
/// identical rounding, validation, semantics and the same cancel behavior.
class SliderDialog extends StatelessWidget {
  const SliderDialog({
    super.key,
    required this.title,
    required this.value,
    required this.min,
    required this.max,
    this.divisions,
    this.precise = 1,
    this.suffix = '',
  });
  final Widget title;
  final double value, min, max;
  final int? divisions;
  final int precise;
  final String suffix;
  @override
  Widget build(BuildContext context) => _SliderEditor<double>(
    title: title,
    fields: [(label: null, value: value)],
    scale: _Scale(min, max, divisions, precise, suffix),
    result: (values) => values.single,
  );
}

class DualSliderDialog extends StatelessWidget {
  const DualSliderDialog({
    super.key,
    required this.title,
    required this.value1,
    required this.value2,
    required this.description1,
    required this.description2,
    required this.min,
    required this.max,
    this.divisions,
    this.precise = 1,
    this.suffix = '',
  });
  final Widget title, description1, description2;
  final double value1, value2, min, max;
  final int? divisions;
  final int precise;
  final String suffix;
  @override
  Widget build(BuildContext context) => _SliderEditor<(double, double)>(
    title: title,
    fields: [
      (label: description1, value: value1),
      (label: description2, value: value2),
    ],
    scale: _Scale(min, max, divisions, precise, suffix),
    result: (values) => (values.first, values.last),
  );
}

final class _Scale {
  const _Scale(this.min, this.max, this.divisions, this.digits, this.suffix);
  final double min, max;
  final int? divisions;
  final int digits;
  final String suffix;
  double normalize(double value) {
    if (!value.isFinite) return min;
    return value.clamp(min, max).toPrecision(digits).clamp(min, max);
  }

  String label(double value) =>
      '${normalize(value).toStringAsFixed(digits)}$suffix';
}

class _SliderEditor<T> extends StatefulWidget {
  const _SliderEditor({
    required this.title,
    required this.fields,
    required this.scale,
    required this.result,
  });
  final Widget title;
  final List<({Widget? label, double value})> fields;
  final _Scale scale;
  final T Function(List<double>) result;

  @override
  State<_SliderEditor<T>> createState() => _SliderEditorState<T>();
}

class _SliderEditorState<T> extends State<_SliderEditor<T>> {
  late final _values = widget.fields
      .map((field) => widget.scale.normalize(field.value))
      .toList(growable: false);

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: widget.title,
    scrollable: true,
    contentPadding: const EdgeInsets.fromLTRB(8, 16, 8, 8),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final (index, field) in widget.fields.indexed)
          StatefulBuilder(
            builder: (context, redraw) {
              final scale = widget.scale;
              final value = _values[index];
              final description = field.label;
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    child: Row(
                      children: [
                        if (description != null)
                          Expanded(child: description)
                        else
                          const Spacer(),
                        Flexible(
                          child: ExcludeSemantics(
                            child: Text(
                              scale.label(value),
                              textAlign: TextAlign.end,
                              style: TextStyle(
                                color: ColorScheme.of(context).primary,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Slider(
                    showValueIndicator: ShowValueIndicator.onDrag,
                    value: value,
                    min: scale.min,
                    max: scale.max,
                    divisions: scale.divisions,
                    label: scale.label(value),
                    semanticFormatterCallback: scale.label,
                    onChanged: (next) {
                      final normalized = scale.normalize(next);
                      if (normalized != _values[index]) {
                        redraw(() => _values[index] = normalized);
                      }
                    },
                  ),
                ],
              );
            },
          ),
      ],
    ),
    actions: [
      TextButton(
        onPressed: () => dismissRoute(context),
        child: Text(
          tr('pages.setting.widgets.slider_dialog.text_2cd0f3be'),
          style: TextStyle(color: ColorScheme.of(context).outline),
        ),
      ),
      TextButton(
        onPressed: () => finishRoute(context, widget.result(_values)),
        child: Text(tr('pages.setting.widgets.slider_dialog.text_fac2a67a')),
      ),
    ],
  );
}
