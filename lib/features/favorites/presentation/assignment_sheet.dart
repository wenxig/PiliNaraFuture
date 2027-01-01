import 'dart:math';

import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/widgets/loading_widget/loading_widget.dart';
import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/design/motion/modal.dart';
import 'package:pilinarafuture/design/route_result.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/favorites/application/assignment.dart';
import 'package:pilinarafuture/features/favorites/domain/folder.dart';
import 'package:pilinarafuture/features/favorites/presentation/privacy.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models_new/fav/fav_folder/list.dart';
import 'package:pilinarafuture/platform/environment.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/utils/feed_back.dart';
import 'package:pilinarafuture/utils/num_utils.dart';

Future<void> showAssignmentSheet(
  BuildContext context,
  FavoriteAssignment assignment,
) => showAppSheet<void>(
  context: context,
  useSafeArea: true,
  isScrollControlled: true,
  constraints: BoxConstraints(
    maxWidth: min(640, MediaQuery.sizeOf(context).shortestSide),
  ),
  builder: (context) {
    final size =
        PlatformUtils.isMobile &&
            MediaQuery.orientationOf(context) == Orientation.landscape
        ? 1.0
        : 0.7;
    return DraggableScrollableSheet(
      minChildSize: 0,
      maxChildSize: 1,
      snap: true,
      expand: false,
      snapSizes: [size],
      initialChildSize: size,
      builder: (_, scrollController) => _AssignmentSheet(
        assignment: assignment,
        scrollController: scrollController,
      ),
    );
  },
);

class _AssignmentSheet extends StatefulWidget {
  const _AssignmentSheet({
    required this.assignment,
    required this.scrollController,
  });
  final FavoriteAssignment assignment;
  final ScrollController scrollController;
  @override
  State<_AssignmentSheet> createState() => _AssignmentSheetState();
}

class _AssignmentSheetState extends State<_AssignmentSheet> {
  LoadingState<FolderSelection> _state = LoadingState.loading();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (_state is! Loading) setState(() => _state = LoadingState.loading());
    final result = await widget.assignment.load();
    if (!mounted) return;
    if (!widget.assignment.current) {
      dismissRoute(context);
      return;
    }
    setState(() => _state = result);
  }

  Future<void> _create(FolderSelection draft) async {
    final info = await nav.open<FavFolderInfo>(RouteId.createFav);
    if (!mounted || info == null) return;
    if (!widget.assignment.current) {
      dismissRoute(context);
      return;
    }
    setState(() => draft.created(info));
  }

  Future<void> _save(FolderSelection draft) async {
    final edit = widget.assignment;
    if (edit.saving) return;
    if (!edit.current) {
      dismissRoute(context);
      return;
    }
    feedBack();
    final saving = edit.apply(draft);
    setState(() {});
    final result = await saving;
    if (!mounted) return;
    if (!edit.current) {
      dismissRoute(context);
      return;
    }
    if (result case Success(:final response)) {
      dismissRoute(context);
      SmartDialog.showToast(
        tr('pages.common.common_intro_controller.showtoast_d8b6e2a7', [
          response
              ? ''
              : tr('pages.common.common_intro_controller.argument_2cd0f3be'),
        ]),
      );
    } else {
      setState(() {});
      result?.toast();
    }
  }

  Widget _body(bool busy) => switch (_state) {
    Loading() => m3eLoading,
    Failure(:final errMsg) => scrollErrorWidget(
      errMsg: errMsg,
      controller: widget.scrollController,
      onReload: _load,
    ),
    Success(:final response) => ListView.builder(
      controller: widget.scrollController,
      itemCount: response.length,
      itemBuilder: (context, index) {
        final folder = response[index];
        return _FolderRow(
          key: ValueKey(folder.id),
          folder: folder,
          draft: response,
          busy: busy,
        );
      },
    ),
  };

  @override
  Widget build(BuildContext context) {
    final colors = ColorScheme.of(context);
    final busy = widget.assignment.saving;
    final draft = _state.dataOrNull;
    final disabled = busy || draft == null;
    void close() => dismissRoute(context);
    return Column(
      children: [
        AppBar(
          backgroundColor: Colors.transparent,
          leading: IconButton(
            tooltip: tr('pages.fav_panel.view.tooltip_3fd47edc'),
            onPressed: busy ? null : close,
            icon: const Icon(Icons.close_outlined),
          ),
          title: Text(tr('pages.fav_panel.view.text_5c662104')),
          actions: [
            TextButton.icon(
              onPressed: disabled ? null : () => _create(draft),
              icon: const Icon(Icons.add),
              label: Text(tr('pages.fav_panel.view.text_fdf0b569')),
              style: const ButtonStyle(
                visualDensity: .compact,
                padding: WidgetStatePropertyAll(
                  .symmetric(horizontal: 18, vertical: 14),
                ),
              ),
            ),
            const SizedBox(width: 16),
          ],
        ),
        Expanded(child: _body(busy)),
        if (busy)
          const LinearProgressIndicator(minHeight: 1)
        else
          Divider(height: 1, color: colors.outline.withValues(alpha: .1)),
        Padding(
          padding: .only(
            left: 20,
            right: 20,
            top: 12,
            bottom: MediaQuery.viewPaddingOf(context).bottom + 12,
          ),
          child: Row(
            spacing: 25,
            mainAxisAlignment: .end,
            children: [
              FilledButton.tonal(
                onPressed: busy ? null : close,
                style: FilledButton.styleFrom(
                  visualDensity: .compact,
                  foregroundColor: colors.outline,
                  backgroundColor: colors.onInverseSurface,
                ),
                child: Text(tr('pages.fav_panel.view.text_2cd0f3be')),
              ),
              FilledButton.tonal(
                onPressed: disabled ? null : () => _save(draft),
                style: const ButtonStyle(visualDensity: .compact),
                child: Text(tr('pages.fav_panel.view.text_c0b3fbff')),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _FolderRow extends StatefulWidget {
  const _FolderRow({
    super.key,
    required this.draft,
    required this.folder,
    required this.busy,
  });
  final FolderSelection draft;
  final FavFolderInfo folder;
  final bool busy;
  @override
  State<_FolderRow> createState() => _FolderRowState();
}

class _FolderRowState extends State<_FolderRow> {
  @override
  Widget build(BuildContext context) {
    final item = widget.folder;
    final draft = widget.draft;
    final access = FolderAccess(item.attr);
    final full = draft.full(item);
    final disabled = full || widget.busy;
    final disabledColor = ColorScheme.of(context).outline;
    void toggle() => setState(() => draft.toggle(item));
    return Material(
      type: .transparency,
      child: ListTile(
        onTap: disabled ? null : toggle,
        dense: true,
        leading: Icon(
          access.isPublic ? Icons.folder_outlined : Icons.lock_outline,
          color: full ? disabledColor : null,
        ),
        minLeadingWidth: 0,
        title: Text(item.title),
        subtitle: Text(
          tr('pages.fav_panel.view.text_e00d47a6', [
            NumUtils.numFormat(draft.count(item)),
            full ? tr('pages.fav_panel.view.argument_3ce3c910') : '',
            folderPrivacy(item.attr),
          ]),
          style: full ? TextStyle(color: disabledColor) : null,
        ),
        trailing: full
            ? Padding(
                padding: const .only(right: 8),
                child: Icon(
                  Icons.indeterminate_check_box_outlined,
                  size: 21.6,
                  color: disabledColor,
                ),
              )
            : Transform.scale(
                scale: .9,
                alignment: .centerRight,
                child: Checkbox(
                  value: draft.selected(item.id),
                  materialTapTargetSize: .shrinkWrap,
                  onChanged: disabled ? null : (_) => toggle(),
                ),
              ),
      ),
    );
  }
}
