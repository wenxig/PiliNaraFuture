import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_design_icons_flutter/material_design_icons_flutter.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/widgets/radio_widget.dart';
import 'package:pilinarafuture/design/icon_button.dart';
import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/design/motion/modal.dart';
import 'package:pilinarafuture/design/motion/size.dart';
import 'package:pilinarafuture/design/route_result.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/features/people/data/directory.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/utils/extension/string_ext.dart';

typedef ReasonCheck = bool Function(int? reasonType);

bool _kReportCheck(int? reasonType) => reasonType == 0;

typedef OnReport = Future<LoadingState> Function(
  int reasonType,
  String? reasonDesc,
  bool banUid,
);

Future<void> autoWrapReportDialog(
  BuildContext context,
  Map<String, Map<int, String>> options,
  OnReport onReport, {
  ValueGetter<int>? mid,
  VoidCallback? onRemove,
  String? reportUrl,
  ReasonCheck withContent = _kReportCheck,
  ReasonCheck contentRequired = _kReportCheck,
}) {
  final actor = activeAccounts.main;
  var pending = false;
  bool canAct(BuildContext dialog) {
    if (pending || !dialog.mounted || ModalRoute.isCurrentOf(dialog) != true) {
      return false;
    }
    if (identical(actor, activeAccounts.main)) return true;
    finishRoute(dialog);
    SmartDialog.showToast(tr('report.accountChanged'));
    return false;
  }

  int? reasonType;
  String? reasonDesc;
  bool banUid = false;
  late final key = GlobalKey<FormFieldState<String>>();

  bool isWithContent = withContent(reasonType);
  bool isContentRequired = contentRequired(reasonType);

  void updateReasonType(int? value) {
    reasonType = value;
    isWithContent = withContent(reasonType);
    isContentRequired = contentRequired(reasonType);
    if (isWithContent) {
      key.currentState?.clearError();
    }
  }

  Widget title = Text(tr('common.widgets.dialog.report.text_d2433b5a'));
  if (reportUrl != null) {
    title = Row(
      mainAxisAlignment: .spaceBetween,
      children: [
        Flexible(child: title),
        iconButton(
          iconSize: 21,
          tooltip: tr('common.widgets.dialog.report.tooltip_9451f9fa'),
          onPressed: () => nav.open(
            RouteId.webview,
            parameters: {
              'url': reportUrl,
            },
          ),
          icon: const Icon(MdiIcons.web, size: 22),
        ),
      ],
    );
  }

  return showAppDialog(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, redraw) => AlertDialog(
        title: AbsorbPointer(absorbing: pending, child: title),
        titlePadding: const .only(left: 22, top: 16, right: 22),
        contentPadding: const .symmetric(vertical: 5),
        actionsPadding: const .only(left: 16, right: 16, bottom: 10),
        content: AbsorbPointer(
          absorbing: pending,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Flexible(
                child: SingleChildScrollView(
                  child: MotionSize(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const .only(left: 22, right: 22, bottom: 5),
                          child: Text(
                            tr('common.widgets.dialog.report.text_75863ecc'),
                          ),
                        ),
                        RadioGroup(
                          onChanged: (value) {
                            redraw(() => updateReasonType(value));
                          },
                          groupValue: reasonType,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: options.entries.map((entry) {
                              return WrapRadioOptionsGroup<int>(
                                groupTitle: entry.key,
                                options: entry.value,
                              );
                            }).toList(),
                          ),
                        ),
                        if (isWithContent)
                          Padding(
                            padding: const .only(left: 22, top: 5, right: 22),
                            child: TextFormField(
                              key: key,
                              minLines: 2,
                              maxLines: 4,
                              initialValue: reasonDesc,
                              autofocus: isContentRequired,
                              decoration: InputDecoration(
                                labelText: tr(
                                  'common.widgets.dialog.report.labeltext_3a9bc44b',
                                ),
                                border: const OutlineInputBorder(),
                                contentPadding: const .all(10),
                                labelStyle: const TextStyle(fontSize: 14),
                                floatingLabelStyle: const TextStyle(
                                  fontSize: 14,
                                ),
                              ),
                              onChanged: (value) => reasonDesc = value,
                              validator: (value) =>
                                  isContentRequired && value.isNullOrEmpty
                                  ? tr(
                                      'common.widgets.dialog.report.validator_55371a57',
                                    )
                                  : null,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
              if (mid != null)
                Padding(
                  padding: const EdgeInsets.only(left: 14, top: 6),
                  child: CheckBoxText(
                    text: tr('common.widgets.dialog.report.text_1b4559c0'),
                    onChanged: (value) => banUid = value,
                  ),
                ),
            ],
          ),
        ),
        actions: [
          if (mid != null)
            TextButton(
              onPressed: pending
                  ? null
                  : () async {
                      if (!canAct(context)) return;
                      final id = mid();
                      redraw(() => pending = true);
                      final saved = await saveLocalChange(
                        () => people.block(id),
                      );
                      if (saved && identical(actor, activeAccounts.main)) {
                        onRemove?.call();
                      }
                      if (!context.mounted) return;
                      if (!saved || !finishRoute(context)) {
                        redraw(() => pending = false);
                      }
                    },
              child: Text(tr('common.widgets.dialog.report.text_384a3e67')),
            ),
          TextButton(
            onPressed: () => finishRoute(context),
            child: Text(
              tr('common.widgets.dialog.report.text_2cd0f3be'),
              style: TextStyle(color: ColorScheme.of(context).outline),
            ),
          ),
          TextButton(
            onPressed: pending
                ? null
                : () async {
                    if (!canAct(context) ||
                        reasonType == null ||
                        (isContentRequired &&
                            key.currentState?.validate() != true)) {
                      return;
                    }
                    redraw(() => pending = true);
                    LoadingState result;
                    try {
                      result = await onReport(
                        reasonType!,
                        isWithContent ? reasonDesc : null,
                        banUid,
                      );
                    } catch (_) {
                      result = Failure(tr('report.failed'));
                    }
                    if (!context.mounted) return;
                    if (!identical(actor, activeAccounts.main)) {
                      finishRoute(context);
                      return;
                    }
                    if (result.isSuccess) {
                      if (finishRoute(context)) {
                        SmartDialog.showToast(
                          tr('common.widgets.dialog.report.showtoast_8927af8e'),
                        );
                      }
                    } else {
                      redraw(() => pending = false);
                      result.toast();
                    }
                  },
            child: pending
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(tr('common.widgets.dialog.report.text_fac2a67a')),
          ),
        ],
      ),
    ),
  );
}

class CheckBoxText extends StatefulWidget {
  final String text;
  final ValueChanged<bool> onChanged;
  final bool selected;

  const CheckBoxText({
    super.key,
    required this.text,
    required this.onChanged,
    this.selected = false,
  });

  @override
  State<CheckBoxText> createState() => _CheckBoxTextState();
}

class _CheckBoxTextState extends State<CheckBoxText> {
  late bool _selected;

  @override
  void initState() {
    super.initState();
    _selected = widget.selected;
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = ColorScheme.of(context);
    return InkWell(
      onTap: () {
        setState(() {
          _selected = !_selected;
          widget.onChanged(_selected);
        });
      },
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              size: 22,
              _selected
                  ? Icons.check_box_outlined
                  : Icons.check_box_outline_blank,
              color: _selected
                  ? colorScheme.primary
                  : colorScheme.onSurfaceVariant,
            ),
            Flexible(
              child: Text(
                ' ${widget.text}',
                style: TextStyle(color: _selected ? colorScheme.primary : null),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

abstract final class ReportOptions {
  // from https://s1.hdslb.com/bfs/seed/jinkela/comment-h5/static/js/605.chunks.js
  static Map<String, Map<int, String>> get commentReport => {
    tr('common.widgets.dialog.report.option_b1342c82'): {
      9: tr('common.widgets.dialog.report.option_f02d0d3f'),
      2: tr('common.widgets.dialog.report.option_c889699b'),
      10: tr('common.widgets.dialog.report.option_22bc7a7a'),
      12: tr('common.widgets.dialog.report.option_b7a94e13'),
      23: tr('common.widgets.dialog.report.option_d8ca78f1'),
    },
    tr('common.widgets.dialog.report.option_316ba59c'): {
      19: tr('common.widgets.dialog.report.option_9a4965f9'),
      22: tr('common.widgets.dialog.report.option_14746eae'),
      20: tr('common.widgets.dialog.report.option_5d3e0edb'),
    },
    tr('common.widgets.dialog.report.option_861d4f36'): {
      7: tr('common.widgets.dialog.report.option_8cb6b21c'),
      15: tr('common.widgets.dialog.report.option_657658bc'),
    },
    tr('common.widgets.dialog.report.option_4bd79438'): {
      1: tr('common.widgets.dialog.report.option_1c143427'),
      4: tr('common.widgets.dialog.report.option_91981db2'),
      5: tr('common.widgets.dialog.report.option_656bd828'),
      3: tr('common.widgets.dialog.report.option_57d8f902'),
      8: tr('common.widgets.dialog.report.option_3deab77d'),
      18: tr('common.widgets.dialog.report.option_79816e8f'),
      17: tr('common.widgets.dialog.report.option_effc6eb0'),
    },
    tr('common.widgets.dialog.report.option_d2909f16'): {
      0: tr('common.widgets.dialog.report.option_ad4bbf2e'),
    },
  };
  static bool withContentReply(int? reasonType) => reasonType != null;
  static bool contentRequiredReply(int? reasonType) =>
      reasonType == 0 || reasonType == 22;

  static Map<String, Map<int, String>> get dynamicReport => {
    '': {
      4: tr('common.widgets.dialog.report.option_1c143427'),
      8: tr('common.widgets.dialog.report.option_91981db2'),
      1: tr('common.widgets.dialog.report.option_c889699b'),
      5: tr('common.widgets.dialog.report.option_8cb6b21c'),
      3: tr('common.widgets.dialog.report.option_566d2b8b'),
      9: tr('common.widgets.dialog.report.option_9a4965f9'),
      10: tr('common.widgets.dialog.report.option_5d3e0edb'),
      12: tr('common.widgets.dialog.report.option_694378e7'),
      13: tr('common.widgets.dialog.report.option_d8ca78f1'),
      0: tr('common.widgets.dialog.report.option_ad4bbf2e'),
    },
  };

  static Map<String, Map<int, String>> get danmakuReport => {
    '': {
      1: tr('common.widgets.dialog.report.option_adbaa5bb'),
      2: tr('common.widgets.dialog.report.option_0dfe43de'),
      3: tr('common.widgets.dialog.report.option_b7a94e13'),
      4: tr('common.widgets.dialog.report.option_8cb6b21c'),
      5: tr('common.widgets.dialog.report.option_657658bc'),
      6: tr('common.widgets.dialog.report.option_1c143427'),
      7: tr('common.widgets.dialog.report.option_91981db2'),
      8: tr('common.widgets.dialog.report.option_656bd828'),
      9: tr('common.widgets.dialog.report.option_822a16f2'),
      10: tr('common.widgets.dialog.report.option_556d8eac'),
      12: tr('common.widgets.dialog.report.option_effc6eb0'),
      13: tr('common.widgets.dialog.report.option_d8ca78f1'),
      11: tr('common.widgets.dialog.report.option_f752a047'),
    },
  };
  static bool danmakuReportCheck(int? reasonType) => reasonType == 11;

  static Map<String, Map<int, String>> get liveDanmakuReport => {
    '': {
      1: tr('common.widgets.dialog.report.option_f02d0d3f'),
      2: tr('common.widgets.dialog.report.option_ab137097'),
      3: tr('common.widgets.dialog.report.option_1c143427'),
      4: tr('common.widgets.dialog.report.option_929c8cba'),
      5: tr('common.widgets.dialog.report.option_f5780893'),
      6: tr('common.widgets.dialog.report.option_effc6eb0'),
      0: tr('common.widgets.dialog.report.option_d2909f16'),
    },
  };
  static bool liveDanmakuReportCheck(int? _) => false;

  static Map<String, Map<int, String>> get imMsgReport => {
    '': {
      1: tr('common.widgets.dialog.report.option_0dfe43de'),
      2: tr('common.widgets.dialog.report.option_f5780893'),
      3: tr('common.widgets.dialog.report.option_a49871c5'),
      4: tr('common.widgets.dialog.report.option_bfa34723'),
      5: tr('common.widgets.dialog.report.option_8cb6b21c'),
      6: tr('common.widgets.dialog.report.option_63c9e5fd'),
      0: tr('common.widgets.dialog.report.option_7bcfa2f6'),
    },
  };
}
