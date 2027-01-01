import 'dart:async';

import 'package:flutter/foundation.dart' show ValueChanged;
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';

import 'package:pilinarafuture/common/widgets/scroll_physics.dart'
    show ReloadMixin;
import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/domain/in_flight.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/features/dynamics/application/feed_session.dart';
import 'package:pilinarafuture/http/dynamics.dart';
import 'package:pilinarafuture/http/reply.dart';
import 'package:pilinarafuture/http/transport/request_slot.dart';
import 'package:pilinarafuture/http/transport/response.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/dynamics/result.dart';
import 'package:pilinarafuture/models_new/dynamic/dyn_mention/item.dart';
import 'package:pilinarafuture/pages/common/dyn/common_dyn_controller.dart';
import 'package:pilinarafuture/pages/common/reply/reply_controller.dart';
import 'package:pilinarafuture/state/signals.dart';
import 'package:pilinarafuture/utils/id_utils.dart';

class DynamicDetailController extends CommonDynController
    with ReloadMixin, MainReplyLocateMixin, DynReplyLocateMixin {
  static const String _kWebLinkPlaceholder = '网页链接';
  DynamicDetailController({
    required this.dynItem,
    this._onUpdate,
    super.count,
    super.startAt,
  });

  @override
  int oid = 0;
  @override
  int replyType = 0;
  DynamicItemModel dynItem;
  final _details = RequestSlot();
  final _visibility = InFlight<(int, String), LoadingState<void>>();
  Timer? _edited;
  Timer? _replyReload;
  bool get hasSubject => oid > 0 && replyType > 0;
  final Signal<int> detailVersion = signal(0);
  final ValueChanged<DynamicItemModel>? _onUpdate;

  @override
  MentionItem? get mentionItem => dynItem.modules.moduleAuthor?.mentionItem;

  @override
  String get sourceId => replyType == 1 ? IdUtils.av2bv(oid) : oid.toString();

  @override
  void initialize() {
    super.initialize();
    final subject = dynItem.basic?.replyInfo;
    if (subject != null) {
      _init(subject.oid, subject.replyType);
      if (_shouldFetchFullDetail()) _readDetails();
    } else {
      _readDetails();
    }
  }

  void _init(int id, int commentType) {
    if (oid == id && replyType == commentType) return;
    final changed = hasSubject;
    oid = id;
    replyType = commentType;
    if (changed) {
      onRefresh();
    } else {
      queryData();
    }
  }

  @override
  Future<void> queryData([bool isRefresh = true]) =>
      hasSubject ? super.queryData(isRefresh) : _readDetails();

  void _replaceDynItem(DynamicItemModel item) {
    dynItem = item;
    detailVersion.value++;
    _onUpdate?.call(item);
  }

  bool _shouldFetchFullDetail() {
    final moduleDynamic = dynItem.modules.moduleDynamic;
    // TODO: B站API修复后移除 — 列表API中首行为换行的文本会返回"undefined"
    if (moduleDynamic?.desc?.text == 'undefined') {
      return true;
    }
    final nodes =
        moduleDynamic?.desc?.richTextNodes ??
        moduleDynamic?.major?.opus?.summary?.richTextNodes;
    if (nodes == null || nodes.isEmpty) {
      return false;
    }
    for (final node in nodes) {
      if (node.type == 'RICH_TEXT_NODE_TYPE_WEB' &&
          (node.jumpUrl == null || node.jumpUrl!.isEmpty)) {
        return true;
      }
      if (node.text == _kWebLinkPlaceholder ||
          node.origText == _kWebLinkPlaceholder) {
        return true;
      }
    }
    return false;
  }

  Future<void> _readDetails() => _details.run((attempt) async {
    final before = dynItem;
    final id = postId(before.idStr);
    if (id == null) {
      if (!hasSubject) loadingState.value = malformedResponse();
      return;
    }
    final owner = activeAccounts.captureMain();
    final stats = before.modules.moduleStat;
    final liked = stats?.like?.status;
    final forwards = stats?.forward?.count;
    final visibility = before.modules.moduleAuthor?.badgeText;
    final result = await DynamicsHttp.dynamicDetail(id: id);
    if (!attempt.current || !owner.current || !identical(dynItem, before)) {
      return;
    }
    if (result case Success(:final response)
        when postId(response.idStr) == id) {
      final fresh = response.modules.moduleStat;
      if (fresh != null && stats != null) {
        if (liked != stats.like?.status) fresh.like = stats.like;
        if (forwards != stats.forward?.count) fresh.forward = stats.forward;
      }
      if (visibility != before.modules.moduleAuthor?.badgeText) {
        response.modules.moduleAuthor?.badgeText =
            before.modules.moduleAuthor?.badgeText;
      }
      final target = response.basic?.replyInfo;
      if (target != null) {
        _init(target.oid, target.replyType);
      } else if (!hasSubject) {
        loadingState.value = malformedResponse();
      }
      _replaceDynItem(response);
    } else if (!hasSubject) {
      loadingState.value = result is Failure ? result : malformedResponse();
    }
  });

  void refreshAfterEdit(DynamicItemModel source, MainSession owner) {
    if (disposed || !owner.current || !identical(dynItem, source)) return;
    _details.invalidate();
    _edited?.cancel();
    _edited = Timer(const Duration(milliseconds: 500), () {
      if (owner.current && identical(dynItem, source)) _readDetails();
    });
  }

  Future<LoadingState<void>> onSetPubSetting(bool isPrivate, Object dynId) {
    const stale = Failure(null, kind: FailureKind.cancelled);
    final id = postId(dynId);
    if (disposed || id == null || id != postId(dynItem.idStr)) {
      return Future.value(stale);
    }
    final owner = activeAccounts.captureMain();
    return _visibility.run((activeAccounts.mainRevision.value, id), () async {
      final res = await DynamicsHttp.dynPrivatePubSetting(
        dynId: dynId,
        action: isPrivate ? 'public_pub' : 'private_pub',
      );
      if (disposed || !owner.current || id != postId(dynItem.idStr)) {
        return stale;
      }
      if (res.isSuccess) {
        dynItem.modules.moduleAuthor?.badgeText = isPrivate
            ? null
            : tr('pages.dynamics.widgets.author_panel.text_33c7823a');
        detailVersion.value++;
        _onUpdate?.call(dynItem);
        SmartDialog.showToast(
          tr('pages.dynamics_detail.controller.showtoast_c48405ac'),
        );
      } else {
        res.toast();
      }
      return res;
    });
  }

  Future<void> onSetReplySubject(int action) async {
    if (disposed || !hasSubject) return;
    final owner = activeAccounts.captureMain();
    final target = (oid, replyType);
    bool active() => !disposed && owner.current && target == (oid, replyType);
    final res = await ReplyHttp.replySubjectModify(
      oid: oid,
      type: replyType,
      action: action,
    );
    if (!active()) return;
    if (res case Success(:final response)) {
      if (response != null) SmartDialog.showToast(response);
      _replyReload?.cancel();
      _replyReload = Timer(const Duration(milliseconds: 500), () {
        if (active()) {
          onReload();
        }
      });
    } else {
      res.toast();
    }
  }

  @override
  void release() {
    _edited?.cancel();
    _replyReload?.cancel();
    _details.close();
    super.release();
  }

  @override
  Future<void> onReload() {
    reload = true;
    return super.onReload();
  }
}
