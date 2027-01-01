import 'dart:math' show min;

import 'package:flutter/services.dart' show LengthLimitingTextInputFormatter;
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/widgets/loading_widget/loading_widget.dart';
import 'package:pilinarafuture/design/confirm_dialog.dart';
import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/design/motion/modal.dart';
import 'package:pilinarafuture/design/route_result.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/people/application/relationships.dart';
import 'package:pilinarafuture/features/people/data/relationships.dart';
import 'package:pilinarafuture/http/member.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/member/tags.dart';
import 'package:pilinarafuture/platform/environment.dart';
import 'package:pilinarafuture/utils/feed_back.dart';

typedef FollowGroup = ({int tagid, String tagName});

Future<void> createFollowGroup(
  BuildContext context,
  ValueChanged<FollowGroup> onSuccess, {
  Relationships? session,
}) async {
  final relations = session ?? activeRelationships;
  if (!relations.current) return;
  var name = '';
  final confirmed = await showConfirmDialog(
    context: context,
    title: Text(tr('utils.request_utils.text_3d49d9fc')),
    content: TextFormField(
      autofocus: true,
      onChanged: (value) => name = value.trim(),
      inputFormatters: [LengthLimitingTextInputFormatter(16)],
      decoration: const InputDecoration(border: OutlineInputBorder()),
    ),
  );
  if (!confirmed || !context.mounted || !relations.current || name.isEmpty) {
    return;
  }
  final result = await MemberHttp.createFollowTag(name);
  if (!context.mounted || !relations.current) return;
  if (result case Success(:final response)) {
    onSuccess((tagid: response, tagName: name));
    SmartDialog.showToast(tr('utils.request_utils.showtoast_1ab62884'));
  } else {
    result.toast();
  }
}

Future<Set<int>?> editFollowGroups(
  BuildContext context,
  Relationships session,
  int mid,
  List<int> tags,
) => showAppSheet<Set<int>>(
  context: context,
  useSafeArea: true,
  isScrollControlled: true,
  constraints: BoxConstraints(
    maxWidth: min(640, MediaQuery.sizeOf(context).shortestSide),
  ),
  builder: (context) {
    final start =
        PlatformUtils.isMobile &&
            MediaQuery.orientationOf(context) == Orientation.landscape
        ? 1.0
        : 0.7;
    return DraggableScrollableSheet(
      minChildSize: 0,
      snap: true,
      expand: false,
      snapSizes: [start],
      initialChildSize: start,
      builder: (context, scroll) => FollowGroupsPanel(
        mid: mid,
        tags: tags,
        scrollController: scroll,
        session: session,
      ),
    );
  },
);

class FollowGroupsPanel extends StatefulWidget {
  const FollowGroupsPanel({
    super.key,
    required this.mid,
    required this.tags,
    required this.session,
    this.scrollController,
    this.load = MemberHttp.followUpTags,
  });

  final int mid;
  final List<int> tags;
  final Relationships session;
  final ScrollController? scrollController;
  final Future<LoadingState<List<MemberTagItemModel>>> Function() load;

  @override
  State<FollowGroupsPanel> createState() => _FollowGroupsPanelState();
}

class _FollowGroupsPanelState extends State<FollowGroupsPanel> {
  LoadingState<List<MemberTagItemModel>> _state = LoadingState.loading();
  late final _original = Set.of(widget.tags)..remove(0);
  late final _selected = Set.of(_original);
  bool _saving = false;
  int _read = 0;
  bool get _active => mounted && widget.session.current;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  Future<void> _reload() async {
    if (!_active) return;
    final request = ++_read;
    final result = await widget.load();
    if (!_active || _read != request) return;
    setState(() {
      _state = result.mapSuccess(
        (groups) => [
          for (final tag in groups)
            if (tag.tagid != null && tag.tagid != 0) tag,
        ],
      );
    });
  }

  Future<void> _save() async {
    if (!_active || _saving || !_state.isSuccess) return;
    final next = Set<int>.unmodifiable(_selected);
    setState(() => _saving = true);
    feedBack();
    try {
      final result = await widget.session.setGroups(widget.mid, next);
      if (!mounted || !widget.session.current) return;
      if (result.isSuccess) {
        SmartDialog.showToast(tr('pages.group_panel.view.showtoast_e05ddf99'));
        finishRoute(context, next);
      } else {
        result.toast();
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _created(FollowGroup group) {
    if (!_active) return;
    setState(() {
      _selected.add(group.tagid);
      _state = _state.mapSuccess(
        (items) => [
          ...items,
          if (!items.any((item) => item.tagid == group.tagid))
            MemberTagItemModel.fromCreate(group),
        ],
      );
    });
    if (!_state.isSuccess) _reload();
  }

  Widget _item(MemberTagItemModel tag) {
    final id = tag.tagid!;
    final selected = _selected.contains(id);
    final count =
        (tag.count ?? 0) +
        (selected ? 1 : 0) -
        (_original.contains(id) ? 1 : 0);
    return CheckboxListTile(
      value: selected,
      dense: true,
      secondary: const Icon(Icons.group_outlined),
      title: Text('${tag.name} (${count < 0 ? 0 : count})'),
      subtitle: tag.tip?.isNotEmpty == true ? Text(tag.tip!) : null,
      onChanged: _saving
          ? null
          : (checked) => setState(() {
              if (checked == true) {
                _selected.add(id);
              } else {
                _selected.remove(id);
              }
            }),
    );
  }

  Widget get _body => switch (_state) {
    Loading() => m3eLoading,
    Success(:final response) => ListView.builder(
      controller: widget.scrollController,
      itemCount: response.length,
      itemBuilder: (_, index) => _item(response[index]),
    ),
    Failure(:final errMsg) => scrollErrorWidget(
      controller: widget.scrollController,
      errMsg: errMsg,
      onReload: _reload,
    ),
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: .end,
      children: [
        AppBar(
          backgroundColor: Colors.transparent,
          leading: IconButton(
            tooltip: tr('pages.group_panel.view.tooltip_3fd47edc'),
            onPressed: () => dismissRoute(context),
            icon: const Icon(Icons.close_outlined),
          ),
          title: Text(tr('pages.group_panel.view.text_7db3bc54')),
          actions: [
            TextButton.icon(
              onPressed: _saving
                  ? null
                  : () => createFollowGroup(
                      context,
                      _created,
                      session: widget.session,
                    ),
              icon: Icon(Icons.add, color: theme.colorScheme.primary),
              label: Text(tr('pages.group_panel.view.text_3d49d9fc')),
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
        Expanded(child: _body),
        Divider(height: 1, color: theme.disabledColor.withValues(alpha: 0.08)),
        Padding(
          padding: .only(
            right: 20,
            top: 12,
            bottom: MediaQuery.viewPaddingOf(context).bottom + 12,
          ),
          child: FilledButton.tonal(
            onPressed: _saving || !_state.isSuccess ? null : _save,
            style: const ButtonStyle(visualDensity: .compact),
            child: Text(
              _selected.isEmpty
                  ? tr('pages.group_panel.view.text_58d7689d')
                  : tr('pages.group_panel.view.text_a3030bf8'),
            ),
          ),
        ),
      ],
    );
  }
}
