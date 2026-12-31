import 'package:collection/collection.dart';
import 'package:fixnum/fixnum.dart' show Int64;
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/app_motion.dart';
import 'package:pilinarafuture/common/widgets/colored_box_transition.dart';
import 'package:pilinarafuture/common/widgets/flutter/text_field/controller.dart';
import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/features/replies/application/drafts.dart';
import 'package:pilinarafuture/features/replies/application/pin.dart';
import 'package:pilinarafuture/features/replies/application/rows.dart';
import 'package:pilinarafuture/features/replies/application/start.dart';
import 'package:pilinarafuture/features/replies/data/commands.dart';
import 'package:pilinarafuture/features/replies/presentation/playback.dart';
import 'package:pilinarafuture/grpc/bilibili/main/community/reply/v1.pb.dart'
    show MainListReply, ReplyInfo, SubjectControl, Mode, CursorReply;
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/common/reply/reply_sort_type.dart';
import 'package:pilinarafuture/models_new/dynamic/dyn_mention/item.dart';
import 'package:pilinarafuture/pages/common/common_list_controller.dart';
import 'package:pilinarafuture/pages/common/publish/publish_route.dart';
import 'package:pilinarafuture/pages/video/reply_new/view.dart';
import 'package:pilinarafuture/state/signals.dart';
import 'package:pilinarafuture/utils/feed_back.dart';
import 'package:pilinarafuture/utils/reply_utils.dart';
import 'package:pilinarafuture/utils/storage_pref.dart';

mixin MainReplyLocateMixin on ReplyLocateMixin<MainListReply> {
  bool _located = false;

  Int64? targetRootRpId; // highlight
  void clearTargetRootRpId() {
    _located = true;
    targetRootRpId = null;
  }

  @override
  bool customHandleResponse(bool isRefresh, Success<MainListReply> response) {
    final flag = super.customHandleResponse(isRefresh, response);
    if (isRefresh && rootRpId != null && !_located) {
      final replies = response.response.replies;
      final rootReply = replies.firstWhereOrNull((e) => e.id == rootRpId);
      if (rootReply != null) {
        _located = true;
        onAnimRootReply(rootReply);
      }
    }
    return flag;
  }

  void onAnimRootReply(ReplyInfo rootReply) {
    targetRootRpId = rootRpId;
    WidgetsBinding.instance.addPostFrameCallback(
      (_) {
        if (!isClosed) {
          colorAnimController
              .forward(from: 0)
              .whenComplete(clearTargetRootRpId);
        }
      },
    );
  }
}

mixin ReplyLocateMixin<T>
    on ReplyController<T>, GetSingleTickerProviderStateMixin {
  AnimationController? _animController;
  bool get hasAnimController => _animController != null;
  AnimationController get colorAnimController =>
      _animController ??= AnimationController(
        duration: const Duration(milliseconds: 1000),
        vsync: this,
      );

  Animation<Color?>? _colorAnim;
  Animation<Color?> colorAnim(ColorScheme colorScheme) =>
      _colorAnim ??= colorAnimController.drive(
        ColorTween(
          begin: colorScheme.onInverseSurface,
          end: colorScheme.surface,
        ).chain(
          CurveTween(curve: const Interval(0.8, 1.0, curve: AppMotion.out)),
        ),
      );

  Widget colorAnimWrapper(ColorScheme colorScheme, Widget child) =>
      ColoredBoxTransition(color: colorAnim(colorScheme), child: child);

  @override
  void didChangeDependencies(BuildContext context) {
    super.didChangeDependencies(context);
    _colorAnim = null;
  }

  @override
  void onClose() {
    _colorAnim = null;
    _animController?.dispose();
    _animController = null;
    super.onClose();
  }
}

abstract class ReplyController<R> extends CommonListController<R, ReplyInfo> {
  ReplyController({int count = -1, this.startAt = const ReplyStart()})
    : count = Signal<int>(count);

  ReplyPlayback? get playback => null;

  int get oid;
  int get replyType;

  final ReplyStart startAt;
  Int64? get rootRpId => startAt.root;
  late final Signal<int> count;

  late final Signal<ReplySortType> sortType;
  late Mode mode;

  final _drafts = ReplyDrafts<RichTextItem>();

  Int64? upMid;
  String? nextOffset;
  SubjectControl? subjectControl;
  late bool hasUpTop = false;

  @override
  bool get hasFooter => true;

  // comment antifraud
  late final _enableCommAntifraud = Pref.enableCommAntifraud;
  late final _biliSendCommAntifraud = Pref.biliSendCommAntifraud;
  bool get enableCommAntifraud =>
      _enableCommAntifraud || _biliSendCommAntifraud;
  dynamic get sourceId;

  ReplySortType get prefSortType => Pref.replySortType;

  @override
  void onInit() {
    super.onInit();
    final cacheSortType = prefSortType;
    sortType = signal(cacheSortType);
    mode = cacheSortType == .time ? Mode.MAIN_LIST_TIME : Mode.MAIN_LIST_HOT;
  }

  @override
  bool get endIfNullOrEmpty => false;

  @override
  void checkIsEnd(int length) {
    final count = this.count.value;
    if (count != -1 && length >= count) {
      isEnd = true;
    }
  }

  String? intro;

  @override
  bool customHandleResponse(bool isRefresh, Success<R> response) {
    final data = response.response as MainListReply;
    count.value = data.subjectControl.count.toInt();
    if (isRefresh) {
      handleSubjectControl(data.subjectControl);
      if (hasUpTop = data.hasUpTop()) {
        data.replies.insert(0, data.upTop);
      }
      if (subjectControl?.title == ReplySortType.select.desc) {
        sortType.value = .select;
      }
    }

    deduplicateReplies(data.replies, isRefresh: isRefresh);
    handlePagination(
      cursor: data.cursor,
      offset: data.paginationReply.nextOffset,
    );

    return false;
  }

  void deduplicateReplies(List<ReplyInfo> replies, {required bool isRefresh}) {
    final seen = <Int64>{
      if (!isRefresh)
        for (final row in loadingState.value.dataOrNull ?? const <ReplyInfo>[])
          row.id,
    };
    replies.removeWhere((row) => row.id != Int64.ZERO && !seen.add(row.id));
  }

  void handlePagination({required CursorReply cursor, required String offset}) {
    if (cursor.isEnd || offset.isEmpty || nextOffset == offset) isEnd = true;
    nextOffset = offset;
  }

  void handleSubjectControl(SubjectControl control) {
    subjectControl = control;
    upMid = control.upMid;
  }

  @override
  Future<void> onRefresh() {
    nextOffset = null;
    subjectControl = null;
    return super.onRefresh();
  }

  // 排序搜索评论
  void queryBySort() {
    if (isLoading) return;
    switch (sortType.value) {
      case ReplySortType.time:
        sortType.value = ReplySortType.hot;
        mode = Mode.MAIN_LIST_HOT;
        break;
      case ReplySortType.hot:
        sortType.value = ReplySortType.time;
        mode = Mode.MAIN_LIST_TIME;
        break;
      case ReplySortType.select:
        return;
    }
    feedBack();
    onReload();
  }

  (bool inputDisable, String? hint) get replyHint {
    String? hint;
    bool inputDisable = false;
    try {
      if (subjectControl case final subjectControl?) {
        inputDisable = subjectControl.inputDisable;
        if (subjectControl.hasRootText()) {
          final rootText = subjectControl.rootText;
          if (inputDisable) {
            SmartDialog.showToast(rootText);
          }
          if (rootText.contains('可发') || rootText.contains('可见')) {
            hint = rootText;
          }
        }
      }
    } catch (_) {}
    return (inputDisable, hint);
  }

  Future<ReplyInfo?> composeReply(
    BuildContext context,
    ReplyInfo? item, {
    int? oid,
    int? replyType,
    MentionItem? mentionItem,
  }) async {
    if (isClosed || !context.mounted) return null;
    if (loadingState.value case Failure(:final errMsg?, code: 12061 || 12002)) {
      SmartDialog.showToast(errMsg);
      return null;
    }
    final (disabled, hint) = replyHint;
    if (disabled) return null;
    final target = oid ?? item!.oid.toInt();
    final parent = oid != null ? 0 : item!.id.toInt();
    final type = replyType ?? item?.type.toInt() ?? this.replyType;
    final draft = _drafts.open((oid: target, type: type, parent: parent));
    final origin = playback;
    final posted = await Navigator.of(context).push(
      PublishRoute<ReplyInfo>(
        pageBuilder: (_, _, _) => ReplyPage(
          hint: hint,
          oid: target,
          root: parent,
          parent: parent,
          replyType: type,
          replyItem: item,
          mentionItem: mentionItem,
          items: draft.content,
          onSave: draft.save,
          playback: origin,
        ),
      ),
    );
    if (posted == null) return null;
    draft.discard();
    if (isClosed || (origin != null && !origin.active())) return null;
    count.value += 1;
    if (enableCommAntifraud) onCheckReply(posted, isManual: false);
    return posted;
  }

  Future<void> onReply(
    BuildContext context,
    ReplyInfo? replyItem, {
    int? oid,
    int? replyType,
    MentionItem? mentionItem,
  }) async {
    final posted = await composeReply(
      context,
      replyItem,
      oid: oid,
      replyType: replyType,
      mentionItem: mentionItem,
    );
    if (posted == null || isClosed) return;
    final rows = loadingState.peek().dataOrNull;
    if (rows == null) {
      loadingState.value = Success([posted]);
      return;
    }
    if (oid != null) {
      rows.insert(hasUpTop && rows.isNotEmpty ? 1 : 0, posted);
    } else {
      final current = rows.firstWhereOrNull((row) => row.id == replyItem!.id);
      if (current == null) return;
      current
        ..count += 1
        ..replies.add(posted);
    }
    loadingState.notifyMutation();
  }

  /// An action can finish after a refresh, a reorder or another removal.
  /// Only the current instance (or its stable non-zero ID) may be removed.
  void onRemove(ReplyInfo root, ReplyInfo? child) {
    if (isClosed) return;
    final rows = loadingState.peek().dataOrNull;
    if (rows == null) return;
    final index = replyIndex(rows, root);
    if (index < 0) return;
    final current = rows[index];
    if (child == null) {
      rows.removeAt(index);
      if (index == 0 && hasUpTop) hasUpTop = false;
      onRootRemoved(current);
    } else {
      final nested = replyIndex(current.replies, child);
      if (nested < 0) return;
      current.replies.removeAt(nested);
      if (current.count > 0) current.count -= 1;
    }
    if (count.peek() > 0) count.value -= 1;
    loadingState.notifyMutation();
  }

  void onRootRemoved(ReplyInfo item) {}

  void onCheckReply(ReplyInfo replyInfo, {bool isManual = true}) {
    ReplyUtils.onCheckReply(
      replyInfo: replyInfo,
      biliSendCommAntifraud: _biliSendCommAntifraud,
      sourceId: sourceId,
      isManual: isManual,
    );
  }

  final _pin = ReplyPin();
  int get pinSubject => oid;

  Future<void> onToggleTop(ReplyInfo item) async {
    if (isClosed) return;
    final actor = activeAccounts.main;
    final subject = pinSubject;
    final type = replyType;
    final result = await _pin.change(
      item,
      read: () =>
          !isClosed &&
              identical(actor, activeAccounts.main) &&
              pinSubject == subject &&
              replyType == type
          ? loadingState.peek().dataOrNull
          : null,
      send: (pinned) => replyCommands.setPinned(
        oid: subject,
        type: type,
        rpid: item.id,
        pinned: pinned,
      ),
    );
    if (result == null || isClosed || !identical(actor, activeAccounts.main)) {
      return;
    }
    if (result case Success(:final response)) {
      hasUpTop =
          response ||
          loadingState.peek().dataOrNull?.firstOrNull?.replyControl.isUpTop ==
              true;
      loadingState.notifyMutation();
      SmartDialog.showToast(
        tr('pages.common.reply.reply_controller.showtoast_3331c605', [
          response
              ? ''
              : tr('pages.common.reply.reply_controller.argument_2cd0f3be'),
        ]),
      );
    } else {
      result.toast();
    }
  }

  @override
  void onClose() {
    _drafts.close();
    super.onClose();
  }
}
