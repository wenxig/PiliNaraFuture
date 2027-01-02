import 'package:flutter/services.dart'
    show
        TextInputFormatter,
        LengthLimitingTextInputFormatter,
        FilteringTextInputFormatter;
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/route_result.dart';
import 'package:pilinarafuture/domain/rgb.dart';
import 'package:pilinarafuture/i18n/strings.dart';

class SlideColorPicker extends StatefulWidget {
  const SlideColorPicker({
    super.key,
    required this.color,
    required this.onChanged,
    this.showResetBtn = false,
  });

  final Color color;
  final ValueChanged<Color?> onChanged;
  final bool showResetBtn;

  @override
  State<SlideColorPicker> createState() => _SlideColorPickerState();
}

class _SlideColorPickerState extends State<SlideColorPicker> {
  late Rgb24 _rgb;
  bool _complete = true;
  static final _formatters = [
    FilteringTextInputFormatter.allow(RegExp('[0-9a-fA-F]')),
    LengthLimitingTextInputFormatter(6),
    TextInputFormatter.withFunction(
      (old, next) => next.composing.isCollapsed
          ? next.copyWith(text: next.text.toUpperCase())
          : next,
    ),
  ];
  late final TextEditingController _textController;

  @override
  void initState() {
    super.initState();
    _rgb = Rgb24.fromArgb(widget.color.toARGB32());
    _textController = TextEditingController(text: _convert);
  }

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  String get _convert => _rgb.hex.toUpperCase();
  void _edit(String text) {
    final color = Rgb24.tryParse(text);
    if (color == null && !_complete) return;
    setState(() {
      _complete = color != null;
      if (color != null) _rgb = color;
    });
  }

  void _adjust(ColorChannel channel, double next) {
    final value = next.round();
    if (_complete && _rgb[channel] == value) return;
    setState(() {
      _rgb = _rgb.withChannel(channel, value);
      _complete = true;
      _textController.value = TextEditingValue(
        text: _convert,
        selection: const TextSelection.collapsed(offset: 6),
      );
    });
  }

  Widget _slider(ColorChannel channel) {
    final title = channel.label;
    final value = _rgb[channel];
    return Row(
      children: [
        const SizedBox(width: 16),
        SizedBox(
          width: MediaQuery.textScalerOf(context).scale(16),
          child: Text(title),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: SliderTheme(
            data: SliderTheme.of(context).copyWith(
              trackHeight: 10,
              thumbSize: const WidgetStatePropertyAll(Size(4, 25)),
            ),
            child: Slider(
              padding: EdgeInsets.zero,
              min: 0,
              max: 255,
              divisions: 255,
              value: value.toDouble(),
              label: value.toString(),
              semanticFormatterCallback: (v) => '$title ${v.round()}',
              onChanged: (next) => _adjust(channel, next),
            ),
          ),
        ),
        const SizedBox(width: 12),
        SizedBox(
          width: MediaQuery.textScalerOf(context).scale(25) + 16,
          child: Text(value.toString(), textAlign: TextAlign.start),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(height: 100, color: Color(_rgb.argb)),
          const SizedBox(height: 10),
          Padding(
            padding: const .symmetric(horizontal: 16),
            child: IntrinsicWidth(
              child: TextField(
                inputFormatters: _formatters,
                controller: _textController,
                autocorrect: false,
                enableSuggestions: false,
                decoration: InputDecoration(
                  isDense: true,
                  prefixText: '#',
                  contentPadding: EdgeInsets.zero,
                  hintText: 'RRGGBB',
                  errorText: _complete ? null : tr('color.incomplete'),
                ),
                onChanged: _edit,
              ),
            ),
          ),
          for (final channel in ColorChannel.values) _slider(channel),
          Padding(
            padding: const .symmetric(horizontal: 16),
            child: OverflowBar(
              alignment: MainAxisAlignment.end,
              children: [
                if (widget.showResetBtn) ...[
                  TextButton(
                    onPressed: () {
                      if (dismissRoute(context)) widget.onChanged(null);
                    },
                    child: Text(
                      tr('pages.setting.slide_color_picker.text_cb5d682b'),
                    ),
                  ),
                ],
                TextButton(
                  onPressed: () => dismissRoute(context),
                  child: Text(
                    tr('pages.setting.slide_color_picker.text_2cd0f3be'),
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.outline,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: !_complete
                      ? null
                      : () {
                          if (dismissRoute(context)) {
                            widget.onChanged(Color(_rgb.argb));
                          }
                        },
                  child: Text(
                    tr('pages.setting.slide_color_picker.text_fac2a67a'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
