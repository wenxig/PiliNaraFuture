import 'dart:io' show File;

import 'package:flutter/services.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/common/widgets/image/network_img_layer.dart';
import 'package:pilinarafuture/common/widgets/scaffold/simple_scaffold.dart';
import 'package:pilinarafuture/design/confirm_dialog.dart';
import 'package:pilinarafuture/design/icon_button.dart';
import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/design/menu/popup.dart';
import 'package:pilinarafuture/design/press_target.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/dynamics/presentation/editors.dart';
import 'package:pilinarafuture/features/dynamics/presentation/scheduled_form.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/dynamics/vote_model.dart';
import 'package:pilinarafuture/platform/environment.dart';
import 'package:pilinarafuture/utils/date_utils.dart';
import 'package:pilinarafuture/utils/extension/file_ext.dart';

class CreateVotePage extends StatefulWidget {
  const CreateVotePage({super.key, this.voteId});

  final int? voteId;

  @override
  State<CreateVotePage> createState() => _CreateVotePageState();
}

class _CreateVotePageState
    extends ScheduledFormState<CreateVotePage, VoteInfo, VoteEditor> {
  late final imagePicker = ImagePicker();
  bool _picking = false;

  @override
  VoteEditor createEditor() => VoteEditor(widget.voteId);

  @override
  Future<void> onLoadFailure(Failure error) async {
    final leave = await showConfirmDialog(
      context: context,
      title: Text(error.toString()),
    );
    if (mounted && leave && ModalRoute.isCurrentOf(context) == true) {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final padding = MediaQuery.viewPaddingOf(context);
    final divider = Divider(
      height: 20,
      thickness: 1,
      color: theme.colorScheme.outline.withValues(alpha: 0.1),
    );
    return SimpleScaffold(
      appBar: AppBar(
        title: Text(
          tr('pages.dynamics_create_vote.view.text_10420a54', [
            editor.id != null
                ? ''
                : tr('pages.dynamics_create_vote.view.argument_332e23fd'),
          ]),
        ),
      ),
      body: formBody(
        ListView(
          padding: EdgeInsets.only(
            left: padding.left + 16,
            right: padding.right + 16,
            bottom: padding.bottom + 100,
          ),
          children: [
            Text(
              tr('pages.dynamics_create_vote.view.text_41cfd228'),
              style: const TextStyle(fontSize: 14),
            ),
            const SizedBox(height: 12),
            _buildType(theme),
            const SizedBox(height: 40),
            SignalBuilder(
              builder: (_) => field(
                theme,
                key: ValueKey('${editor.revision.value}title'),
                initialValue: editor.title.value,
                onChanged: editor.title.set,
                desc: tr('dynamics.vote.title'),
                hintText: tr(
                  'pages.dynamics_create_vote.view.hinttext_2f2c7831',
                ),
                inputFormatters: [LengthLimitingTextInputFormatter(32)],
              ),
            ),
            divider,
            SignalBuilder(
              builder: (_) => field(
                theme,
                key: ValueKey('${editor.revision.value}desc'),
                initialValue: editor.desc.value,
                onChanged: editor.desc.set,
                desc: tr('dynamics.vote.description'),
                inputFormatters: [LengthLimitingTextInputFormatter(100)],
              ),
            ),
            divider,
            const SizedBox(height: 40),
            SignalBuilder(
              builder: (_) {
                final showImg = editor.type.value == 1;
                final showDel = editor.options.length > VoteEditor.minChoices;
                List<Widget> children = [];
                for (int i = 0; i < editor.options.length; i++) {
                  final e = editor.options[i];
                  children
                    ..add(
                      field(
                        theme,
                        key: ObjectKey(e),
                        initialValue: e.caption.peek(),
                        onChanged: e.caption.set,
                        trailing: [
                          if (showImg)
                            PressTarget(
                              onTap: () => _onPickImg(e),
                              child: NetworkImgLayer(
                                src: e.image.value,
                                width: 40,
                                height: 40,
                                borderRadius: const BorderRadius.all(
                                  Radius.circular(6),
                                ),
                              ),
                            ),
                          if (showDel)
                            iconButton(
                              size: 26,
                              iconSize: 18,
                              tooltip: tr(
                                'pages.dynamics_create_vote.view.tooltip_6135d415',
                              ),
                              icon: const Icon(Icons.clear),
                              onPressed: () {
                                FocusManager.instance.primaryFocus?.unfocus();
                                editor.removeChoice(e);
                              },
                              iconColor: theme.colorScheme.onSurfaceVariant,
                            ),
                        ],
                        desc: tr('dynamics.vote.option', [i + 1]),
                        hintText: tr(
                          'pages.dynamics_create_vote.view.hinttext_729a6d65',
                        ),
                        inputFormatters: [LengthLimitingTextInputFormatter(20)],
                      ),
                    )
                    ..add(divider);
                }
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ...children,
                    if (editor.options.length < VoteEditor.maxChoices)
                      FilledButton(
                        onPressed: editor.addChoice,
                        style: FilledButton.styleFrom(
                          minimumSize: Size.zero,
                          padding: const EdgeInsets.only(
                            left: 10,
                            right: 14,
                            top: 4,
                            bottom: 4,
                          ),
                          visualDensity: .standard,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          foregroundColor: theme.colorScheme.onSurfaceVariant,
                          backgroundColor: theme.colorScheme.onInverseSurface,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.add, size: 16),
                            Text(
                              tr(
                                'pages.dynamics_create_vote.view.text_bf10c06f',
                              ),
                              style: const TextStyle(fontSize: 13),
                            ),
                          ],
                        ),
                      ),
                  ],
                );
              },
            ),
            const SizedBox(height: 40),
            Row(
              spacing: 12,
              children: [
                SizedBox(
                  width: 100,
                  child: Text(
                    tr('pages.dynamics_create_vote.view.text_73f9dd10'),
                    style: leadingStyle,
                  ),
                ),
                SignalBuilder(
                  builder: (_) {
                    final choiceCnt = editor.choiceCnt.value;
                    final choices = List.generate(
                      editor.options.length,
                      (i) => i + 1,
                    );
                    return Listener(
                      onPointerDown: (_) =>
                          FocusManager.instance.primaryFocus?.unfocus(),
                      child: StaticPopupMenuButton<int>(
                        initialValue: choiceCnt,
                        requestFocus: false,
                        onSelected: editor.choiceCnt.set,
                        itemBuilder: (context) {
                          return choices
                              .map(
                                (e) => PopupMenuItem(
                                  value: e,
                                  child: Text(
                                    e == 1
                                        ? tr(
                                            'pages.dynamics_create_vote.view.text_4214b9af',
                                          )
                                        : tr(
                                            'pages.dynamics_create_vote.view.text_b6831e17',
                                            [e],
                                          ),
                                  ),
                                ),
                              )
                              .toList();
                        },
                        child: Text(
                          choiceCnt == 1
                              ? tr(
                                  'pages.dynamics_create_vote.view.text_209beb5e',
                                )
                              : tr(
                                  'pages.dynamics_create_vote.view.text_b6831e17',
                                  [choiceCnt],
                                ),
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
            const SizedBox(height: 4),
            divider,
            Row(
              spacing: 12,
              children: [
                SizedBox(
                  width: 100,
                  child: Text(
                    tr('pages.dynamics_create_vote.view.text_258bacfe'),
                    style: leadingStyle,
                  ),
                ),
                PressTarget(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => pickDate(
                    tr('pages.dynamics_create_vote.view.showtoast_96571f59'),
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
              ],
            ),
            divider,
            const SizedBox(height: 40),
            SignalBuilder(
              builder: (_) {
                final canCreate = editor.canSubmit;
                return FilledButton.tonal(
                  onPressed: canCreate ? submit : null,
                  child: Text(
                    tr('pages.dynamics_create_vote.view.text_e5b9135b'),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildType(ThemeData theme) => SignalBuilder(
    builder: (_) {
      return Row(
        spacing: 16,
        children: List.generate(2, (index) {
          final isEnable = index == editor.type.value;
          final style = TextButton.styleFrom(
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            visualDensity: VisualDensity.compact,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 17),
            shape: RoundedRectangleBorder(
              side: BorderSide(
                color: isEnable
                    ? theme.colorScheme.secondary
                    : theme.colorScheme.outline,
              ),
              borderRadius: const BorderRadius.all(Radius.circular(6)),
            ),
            backgroundColor: isEnable
                ? theme.colorScheme.secondaryContainer
                : Colors.transparent,
            foregroundColor: isEnable
                ? theme.colorScheme.onSecondaryContainer
                : theme.colorScheme.onSurfaceVariant,
          );
          Widget child = TextButton(
            style: style,
            onPressed: () => editor.type.value = index,
            child: Text(
              tr('pages.dynamics_create_vote.view.text_10420a54', [
                [
                  tr('pages.dynamics_create_vote.view.argument_14b69bd6'),
                  tr('pages.dynamics_create_vote.view.argument_d24c10d3'),
                ][index],
              ]),
              style: const TextStyle(fontSize: 14, height: 1),
              strutStyle: const StrutStyle(height: 1, leading: 0, fontSize: 14),
            ),
          );
          if (isEnable) {
            child = Stack(
              clipBehavior: Clip.none,
              children: [
                child,
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: Container(
                    padding: const EdgeInsets.all(1),
                    decoration: BoxDecoration(
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(4),
                        bottomRight: Radius.circular(6),
                      ),
                      color: theme.colorScheme.primary,
                    ),
                    child: Icon(
                      size: 10,
                      Icons.check,
                      color: theme.colorScheme.onPrimary,
                    ),
                  ),
                ),
              ],
            );
          }
          return child;
        }),
      );
    },
  );

  Future<void> _onPickImg(VoteChoice option) async {
    if (_picking) return;
    _picking = true;
    try {
      final XFile? picked;
      try {
        picked = await imagePicker.pickImage(
          imageQuality: 100,
          source: ImageSource.gallery,
          requestFullMetadata: false,
        );
      } finally {
        _picking = false;
      }
      if (picked == null) return;
      final path = picked.path;
      try {
        if (!mounted) return;
        final error = await editor.uploadImage(option, path);
        if (mounted) error?.toast();
      } finally {
        if (PlatformUtils.isMobile) await File(path).tryDel();
      }
    } catch (error) {
      if (mounted) SmartDialog.showToast(error.toString());
    }
  }
}
