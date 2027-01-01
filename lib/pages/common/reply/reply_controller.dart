import 'package:collection/collection.dart';
import 'package:fixnum/fixnum.dart' show Int64;
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/domain/composer.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/features/replies/application/drafts.dart';
import 'package:pilinarafuture/features/replies/application/pin.dart';
import 'package:pilinarafuture/features/replies/application/rows.dart';
import 'package:pilinarafuture/features/replies/application/start.dart';
import 'package:pilinarafuture/features/replies/data/commands.dart';
import 'package:pilinarafuture/features/replies/presentation/playback.dart';
import 'package:pilinarafuture/features/replies/presentation/visibility.dart';
import 'package:pilinarafuture/grpc/bilibili/main/community/reply/v1.pb.dart'
    show MainListReply, ReplyInfo, SubjectControl, Mode, CursorReply;
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/common/reply/reply_sort_type.dart';
import 'package:pilinarafuture/models_new/dynamic/dyn_mention/item.dart';
import 'package:pilinarafuture/pages/common/publish/publish_route.dart';
import 'package:pilinarafuture/pages/video/reply_new/view.dart';
import 'package:pilinarafuture/presentation/page_model.dart';
import 'package:pilinarafuture/settings/replies.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/state/signals.dart';
import 'package:pilinarafuture/utils/feed_back.dart';

mixin MainReplyLocateMixin on ReplyController<MainListReply> {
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
    targetRootRpId = rootReply.id;
  }
}

abstract class ReplyController<R> extends ListPageModel<R, ReplyInfo> {
  ReplyController({int count = -1, this.startAt = const ReplyStart()})
    : count = Signal<int>(count);

  ReplyPlayback? get playback => null;

  bool _threadOpen = false;

  /// Hold a single entry until that route or local sheet is actually closed.
  /// Other lists, including another view of the same subject, stay independent.
  Future<void> openThread(Future<void>? Function() show) async {
    if (_threadOpen || disposed) return;
    _threadOpen = true;
    try {
      await show();
    } finally {
      _threadOpen = false;
    }
  }

  int get oid;
  int get replyType;

  final ReplyStart startAt;
  Int64? get rootRpId => startAt.root;
  late final Signal<int> count;

  late final Signal<ReplySortType> sortType;
  late Mode mode;

  final _drafts = ReplyDrafts<RichTextItem>(
    session: () => activeAccounts.mainRevision.value,
  );

  Int64? upMid;
  final _index = ReplyPageIndex();
  String? get nextOffset => _index.next;
  final paginationError = signal<Failure?>(null);

  @override
  void onPaginationFailure(Failure error) => paginationError.value = error;

  @override
  void applyPage(bool isRefresh, Success<R> response) {
    super.applyPage(isRefresh, response);
    paginationError.value = null;
  }

  SubjectControl? subjectControl;
  late bool hasUpTop = false;

  @override
  bool get hasFooter => true;

  // comment antifraud
  late final _enableCommAntifraud = prefs.read(K.enableCommAntifraud);
  late final _biliSendCommAntifraud = prefs.biliSendCommAntifraud;
  bool get enableCommAntifraud =>
      _enableCommAntifraud || _biliSendCommAntifraud;
  String get sourceId => oid.toString();

  ReplySortType get prefSortType => prefs.replySortType;

  @override
  void initialize() {
    super.initialize();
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

  void deduplicateReplies(List<ReplyInfo> replies, {required bool isRefresh}) =>
      _index.filter(replies, refresh: isRefresh);

  bool acceptPosted(ReplyInfo row) {
    if (!_index.accept(row)) return false;
    _incrementCount();
    return true;
  }

  void _incrementCount() {
    if (count.peek() >= 0) count.value++;
  }

  void handlePagination({required CursorReply cursor, required String offset}) {
    if (!_index.advance(offset) || cursor.isEnd) isEnd = true;
  }

  void handleSubjectControl(SubjectControl control) {
    subjectControl = control;
    upMid = control.upMid;
  }

  @override
  Future<void> onRefresh() {
    paginationError.value = null;
    _index.reset();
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
    if (disposed || !context.mounted) return null;
    if (loadingState.value case Failure(:final errMsg?, code: 12061 || 12002)) {
      SmartDialog.showToast(errMsg);
      return null;
    }
    final (disabled, hint) = replyHint;
    if (disabled) return null;
    final target = oid ?? item!.oid.toInt();
    final parent = oid != null ? 0 : item!.id.toInt();
    final type = replyType ?? item?.type.toInt() ?? this.replyType;
    final author = activeAccounts.mainRevision.value;
    final draft = _drafts.open((oid: target, type: type, parent: parent));
    final origin = playback;
    final navigator = Navigator.of(context);
    final posted = await navigator.push(
      PublishRoute<ReplyInfo>(
        pageBuilder: (_, _, _) => ReplyPage(
          author: author,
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
    if (posted == null || !draft.current) return null;
    draft.discard();
    if (disposed || (origin != null && !origin.active())) return null;
    if (enableCommAntifraud && navigator.mounted) {
      onCheckReply(navigator, posted, isManual: false);
    }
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
    if (posted == null || disposed) return;
    final rows = loadingState.peek().dataOrNull;
    if (rows == null) {
      if (acceptPosted(posted)) loadingState.value = Success([posted]);
      return;
    }
    if (oid != null) {
      if (!acceptPosted(posted)) return;
      rows.insert(hasUpTop && rows.isNotEmpty ? 1 : 0, posted);
    } else {
      final current = rows.firstWhereOrNull((row) => row.id == replyItem!.id);
      if (current == null || replyIndex(current.replies, posted) >= 0) return;
      _incrementCount();
      current
        ..count += 1
        ..replies.add(posted);
    }
    loadingState.notifyMutation();
  }

  /// An action can finish after a refresh, a reorder or another removal.
  /// Only the current instance (or its stable non-zero ID) may be removed.
  void onRemove(ReplyInfo root, ReplyInfo? child) {
    if (disposed) return;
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

  void onCheckReply(
    NavigatorState navigator,
    ReplyInfo replyInfo, {
    bool isManual = true,
  }) {
    checkReplyVisibility(
      navigator,
      replyInfo: replyInfo,
      biliSendCommAntifraud: _biliSendCommAntifraud,
      sourceId: sourceId,
      isManual: isManual,
    );
  }

  final _pin = ReplyPin();
  int get pinSubject => oid;

  Future<void> onToggleTop(ReplyInfo item) async {
    if (disposed) return;
    final actor = activeAccounts.main;
    final subject = pinSubject;
    final type = replyType;
    final result = await _pin.change(
      item,
      read: () =>
          !disposed &&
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
    if (result == null || disposed || !identical(actor, activeAccounts.main)) {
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
  void release() {
    _drafts.close();
    super.release();
  }
}
