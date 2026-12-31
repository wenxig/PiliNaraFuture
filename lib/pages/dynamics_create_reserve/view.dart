import 'package:flutter/services.dart'
    show TextInputFormatter, LengthLimitingTextInputFormatter;
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart' hide showTimePicker;
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/common/widgets/flutter/popup_menu.dart';
import 'package:pilinarafuture/common/widgets/scaffold/simple_scaffold.dart';
import 'package:pilinarafuture/common/widgets/time_picker.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/pages/dynamics_create_reserve/controller.dart';
import 'package:pilinarafuture/utils/date_utils.dart';
import 'package:pilinarafuture/utils/utils.dart';

class CreateReservePage extends StatefulWidget {
  const CreateReservePage({super.key, this.sid});

  final int? sid;

  @override
  State<CreateReservePage> createState() => _CreateReservePageState();
}

class _CreateReservePageState extends State<CreateReservePage> {
  late final CreateReserveController _controller;
  late TextStyle _leadingStyle;

  @override
  void initState() {
    super.initState();
    _controller = Get.put(
      CreateReserveController(widget.sid),
      tag: Utils.generateRandomString(6),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    _leadingStyle = TextStyle(
      fontSize: 15,
      color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.9),
    );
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
      body: ListView(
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
                  style: _leadingStyle,
                ),
              ),
              SignalBuilder(
                builder: (_) => StaticPopupMenuButton(
                  requestFocus: false,
                  initialValue: _controller.subType.value,
                  onSelected: _controller.subType.set,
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
                    _controller.subType.value == 0
                        ? tr('pages.dynamics_create_reserve.view.text_8cb0f252')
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
                  style: _leadingStyle,
                ),
              ),
              Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () async {
                    FocusManager.instance.primaryFocus?.unfocus();
                    DateTime? newDate = await showDatePicker(
                      context: context,
                      initialDate: _controller.date.value,
                      firstDate: _controller.now,
                      lastDate: _controller.end,
                    );
                    if (newDate != null && context.mounted) {
                      TimeOfDay? newTime = await showTimePicker(
                        context: context,
                        initialTime: TimeOfDay.fromDateTime(
                          _controller.date.value,
                        ),
                      );
                      if (newTime != null) {
                        final newEndtime = DateTime(
                          newDate.year,
                          newDate.month,
                          newDate.day,
                          newTime.hour,
                          newTime.minute,
                        );
                        if (newEndtime.difference(DateTime.now()) >=
                            const Duration(minutes: 5)) {
                          _controller.date.value = newEndtime;
                        } else {
                          SmartDialog.showToast(
                            tr(
                              'pages.dynamics_create_reserve.view.showtoast_96571f59',
                            ),
                          );
                        }
                      }
                    }
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: SignalBuilder(
                      builder: (_) => Text(
                        DateFormatUtils.longFormatD.format(
                          _controller.date.value,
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
            builder: (_) => _buildInput(
              theme,
              key: ValueKey(_controller.key),
              initialValue: _controller.title.value,
              onChanged: (value) => _controller
                ..title.value = value
                ..updateCanCreate(),
              desc: '标题',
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
                onPressed: _controller.canCreate.value
                    ? _controller.onCreate
                    : null,
                child: Text(
                  tr('pages.dynamics_create_reserve.view.text_97b1205d'),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildInput(
    ThemeData theme, {
    Key? key,
    String? initialValue,
    required ValueChanged<String> onChanged,
    required String desc,
    String? hintText,
    List<TextInputFormatter>? inputFormatters,
  }) {
    return Row(
      spacing: 12,
      children: [
        SizedBox(width: 65, child: Text(desc, style: _leadingStyle)),
        Expanded(
          child: TextFormField(
            key: key,
            initialValue: initialValue,
            onChanged: onChanged,
            decoration: InputDecoration(
              isDense: true,
              border: InputBorder.none,
              contentPadding: EdgeInsets.zero,
              hintText: hintText ?? desc,
              hintStyle: TextStyle(
                fontSize: 15,
                color: theme.colorScheme.outline.withValues(alpha: 0.7),
              ),
            ),
            inputFormatters: inputFormatters,
          ),
        ),
      ],
    );
  }
}
