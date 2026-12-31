import 'package:flutter/services.dart' show TextInputFormatter;
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart' hide showTimePicker;
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/common/widgets/time_picker.dart';
import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/dynamics/presentation/editors.dart';
import 'package:pilinarafuture/runtime/view_model.dart';

abstract class ScheduledFormState<
  W extends StatefulWidget,
  D,
  E extends ScheduledEditor<D>
>
    extends State<W>
    with ModelOwner<W> {
  late final E editor;
  E createEditor();

  @override
  void initState() {
    super.initState();
    editor = own(createEditor());
    _load();
  }

  Future<void> _load() async {
    final error = await editor.load();
    if (error != null && mounted) await onLoadFailure(error);
  }

  Future<void> onLoadFailure(Failure error) => error.toast();

  Future<void> submit() async {
    FocusManager.instance.primaryFocus?.unfocus();
    final result = await editor.submit();
    if (!mounted || result == null) return;
    if (result case Success(:final response)) {
      if (ModalRoute.isCurrentOf(context) == true) {
        Navigator.of(context).pop(response);
      }
    } else {
      result.toast();
    }
  }

  Future<void> pickDate(String tooEarly) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final old = editor.date.peek();
    final lower = editor.now;
    final upper = editor.end;
    final date = await showDatePicker(
      context: context,
      initialDate: old.isBefore(lower)
          ? lower
          : old.isAfter(upper)
          ? upper
          : old,
      firstDate: lower,
      lastDate: upper,
    );
    if (!mounted || date == null) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(old),
    );
    if (!mounted || time == null) return;
    final selected = DateTime(
      date.year,
      date.month,
      date.day,
      time.hour,
      time.minute,
    );
    if (selected.difference(DateTime.now()) >= const Duration(minutes: 5)) {
      editor.date.value = selected;
    } else {
      SmartDialog.showToast(tooEarly);
    }
  }

  Widget formBody(Widget child) => SignalBuilder(
    builder: (_) => AbsorbPointer(absorbing: editor.busy.value, child: child),
  );

  TextStyle get leadingStyle => TextStyle(
    fontSize: 15,
    color: ColorScheme.of(context).onSurfaceVariant.withValues(alpha: 0.9),
  );

  Widget field(
    ThemeData theme, {
    Key? key,
    String? initialValue,
    required ValueChanged<String> onChanged,
    required String desc,
    String? hintText,
    List<TextInputFormatter>? inputFormatters,
    List<Widget> trailing = const [],
  }) => Row(
    key: key,
    spacing: 12,
    children: [
      SizedBox(width: 65, child: Text(desc, style: leadingStyle)),
      Expanded(
        child: TextFormField(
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
      ...trailing,
    ],
  );
}
