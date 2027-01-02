import 'package:flutter/services.dart' show FilteringTextInputFormatter;
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/icon_button.dart';
import 'package:pilinarafuture/design/motion/modal.dart';
import 'package:pilinarafuture/design/route_result.dart';
import 'package:pilinarafuture/design/view_insets.dart';
import 'package:pilinarafuture/domain/media_range.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/platform/environment.dart';

class TimeRangeEditor extends StatelessWidget {
  const TimeRangeEditor({
    super.key,
    required this.value,
    required this.onChanged,
    required this.currentPosition,
    required this.duration,
    this.point = false,
  });
  final MediaRange value;
  final ValueChanged<MediaRange> onChanged;
  final double Function() currentPosition;
  final double duration;
  final bool point;

  @override
  Widget build(BuildContext context) => Wrap(
    runSpacing: 8,
    spacing: 16,
    children: [_bound(context, true), if (!point) _bound(context, false)],
  );

  Widget _bound(BuildContext context, bool first) {
    final text = MediaBounds.label(first ? value.start : value.end);
    final label = tr(
      first
          ? 'pages.video.post_panel.view.text_d2bb025a'
          : 'pages.video.post_panel.view.text_c7b24e79',
    );
    void update(double time) =>
        onChanged(value.change(first: first, time: time, point: point));
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 5,
      children: [
        Text('$label: $text'),
        iconButton(
          context: context,
          size: 26,
          tooltip: tr('pages.video.post_panel.view.tooltip_21c86745'),
          icon: const Icon(Icons.my_location),
          onPressed: () => update(currentPosition()),
        ),
        iconButton(
          context: context,
          size: 26,
          tooltip: tr(
            first
                ? 'pages.video.post_panel.view.tooltip_db961372'
                : 'pages.video.post_panel.view.tooltip_7a34f5ae',
          ),
          icon: Icon(first ? Icons.first_page : Icons.last_page),
          onPressed: () => update(first ? 0 : duration),
        ),
        iconButton(
          context: context,
          size: 26,
          tooltip: tr('pages.video.post_panel.view.tooltip_05183656'),
          icon: const Icon(Icons.edit),
          onPressed: () async {
            final raw = await _edit(context, label, text);
            if (!context.mounted || raw == null) return;
            final time = MediaBounds.parseTime(raw, duration: duration);
            if (time != null) update(time);
          },
        ),
      ],
    );
  }

  Future<String?> _edit(BuildContext context, String label, String initial) {
    var draft = initial;
    final field = Builder(
      builder: (dialog) => TextFormField(
        initialValue: initial,
        autofocus: true,
        textInputAction: TextInputAction.done,
        onChanged: (value) => draft = value,
        decoration: PlatformUtils.isMobile
            ? const InputDecoration(
                border: InputBorder.none,
                isDense: true,
                contentPadding: EdgeInsets.zero,
              )
            : null,
        onFieldSubmitted: (value) => finishRoute(dialog, value),
        inputFormatters: [
          FilteringTextInputFormatter.allow(RegExp(r'[\d:.]+')),
        ],
      ),
    );
    final cancel = tr('pages.video.post_panel.view.text_2cd0f3be');
    final save = tr('pages.video.post_panel.view.text_fac2a67a');
    if (PlatformUtils.isDesktop ||
        MediaQuery.sizeOf(context).shortestSide >= 600) {
      return showAppDialog<String>(
        context: context,
        builder: (dialog) => AlertDialog(
          title: Text('$label: ', style: const TextStyle(fontSize: 16)),
          content: field,
          contentPadding: const EdgeInsets.fromLTRB(24, 6, 24, 16),
          actions: [
            TextButton(
              onPressed: () => dismissRoute(dialog),
              child: Text(
                cancel,
                style: TextStyle(color: ColorScheme.of(dialog).outline),
              ),
            ),
            TextButton(
              onPressed: () => finishRoute(dialog, draft),
              child: Text(save),
            ),
          ],
        ),
      );
    }
    return showAppSheet<String>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      constraints: const BoxConstraints(maxWidth: 450),
      builder: (sheet) {
        final colors = ColorScheme.of(sheet);
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: ViewInsetsSafeArea(
            child: SafeArea(
              child: Row(
                spacing: 10,
                children: [
                  Flexible(child: Text('$label: ')),
                  Expanded(flex: 3, child: field),
                  iconButton(
                    size: 34,
                    iconSize: 19,
                    tooltip: cancel,
                    onPressed: () => dismissRoute(sheet),
                    iconColor: colors.outline,
                    bgColor: colors.onInverseSurface,
                    icon: const Icon(Icons.clear),
                  ),
                  iconButton(
                    size: 34,
                    iconSize: 19,
                    tooltip: save,
                    onPressed: () => finishRoute(sheet, draft),
                    iconColor: colors.onSecondaryContainer,
                    bgColor: colors.secondaryContainer,
                    icon: const Icon(Icons.check),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
