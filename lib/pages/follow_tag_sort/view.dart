import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/common/widgets/reorder_mixin.dart';
import 'package:pilinarafuture/common/widgets/scaffold/simple_scaffold.dart';
import 'package:pilinarafuture/http/follow.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/models/member/tags.dart';
import 'package:pilinarafuture/pages/follow/controller.dart';
import 'package:pilinarafuture/utils/bili_utils.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';

class FollowTagSortPage extends StatefulWidget {
  const FollowTagSortPage({super.key, required this.controller});

  final FollowController controller;

  @override
  State<FollowTagSortPage> createState() => _FollowTagSortPageState();
}

class _FollowTagSortPageState extends State<FollowTagSortPage>
    with ReorderMixin {
  final List<MemberTagItemModel> _defTags = <MemberTagItemModel>[];
  final List<MemberTagItemModel> _customTags = <MemberTagItemModel>[];

  @override
  void initState() {
    super.initState();
    for (final e in widget.controller.tabs) {
      if (BiliUtils.isCustomFollowTag(e.tagid)) {
        _customTags.add(e);
      } else {
        _defTags.add(e);
      }
    }
  }

  bool _saving = false;
  @override
  Widget build(BuildContext context) {
    return SimpleScaffold(
      appBar: AppBar(
        title: Text(tr('pages.follow_tag_sort.view.text_b3b21560')),
        actions: _customTags.isNotEmpty
            ? [
                TextButton(
                  onPressed: _saving
                      ? null
                      : () async {
                          setState(() => _saving = true);
                          try {
                            final res = await FollowHttp.sortFollowTag(
                              tagids: _customTags.map((e) => e.tagid).join(','),
                            );
                            if (res.isSuccess) {
                              SmartDialog.showToast(
                                tr(
                                  'pages.follow_tag_sort.view.showtoast_3082ee02',
                                ),
                              );
                              final tabs = _defTags + _customTags;
                              widget.controller
                                ..tabs.value = tabs
                                ..onInitTab()
                                ..followState.value = Success(tabs.hashCode);
                              if (mounted) {
                                Get.back();
                              }
                            } else {
                              res.toast();
                            }
                          } finally {
                            if (mounted) setState(() => _saving = false);
                          }
                        },
                  child: Text(tr('pages.follow_tag_sort.view.text_c0b3fbff')),
                ),
                const SizedBox(width: 16),
              ]
            : null,
      ),
      body: Stack(
        children: [
          Positioned.fill(
            child: AbsorbPointer(absorbing: _saving, child: _buildBody),
          ),
          if (_saving) const LinearProgressIndicator(),
        ],
      ),
    );
  }

  void onReorderItem(int oldIndex, int newIndex) {
    if (_saving) return;
    _customTags.insert(newIndex, _customTags.removeAt(oldIndex));
    setState(() {});
  }

  Widget get _buildBody {
    return ReorderableListView.builder(
      onReorderItem: onReorderItem,
      proxyDecorator: proxyDecorator,
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.only(
        bottom: MediaQuery.viewPaddingOf(context).bottom + 100,
      ),
      header: Column(
        children: _defTags.map((e) => _buildItem(e, enabled: false)).toList(),
      ),
      itemCount: _customTags.length,
      itemBuilder: (context, index) {
        return _buildItem(_customTags[index]);
      },
    );
  }

  Widget _buildItem(MemberTagItemModel item, {bool enabled = true}) {
    return ListTile(
      textColor: enabled ? null : scheme.outline,
      key: ValueKey(item.tagid),
      leading: enabled
          ? const Icon(Icons.group_outlined)
          : Icon(size: 23, Icons.lock_outline, color: scheme.outline),
      minLeadingWidth: 0,
      title: Text('${item.name} (${item.count})'),
      subtitle: item.tip?.isNotEmpty == true ? Text(item.tip!) : null,
    );
  }
}
