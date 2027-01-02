import 'dart:math' show min;

import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/design/motion/modal.dart';
import 'package:pilinarafuture/design/motion/size.dart';
import 'package:pilinarafuture/design/motion/tokens.dart';
import 'package:pilinarafuture/design/route_result.dart';
import 'package:pilinarafuture/features/people/application/reminder.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/utils/num_utils.dart';

class SpaceRemindersButton extends StatelessWidget {
  const SpaceRemindersButton({
    super.key,
    required this.items,
    required this.openDynamic,
  });
  final List<SpaceReminder> items;
  final ValueChanged<String> openDynamic;

  @override
  Widget build(BuildContext context) {
    final colors = ColorScheme.of(context);
    return IconButton(
      tooltip: tr('pages.member.view.tooltip_352cdc80'),
      onPressed: () => showAppSheet<void>(
        context: context,
        useSafeArea: true,
        isScrollControlled: true,
        constraints: BoxConstraints(
          maxWidth: min(640, MediaQuery.sizeOf(context).shortestSide),
          maxHeight: MediaQuery.sizeOf(context).height * .9,
        ),
        builder: (_) => _Sheet(items, openDynamic),
      ),
      icon: Badge.count(
        count: items.length,
        textColor: colors.onSurfaceVariant,
        backgroundColor: colors.surface,
        child: const Icon(Icons.notifications_none),
      ),
    );
  }
}

class _Sheet extends StatelessWidget {
  const _Sheet(this.items, this.openDynamic);
  final List<SpaceReminder> items;
  final ValueChanged<String> openDynamic;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Semantics(
            button: true,
            label: MaterialLocalizations.of(context).closeButtonLabel,
            child: InkWell(
              onTap: () => dismissRoute(context),
              child: const SizedBox(
                height: 40,
                child: Center(child: _Handle()),
              ),
            ),
          ),
          Flexible(
            child: ListView.builder(
              shrinkWrap: true,
              padding: const EdgeInsets.only(bottom: 24),
              itemCount: items.length,
              itemBuilder: (_, index) =>
                  _ReminderTile(items[index], openDynamic),
            ),
          ),
        ],
      ),
    );
  }
}

class _Handle extends StatelessWidget {
  const _Handle();
  @override
  Widget build(BuildContext context) => Container(
    width: 32,
    height: 4,
    decoration: BoxDecoration(
      color: ColorScheme.of(context).outline,
      borderRadius: BorderRadius.circular(2),
    ),
  );
}

class _ReminderTile extends StatelessWidget {
  const _ReminderTile(this.item, this.openDynamic);
  final ValueChanged<String> openDynamic;
  final SpaceReminder item;

  @override
  Widget build(BuildContext context) {
    final card = item.card;
    final colors = ColorScheme.of(context);
    final text = Theme.of(context).textTheme;
    final reduced = MediaQuery.disableAnimationsOf(context);
    final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: LayoutBuilder(
        builder: (context, bounds) {
          final stacked = bounds.maxWidth < 300 * scale;
          final details = Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(card.name ?? '', style: text.bodyMedium),
              SignalBuilder(
                builder: (_) => Text(
                  tr('pages.member.view.text_6335ceca', [
                    card.descText1 == null ? '' : '${card.descText1}  ',
                    NumUtils.numFormat(item.status.value.total),
                  ]),
                  style: text.bodySmall?.copyWith(color: colors.outline),
                ),
              ),
              if (card.lotteryPrizeInfo case final lottery?)
                InkWell(
                  onTap: lottery.jumpUrl?.isNotEmpty == true
                      ? () => nav.open<void>(
                          RouteId.webview,
                          parameters: {'url': lottery.jumpUrl!},
                        )
                      : null,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Text.rich(
                      TextSpan(
                        children: [
                          WidgetSpan(
                            alignment: PlaceholderAlignment.middle,
                            child: Icon(
                              Icons.card_giftcard,
                              size: 15,
                              color: colors.primary,
                            ),
                          ),
                          TextSpan(text: ' ${lottery.text ?? ''}'),
                        ],
                      ),
                      style: text.bodySmall?.copyWith(color: colors.primary),
                    ),
                  ),
                ),
            ],
          );
          final actions = Wrap(
            alignment: WrapAlignment.end,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            children: [
              if (card.dynamicId case final id? when id.isNotEmpty)
                IconButton(
                  tooltip: tr('pages.member.view.tooltip_78435fb4'),
                  icon: const Icon(Icons.open_in_browser, size: 20),
                  onPressed: () => openDynamic(id),
                ),
              SignalBuilder(
                builder: (context) {
                  final state = item.status.value;
                  final label = Text(
                    tr(
                      state.booked ? 'people.reminderOn' : 'people.reminderOff',
                    ),
                    key: ValueKey(state.booked),
                  );
                  return FilledButton.tonal(
                    onPressed: state.pending || card.sid == null
                        ? null
                        : () async {
                            final result = await item.toggle();
                            if (context.mounted && !result.isSuccess) {
                              result.toast();
                            }
                          },
                    style: FilledButton.styleFrom(
                      backgroundColor: state.booked
                          ? colors.onInverseSurface
                          : null,
                      foregroundColor: state.booked ? colors.outline : null,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      minimumSize: const Size(68, 40),
                      shape: const RoundedRectangleBorder(
                        borderRadius: BorderRadius.all(Radius.circular(6)),
                      ),
                    ),
                    child: reduced
                        ? label
                        : MotionSize(
                            duration: AppMotion.feedback,
                            curve: AppMotion.out,
                            child: AnimatedSwitcher(
                              duration: AppMotion.press,
                              child: label,
                            ),
                          ),
                  );
                },
              ),
            ],
          );
          if (stacked) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [details, actions],
            );
          }
          return Row(
            children: [
              Expanded(child: details),
              const SizedBox(width: 8),
              actions,
            ],
          );
        },
      ),
    );
  }
}
