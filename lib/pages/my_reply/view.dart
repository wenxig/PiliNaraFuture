import 'package:fixnum/fixnum.dart' show Int64;
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/widgets/dialog/export_import.dart';
import 'package:pilinarafuture/common/widgets/loading_widget/http_error.dart';
import 'package:pilinarafuture/common/widgets/scaffold/simple_scaffold.dart';
import 'package:pilinarafuture/common/widgets/view_sliver_safe_area.dart';
import 'package:pilinarafuture/design/confirm_dialog.dart';
import 'package:pilinarafuture/design/motion/modal.dart';
import 'package:pilinarafuture/design/route_result.dart';
import 'package:pilinarafuture/features/dynamics/presentation/navigation.dart';
import 'package:pilinarafuture/features/replies/application/rows.dart';
import 'package:pilinarafuture/features/replies/data/archive.dart';
import 'package:pilinarafuture/features/replies/presentation/visibility.dart';
import 'package:pilinarafuture/grpc/bilibili/main/community/reply/v1.pb.dart'
    show ReplyInfo;
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/pages/video/reply/widgets/reply_item_grpc.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/routes/_session/reply-thread/input.dart';
import 'package:pilinarafuture/settings/replies.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/utils/bili_utils.dart';
import 'package:pilinarafuture/utils/id_utils.dart';
import 'package:pilinarafuture/utils/reply_scheme_helper.dart';
import 'package:pilinarafuture/utils/utils.dart';
import 'package:pilinarafuture/utils/waterfall.dart';

class MyReply extends StatefulWidget {
  const MyReply({super.key});

  @override
  State<MyReply> createState() => _MyReplyState();
}

class _MyReplyState extends State<MyReply> with DynMixin {
  final List<ReplyInfo> _replies = <ReplyInfo>[];

  @override
  void initState() {
    super.initState();
    _initReply();
  }

  void _initReply() {
    _replies
      ..clear()
      ..addAll(savedReplies.newestFirst());
  }

  @override
  Widget build(BuildContext context) {
    return SimpleScaffold(
      appBar: AppBar(
        title: Text(tr('pages.my_reply.view.text_ba728da6')),
        actions: [
          if (kDebugMode) ...[
            IconButton(
              tooltip: 'Clear',
              onPressed: () => showConfirmDialog(
                context: context,
                title: Text(tr('pages.my_reply.view.text_74805e3d')),
                onConfirm: () {
                  savedReplies.clear();
                  _replies.clear();
                  setState(() {});
                },
              ),
              icon: const Icon(Icons.clear_all),
            ),
            IconButton(
              tooltip: 'Refresh',
              onPressed: () => setState(_initReply),
              icon: const Icon(Icons.refresh),
            ),
          ],
          IconButton(
            tooltip: tr('pages.my_reply.view.tooltip_76420433'),
            onPressed: _showExportDialog,
            icon: const Icon(Icons.file_upload_outlined),
          ),
          IconButton(
            tooltip: tr('pages.my_reply.view.tooltip_576d81bb'),
            onPressed: _showImportDialog,
            icon: const Icon(Icons.file_download_outlined),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          _replies.isNotEmpty
              ? ViewSliverSafeArea(
                  sliver: SliverMasonryGrid(
                    crossAxisSpacing: 4,
                    gridDelegate: dynGridDelegate,
                    delegate: SliverChildBuilderDelegate(
                      childCount: _replies.length,
                      (context, index) => ReplyItemGrpc(
                        replyLevel: 0,
                        needDivider: false,
                        replyItem: _replies[index],
                        replyReply: _replyReply,
                        onDelete: (reply, _) => _onDelete(reply),
                        onCheckReply: _onCheckReply,
                      ),
                    ),
                  ),
                )
              : const HttpError(),
        ],
      ),
    );
  }

  void _replyReply(ReplyInfo replyInfo, int? rpid) {
    Int64? rootRpId, secondRpId;
    final id = replyInfo.id;
    if (replyInfo.hasRoot()) {
      rootRpId = replyInfo.root;
      secondRpId = id;
    } else {
      rootRpId = id;
    }
    final type = replyInfo.type.toInt();
    switch (type) {
      case 1:
        nav.links.video(
          replyInfo.oid.toInt(),
          null,
          rootRpId: rootRpId,
          secondRpId: secondRpId,
        );
      case 12:
        nav.openAnother<void>(
          RouteId.articlePage,
          parameters: {'id': replyInfo.oid.toString(), 'type': 'read'},
          arguments: {rootRpIdKey: rootRpId, secondRpIdKey: ?secondRpId},
        );
      case _:
        if (BiliUtils.isDynOrArticle(type)) {
          openDynamicById(
            rid: replyInfo.oid.toString(),
            rootRpId: rootRpId,
            secondRpId: secondRpId,
          );
        } else {
          nav.push(
            threadTarget(
              ThreadInput.link(
                oid: replyInfo.oid.toInt(),
                rootId: rootRpId,
                rpId: secondRpId,
                type: type,
              ),
            ),
          );
        }
    }
  }

  void _onDelete(ReplyInfo reply) {
    if (!mounted) return;
    final index = replyIndex(_replies, reply);
    if (index < 0) return;
    _replies.removeAt(index);
    setState(() {});
  }

  void _onCheckReply(ReplyInfo replyInfo) {
    final oid = replyInfo.oid.toInt();
    checkReplyVisibility(
      Navigator.of(context),
      replyInfo: replyInfo,
      biliSendCommAntifraud: prefs.biliSendCommAntifraud,
      sourceId: switch (replyInfo.type.toInt()) {
        1 => IdUtils.av2bv(oid),
        _ => oid.toString(),
      },
      isManual: true,
    );
  }

  String _onExport() {
    return Utils.jsonEncoder.convert(
      _replies.map((e) => e.toProto3Json()).toList(),
    );
  }

  void _showExportDialog() {
    const style = TextStyle(fontSize: 14);
    showAppDialog<void>(
      context: context,
      builder: (context) => SimpleDialog(
        clipBehavior: .hardEdge,
        contentPadding: const .symmetric(vertical: 12),
        children: [
          ListTile(
            dense: true,
            title: Text(tr('pages.my_reply.view.text_f312d065'), style: style),
            onTap: () {
              dismissRoute(context);
              exportToClipBoard(onExport: _onExport);
            },
          ),
          ListTile(
            dense: true,
            title: Text(tr('pages.my_reply.view.text_45dd76a1'), style: style),
            onTap: () {
              dismissRoute(context);
              exportToLocalFile(
                onExport: _onExport,
                localFileName: () => 'reply',
              );
            },
          ),
        ],
      ),
    );
  }

  Future<void> _onImport(List<dynamic> list) async {
    await savedReplies.restore(list);
    if (mounted) {
      _initReply();
      setState(() {});
    }
  }

  void _showImportDialog() {
    const style = TextStyle(fontSize: 14);
    showAppDialog<void>(
      context: context,
      builder: (context) => SimpleDialog(
        clipBehavior: .hardEdge,
        contentPadding: const .symmetric(vertical: 12),
        children: [
          ListTile(
            dense: true,
            title: Text(tr('pages.my_reply.view.text_7eb31818'), style: style),
            onTap: () {
              dismissRoute(context);
              importFromClipBoard<List<dynamic>>(
                context,
                title: tr('pages.my_reply.view.title_6849b825'),
                onExport: _onExport,
                onImport: _onImport,
                showConfirmDialog: false,
              );
            },
          ),
          ListTile(
            dense: true,
            title: Text(tr('pages.my_reply.view.text_1a918ce9'), style: style),
            onTap: () {
              dismissRoute(context);
              importFromLocalFile<List<dynamic>>(onImport: _onImport);
            },
          ),
        ],
      ),
    );
  }
}
