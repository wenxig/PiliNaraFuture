import 'package:material_design_icons_flutter/material_design_icons_flutter.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/color_picker.dart';
import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/design/menu/popup.dart';
import 'package:pilinarafuture/design/motion/modal.dart';
import 'package:pilinarafuture/design/motion/size.dart';
import 'package:pilinarafuture/design/motion/tokens.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/common/sponsor_block/skip_type.dart';
import 'package:pilinarafuture/settings/segments.dart';
import 'package:pilinarafuture/settings/settings.dart';

class SegmentRuleTile extends StatelessWidget {
  const SegmentRuleTile({super.key, required this.rule});
  final SegmentRule rule;

  Widget _label(BuildContext context) => Text.rich(
    TextSpan(
      children: [
        WidgetSpan(
          alignment: PlaceholderAlignment.middle,
          child: AnimatedContainer(
            duration: AppMotion.duration(context, AppMotion.feedback),
            width: 10,
            height: 10,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: rule.color,
            ),
          ),
        ),
        TextSpan(text: ' ${rule.type.title}'),
      ],
    ),
    style: const TextStyle(fontSize: 14),
  );

  void _editColor(BuildContext context) {
    showAppDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        clipBehavior: Clip.hardEdge,
        contentPadding: const EdgeInsets.symmetric(vertical: 16),
        title: Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              tr('pages.sponsor_block.view.text_c5d0588a'),
              style: const TextStyle(fontSize: 15),
            ),
            _label(context),
          ],
        ),
        content: SlideColorPicker(
          color: rule.color,
          showResetBtn: true,
          onChanged: (color) =>
              saveLocalChange(() => prefs.setSegmentColor(rule.type, color)),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final (:type, :skip, color: _) = rule;
    final disabled = skip == SkipType.disable;
    final colors = ColorScheme.of(context);
    final accent = disabled
        ? colors.outline.withValues(alpha: .7)
        : colors.secondary;
    return ListTile(
      dense: true,
      onTap: disabled ? null : () => _editColor(context),
      textColor: disabled ? Theme.of(context).disabledColor : null,
      title: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 8,
        children: [
          _label(context),
          StaticPopupMenuButton<SkipType>(
            initialValue: skip,
            onSelected: (value) {
              if (context.mounted && value != skip) {
                saveLocalChange(() => prefs.setSegmentMode(type, value));
              }
            },
            itemBuilder: (_) => [
              for (final value
                  in type.isFullVideoOnly
                      ? const [SkipType.showOnly, SkipType.disable]
                      : SkipType.values)
                PopupMenuItem(value: value, child: Text(value.label)),
            ],
            child: Padding(
              padding: const .symmetric(vertical: 8),
              child: MotionSize(
                alignment: .centerRight,
                child: Text.rich(
                  TextSpan(
                    text: skip.label,
                    children: [
                      WidgetSpan(
                        alignment: .middle,
                        child: Icon(
                          MdiIcons.unfoldMoreHorizontal,
                          size: 14,
                          color: accent,
                        ),
                      ),
                    ],
                  ),
                  style: TextStyle(fontSize: 14, color: accent),
                ),
              ),
            ),
          ),
        ],
      ),
      subtitle: Text(
        type.description,
        style: TextStyle(fontSize: 12, color: disabled ? null : colors.outline),
      ),
    );
  }
}
