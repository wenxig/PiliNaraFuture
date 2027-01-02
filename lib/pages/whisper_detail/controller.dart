import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:fixnum/fixnum.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/messages/application/history.dart';
import 'package:pilinarafuture/features/messages/data/thread.dart';
import 'package:pilinarafuture/grpc/bilibili/im/interfaces/v1.pb.dart';
import 'package:pilinarafuture/grpc/bilibili/im/type.pb.dart';
import 'package:pilinarafuture/http/observe_load.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/observability/report.dart';
import 'package:pilinarafuture/presentation/page_model.dart';
import 'package:pilinarafuture/routes/_session/whisper-detail/input.dart';
import 'package:pilinarafuture/state/signals.dart';
import 'package:pilinarafuture/utils/extension/scroll_controller_ext.dart';

enum SendPhase { picking, uploading, sending }

typedef SelectedPhoto = ({String path, Future<void> Function()? release});

/// Read requests are owned by the page. A send owns the complete sequence
/// from picking an image through delivery, including temporary-file cleanup.
final class WhisperDetailController extends ListPageModel<RspSessionMsg, Msg> {
  WhisperDetailController(this.input, {ThreadSource? source, this.onReadFailed})
    : source = source ?? ThreadRequests(input.talkerId);

  final Conversation input;
  final ThreadSource source;
  final void Function(Failure error)? onReadFailed;
  final history = MessageHistory();
  final phase = signal<SendPhase?>(null);
  CancelToken? _upload;
  bool manual = false;
  bool get current => !disposed && source.current;
  static const _cancelled = Failure(null, kind: FailureKind.cancelled);

  @override
  void initialize() {
    super.initialize();
    unawaited(queryData());
  }

  @override
  void release() {
    _upload?.cancel();
    super.release();
  }

  @override
  Future<LoadingState<RspSessionMsg>> customGetData() async {
    if (!current) return _cancelled;
    final result = await source.read(page == 1 ? null : history.cursor);
    return current ? result : _cancelled;
  }

  @override
  List<Msg> getDataList(RspSessionMsg response) {
    final items = history.append(response, refresh: page == 1);
    isEnd = history.ended;
    manual = !isEnd && items.isEmpty;
    if (MessageHistory.acknowledgement(response) case final seq?) {
      unawaited(_acknowledge(seq));
    }
    return items;
  }

  @override
  bool consumeFilteredPage(RspSessionMsg response) => !isEnd;

  @override
  bool get hasFooter => true;

  @override
  void onPaginationFailure(Failure error) {
    manual = true;
    loadingState.notifyMutation();
  }

  Future<void> _acknowledge(Int64 seq) async {
    if (!current) return;
    final result = await source.acknowledge(seq);
    if (current && result is Failure) onReadFailed?.call(result);
  }

  @override
  Future<void> onRefresh() {
    if (!current) return Future.value();
    scrollController.jumpToTop();
    return super.onRefresh();
  }

  Future<LoadingState<void>> onReport(
    Msg row,
    int reason,
    String description,
  ) => current
      ? source.report(row, reason, description)
      : Future.value(_cancelled);

  Future<LoadingState<void>> sendText(String message) => _send(
    () async => (
      type: MsgType.EN_MSG_TYPE_TEXT,
      body: jsonEncode({'content': message}),
    ),
  );

  Future<LoadingState<void>> recall(Msg row) {
    if (row.msgKey == Int64.ZERO ||
        row.senderUid.toInt() != source.sender ||
        history.recalled(row)) {
      return Future.value(_cancelled);
    }
    return _send(
      () async => (
        type: MsgType.EN_MSG_TYPE_DRAW_BACK,
        body: row.msgKey.toString(),
      ),
      recallKey: row.msgKey,
    );
  }

  Future<LoadingState<void>> sendImage(
    Future<SelectedPhoto?> Function() pick,
  ) => _send(() async {
    final image = await pick();
    if (image == null) throw _cancelled;
    try {
      if (!current) throw _cancelled;
      final token = _upload = CancelToken();
      phase.value = .uploading;
      final response = await source.photo(image.path, token);
      return response.data;
    } finally {
      _upload = null;
      await image.release?.call();
    }
  }, picking: true);

  Future<LoadingState<void>> _send(
    Future<OutgoingMessage> Function() prepare, {
    bool picking = false,
    Int64? recallKey,
  }) async {
    final receiver = input.mid;
    if (!current || receiver == null || phase.peek() != null) return _cancelled;
    if (source.sender == null) {
      return Failure(tr('pages.whisper_detail.controller.showtoast_48144f96'));
    }
    phase.value = picking ? .picking : .sending;
    try {
      final message = await prepare();
      if (!current) return _cancelled;
      phase.value = .sending;
      final result = await observeLoad(
        Operation.messageSend,
        () => source.post(receiver, message),
      );
      if (!current) return _cancelled;
      if (result.isSuccess) {
        if (recallKey != null) {
          history.confirmRecall(recallKey);
          loadingState.notifyMutation();
        } else {
          unawaited(onRefresh());
        }
      }
      return result;
    } on Failure catch (error) {
      return current ? error : _cancelled;
    } catch (_) {
      return current
          ? Failure(tr('messages.failed'), kind: FailureKind.unavailable)
          : _cancelled;
    } finally {
      if (!disposed) phase.value = null;
    }
  }
}
