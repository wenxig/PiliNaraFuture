import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/design/motion/modal.dart';
import 'package:pilinarafuture/design/route_result.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/favorites/presentation/media_actions.dart';
import 'package:pilinarafuture/http/fav.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models_new/fav/fav_folder/list.dart';

List<Widget> transferButtons<T>(
  BuildContext context,
  MediaActions<dynamic, T> owner,
) {
  final style = TextButton.styleFrom(
    visualDensity: .compact,
    foregroundColor: ColorScheme.of(context).onSurfaceVariant,
  );
  return [
    for (final copy in [true, false])
      TextButton(
        style: style,
        onPressed: () =>
            owner.runAction(() => _chooseFolder(context, owner, copy)),
        child: Text(_verb(copy)),
      ),
  ];
}

String _verb(bool copy) => copy
    ? tr('utils.request_utils.argument_63d90d97')
    : tr('utils.request_utils.argument_fc6bb436');

Future<void> _chooseFolder<T>(
  BuildContext context,
  MediaActions<dynamic, T> owner,
  bool copy,
) async {
  final selected = owner.snapshot();
  if (selected.resources.isEmpty) return;
  final result = await FavHttp.allFavFolders(owner.transferMid);
  if (!context.mounted || !owner.currentAccount) return;
  if (result case Failure reason) {
    reason.toast();
    return;
  }
  final folders = result.data.list;
  if (folders == null || folders.isEmpty) return;
  await showAppDialog<void>(
    context: context,
    builder: (_) => _TransferDialog(
      folders: folders,
      copy: copy,
      submit: (target) async {
        final ack = await owner.transfer(selected, target, copy: copy);
        if (!owner.currentAccount) {
          return const Failure(null, kind: FailureKind.cancelled);
        }
        if (ack.isSuccess) {
          owner.reconcileResources(selected.resources, remove: !copy);
        }
        return ack;
      },
    ),
  );
}

class _TransferDialog extends StatefulWidget {
  const _TransferDialog({
    required this.folders,
    required this.copy,
    required this.submit,
  });
  final List<FavFolderInfo> folders;
  final bool copy;
  final Future<LoadingState<void>> Function(int) submit;
  @override
  State<_TransferDialog> createState() => _TransferDialogState();
}

class _TransferDialogState extends State<_TransferDialog> {
  int? _choice;
  bool _saving = false;

  Future<void> _confirm() async {
    final target = _choice;
    if (target == null || _saving) return;
    setState(() => _saving = true);
    try {
      final ack = await widget.submit(target);
      if (!mounted) return;
      if (ack.isSuccess) {
        dismissRoute(context);
        SmartDialog.showToast(
          tr('utils.request_utils.showtoast_ca3b64a6', [_verb(widget.copy)]),
        );
      } else if (ack case Failure(kind: FailureKind.cancelled)) {
        dismissRoute(context);
      } else {
        ack.toast();
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope<void>(
    canPop: !_saving,
    child: AlertDialog(
      title: Text(
        tr('utils.request_utils.text_e4f6ee4c', [_verb(widget.copy)]),
      ),
      contentPadding: const EdgeInsets.only(top: 5),
      content: SingleChildScrollView(
        child: RadioGroup<int>(
          onChanged: (value) {
            if (!_saving) setState(() => _choice = value);
          },
          groupValue: _choice,
          child: Column(
            children: [
              for (final item in widget.folders)
                RadioListTile<int>(
                  dense: true,
                  title: Text(item.title),
                  value: item.id,
                  enabled: !_saving,
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => dismissRoute(context),
          child: Text(
            tr('utils.request_utils.text_2cd0f3be'),
            style: TextStyle(color: ColorScheme.of(context).outline),
          ),
        ),
        TextButton(
          onPressed: _saving || _choice == null ? null : _confirm,
          child: Text(tr('utils.request_utils.text_36f33ada')),
        ),
      ],
    ),
  );
}
