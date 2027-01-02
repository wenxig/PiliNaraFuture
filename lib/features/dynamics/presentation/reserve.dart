import 'package:flutter/services.dart' show LengthLimitingTextInputFormatter;
import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/common/widgets/scaffold/simple_scaffold.dart';
import 'package:pilinarafuture/design/menu/popup.dart';
import 'package:pilinarafuture/design/press_target.dart';
import 'package:pilinarafuture/features/dynamics/presentation/editors.dart';
import 'package:pilinarafuture/features/dynamics/presentation/scheduled_form.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models_new/dynamic/dyn_reserve_info/data.dart';
import 'package:pilinarafuture/utils/date_utils.dart';

class CreateReservePage extends StatefulWidget {
  const CreateReservePage({super.key, this.sid});

  final int? sid;

  @override
  State<CreateReservePage> createState() => _CreateReservePageState();
}

class _CreateReservePageState
    extends
        ScheduledFormState<
          CreateReservePage,
          ReserveInfoData,
          ReservationEditor
        > {
  @override
  ReservationEditor createEditor() => ReservationEditor(widget.sid);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final padding = MediaQuery.viewPaddingOf(context);
    final divider = [
      const SizedBox(height: 10),
      Divider(
        height: 1,
        color: theme.colorScheme.outline.withValues(alpha: 0.1),
      ),
      const SizedBox(height: 10),
    ];
    return SimpleScaffold(
      appBar: AppBar(
        title: Text(tr('pages.dynamics_create_reserve.view.text_d480f1b5')),
      ),
      body: formBody(
        ListView(
          padding: EdgeInsets.only(
            top: 16,
            left: padding.left + 16,
            right: padding.right + 16,
            bottom: padding.bottom + 100,
          ),
          children: [
            Row(
              spacing: 12,
              children: [
                SizedBox(
                  width: 65,
                  child: Text(
                    tr('pages.dynamics_create_reserve.view.text_ba40014f'),
                    style: leadingStyle,
                  ),
                ),
                SignalBuilder(
                  builder: (_) => StaticPopupMenuButton(
                    requestFocus: false,
                    initialValue: editor.subType.value,
                    onSelected: editor.subType.set,
                    itemBuilder: (context) {
                      return [
                        PopupMenuItem(
                          value: 0,
                          child: Text(
                            tr(
                              'pages.dynamics_create_reserve.view.text_8cb0f252',
                            ),
                          ),
                        ),
                        PopupMenuItem(
                          value: 1,
                          child: Text(
                            tr(
                              'pages.dynamics_create_reserve.view.text_be949567',
                            ),
                          ),
                        ),
                      ];
                    },
                    child: Text(
                      editor.subType.value == 0
                          ? tr(
                              'pages.dynamics_create_reserve.view.text_8cb0f252',
                            )
                          : tr(
                              'pages.dynamics_create_reserve.view.text_be949567',
                            ),
                    ),
                  ),
                ),
              ],
            ),
            ...divider,
            Row(
              spacing: 12,
              children: [
                SizedBox(
                  width: 65,
                  child: Text(
                    tr('pages.dynamics_create_reserve.view.text_8b6ff498'),
                    style: leadingStyle,
                  ),
                ),
                Expanded(
                  child: PressTarget(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => pickDate(
                      tr(
                        'pages.dynamics_create_reserve.view.showtoast_96571f59',
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: SignalBuilder(
                        builder: (_) => Text(
                          DateFormatUtils.longFormatD.format(
                            editor.date.value,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            ...divider,
            SignalBuilder(
              builder: (_) => field(
                theme,
                key: ValueKey(editor.revision.value),
                initialValue: editor.title.value,
                onChanged: editor.title.set,
                desc: tr('dynamics.reservation.title'),
                hintText: tr(
                  'pages.dynamics_create_reserve.view.hinttext_952c6cd8',
                ),
                inputFormatters: [LengthLimitingTextInputFormatter(14)],
              ),
            ),
            ...divider,
            const SizedBox(height: 25),
            SignalBuilder(
              builder: (_) {
                return FilledButton.tonal(
                  onPressed: editor.canSubmit ? submit : null,
                  child: Text(
                    tr('pages.dynamics_create_reserve.view.text_97b1205d'),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
