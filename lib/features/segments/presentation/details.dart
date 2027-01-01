import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_design_icons_flutter/material_design_icons_flutter.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/widgets/dialog/simple_dialog_option.dart';
import 'package:pilinarafuture/design/motion/modal.dart';
import 'package:pilinarafuture/design/route_result.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/domain/media_range.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/common/sponsor_block/segment_model.dart';
import 'package:pilinarafuture/models/common/sponsor_block/segment_type.dart';
import 'package:pilinarafuture/models/common/sponsor_block/skip_type.dart';

typedef SegmentVote = Future<LoadingState<void>> Function({
  required String uuid,
  int? type,
  String? category,
});
typedef _Selection = ({SegmentModel item, bool jump});

enum _Vote {
  up('pages.sponsor_block.block_mixin.text_927eae6c'),
  down('pages.sponsor_block.block_mixin.text_d5f9f38f'),
  category('pages.sponsor_block.block_mixin.text_8db0d974');

  const _Vote(this.label);
  final String label;
}

/// Each dialog returns one decision to the presenting route. Dismissing an
/// intermediate dialog never launches the next one or sends a vote.
Future<void> showSegmentDetails(
  BuildContext context, {
  required List<SegmentModel> items,
  required bool canVote,
  required bool Function(SegmentModel item) active,
  required Color Function(SegmentType type) color,
  required void Function(SegmentModel item) jump,
  required SegmentVote vote,
}) async {
  Widget title(SegmentType type, String label) => Text.rich(
    TextSpan(
      style: const TextStyle(fontSize: 14, height: 1),
      children: [
        WidgetSpan(
          alignment: PlaceholderAlignment.middle,
          child: Container(
            height: 10,
            width: 10,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color(type),
            ),
          ),
        ),
        TextSpan(text: ' $label'),
      ],
    ),
  );
  Future<T?> ask<T>(List<Widget> Function(BuildContext dialog) options) =>
      showAppDialog<T>(
        context: context,
        builder: (dialog) => SimpleDialog(
          clipBehavior: Clip.hardEdge,
          contentPadding: const EdgeInsets.symmetric(vertical: 10),
          children: options(dialog),
        ),
      );

  final selected = await ask<_Selection>(
    (dialog) => [
      for (final item in items)
        ListTile(
          dense: true,
          contentPadding: const EdgeInsets.only(left: 16, right: 8),
          onTap: () => finishRoute(dialog, (item: item, jump: false)),
          title: title(item.segmentType, item.displayTitle),
          subtitle: Text(
            tr('pages.sponsor_block.block_mixin.text_d884d6af', [
              MediaBounds.label(item.segment.$1 / 1000),
              MediaBounds.label(item.segment.$2 / 1000),
            ]),
            style: const TextStyle(fontSize: 13),
          ),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(item.skipType.label, style: const TextStyle(fontSize: 13)),
              if (item.segment.$2 != 0)
                SizedBox.square(
                  dimension: 36,
                  child: IconButton(
                    tooltip: item.skipType == SkipType.showOnly
                        ? tr('pages.sponsor_block.block_mixin.tooltip_417c9fb4')
                        : tr(
                            'pages.sponsor_block.block_mixin.tooltip_151e0f46',
                          ),
                    style: IconButton.styleFrom(
                      padding: EdgeInsets.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    icon: Icon(
                      item.skipType == SkipType.showOnly
                          ? Icons.my_location
                          : MdiIcons.debugStepOver,
                      size: 18,
                      color: ColorScheme.of(dialog).onSurface
                          .withValues(alpha: .7),
                    ),
                    onPressed: () =>
                        finishRoute(dialog, (item: item, jump: true)),
                  ),
                )
              else
                const SizedBox(width: 10),
            ],
          ),
        ),
    ],
  );
  if (selected == null || !context.mounted || !active(selected.item)) return;
  final item = selected.item;
  if (selected.jump) {
    jump(item);
    return;
  }
  if (!canVote) return;
  final action = await ask<_Vote>(
    (dialog) => [
      for (final action in _Vote.values)
        DialogOption(
          onPressed: () => finishRoute(dialog, action),
          child: Text(tr(action.label), style: const TextStyle(fontSize: 14)),
        ),
    ],
  );
  if (action == null || !context.mounted || !active(item)) return;
  if (action == _Vote.category) {
    final category = await ask<String>((dialog) {
      Widget choice(SegmentType type, String name, String label) => ListTile(
        dense: true,
        onTap: () => finishRoute(dialog, name),
        title: title(type, label),
      );
      return [
        for (final type in SegmentType.values)
          if (type.isGroup)
            for (final sub in type.subCategories)
              choice(type, sub.name, sub.title)
          else
            choice(type, type.name, type.title),
      ];
    });
    if (category == null || !context.mounted || !active(item)) return;
    final result = await vote(uuid: item.uuid, category: category);
    if (!context.mounted || !active(item)) return;
    SmartDialog.showToast(
      tr('pages.sponsor_block.block_mixin.showtoast_3a891966', [
        result.isSuccess
            ? tr('pages.sponsor_block.block_mixin.argument_053461ce')
            : tr('pages.sponsor_block.block_mixin.argument_ad0fce57', [result]),
      ]),
    );
    return;
  }
  final result = await vote(uuid: item.uuid, type: action == _Vote.up ? 1 : 0);
  if (!context.mounted || !active(item)) return;
  SmartDialog.showToast(
    result.isSuccess
        ? tr('pages.sponsor_block.block_mixin.showtoast_f43caa55')
        : tr('pages.sponsor_block.block_mixin.showtoast_b10b5596', [result]),
  );
}
