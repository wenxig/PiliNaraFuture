import 'package:dio/dio.dart' show CancelToken;
import 'package:flutter/foundation.dart' show protected;

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/dynamics/data/publishing.dart';
import 'package:pilinarafuture/http/transport/response.dart';
import 'package:pilinarafuture/models/dynamics/vote_model.dart';
import 'package:pilinarafuture/models_new/dynamic/dyn_reserve_info/data.dart';
import 'package:pilinarafuture/runtime/view_model.dart';
import 'package:pilinarafuture/state/signals.dart';

abstract class ScheduledEditor<D> extends ViewModel {
  ScheduledEditor(this.id, this._load, {DateTime? now})
    : now = now ?? DateTime.now();

  final int? id;
  final Future<LoadingState<D>> Function(int) _load;
  final DateTime now;
  late final end = now.copyWith(day: now.day + 90);
  final title = signal('');
  final revision = signal(0);
  final busy = signal(false);
  late final date = signal(initialDate);

  @protected
  DateTime get initialDate;

  @protected
  bool get valid => title.value.trim().isNotEmpty;

  bool get canSubmit => !disposed && !busy.value && valid;

  @protected
  bool restore(D data);

  @protected
  Future<LoadingState<D>> publish();

  Future<Failure?> load() async {
    final key = id;
    if (disposed || key == null || busy.peek()) return null;
    busy.value = true;
    try {
      final result = await _load(key);
      if (disposed) return null;
      if (result case Failure failure) return failure;
      if (result case Success(:final response) when restore(response)) {
        revision.value++;
        return null;
      }
      return malformedResponse();
    } finally {
      if (!disposed) busy.value = false;
    }
  }

  /// A repeated tap never starts a second write or consumes its result twice.
  Future<LoadingState<D>?> submit() async {
    if (!canSubmit) return null;
    busy.value = true;
    try {
      final result = await publish();
      return disposed ? null : result;
    } finally {
      if (!disposed) busy.value = false;
    }
  }

  DateTime? fromSeconds(int? seconds) {
    if (seconds == null || seconds <= 0 || seconds > 8640000000000) return null;
    return DateTime.fromMillisecondsSinceEpoch(seconds * 1000);
  }
}

final class ReservationEditor extends ScheduledEditor<ReserveInfoData> {
  ReservationEditor(
    int? id, {
    super.now,
    Future<LoadingState<ReserveInfoData>> Function(int) load =
        Publishing.loadReservation,
    this.save = Publishing.saveReservation,
  }) : super(id, load);

  final Future<LoadingState<int?>> Function(Reservation) save;
  final subType = signal(0);

  @override
  DateTime get initialDate => DateTime(now.year, now.month, now.day + 1, 20);

  @override
  bool restore(ReserveInfoData source) {
    final time = fromSeconds(source.livePlanStartTime);
    if (time == null || source.title == null) return false;
    title.value = source.title!;
    date.value = time;
    return true;
  }

  @override
  Future<LoadingState<ReserveInfoData>> publish() async {
    final draft = (
      id: id,
      title: title.peek(),
      subType: subType.peek(),
      startTime: date.peek().millisecondsSinceEpoch ~/ 1000,
    );
    final result = await save(draft);
    return switch (result) {
      Success(:final response) => Success(
        ReserveInfoData(
          id: response ?? id,
          title: draft.title,
          livePlanStartTime: draft.startTime,
        ),
      ),
      Failure error => error,
      _ => malformedResponse(),
    };
  }
}

/// One stable identity per option, even when earlier options are removed.
final class VoteChoice {
  VoteChoice([Option? original])
    : caption = signal(original?.optDesc ?? ''),
      image = signal<String?>(original == null ? '' : original.imgUrl);

  final Signal<String> caption;
  final Signal<String?> image;
  final uploading = signal(false);
  CancelToken? _request;

  Option snapshot() =>
      Option(optDesc: caption.peek(), imgUrl: image.peek())..cnt = 0;

  void _cancel() {
    _request?.cancel();
    _request = null;
  }
}

final class VoteEditor extends ScheduledEditor<VoteInfo> {
  VoteEditor(
    int? id, {
    super.now,
    Future<LoadingState<VoteInfo>> Function(int) load = Publishing.loadVote,
    this.save = Publishing.saveVote,
    this.publisher = Publishing.publisher,
    this.upload = Publishing.upload,
  }) : super(id, load);

  final Future<LoadingState<int?>> Function(VoteInfo) save;
  final int Function() publisher;
  final Future<LoadingState<String>> Function(String path, CancelToken token)
  upload;

  final desc = signal('');
  final type = signal(0);
  final options = ListSignal([VoteChoice(), VoteChoice()]);
  final choiceCnt = signal(1);
  static const minChoices = 2;
  static const maxChoices = 20;

  @override
  DateTime get initialDate =>
      DateTime(now.year, now.month, now.day + 1, now.hour, now.minute);

  @override
  bool get valid {
    final images = type.value == 1;
    return super.valid &&
        options.length >= minChoices &&
        options.every(
          (choice) =>
              !choice.uploading.value &&
              choice.caption.value.isNotEmpty &&
              (!images || choice.image.value?.isNotEmpty == true),
        );
  }

  @override
  bool restore(VoteInfo data) {
    final time = fromSeconds(data.endTime);
    if (time == null ||
        data.title == null ||
        data.options.length < minChoices) {
      return false;
    }
    _cancelUploads();
    title.value = data.title!;
    desc.value = data.desc ?? '';
    type.value =
        data.type ?? (data.options.first.imgUrl?.isNotEmpty == true ? 1 : 0);
    options.value = data.options.map(VoteChoice.new).toList();
    choiceCnt.value = (data.choiceCnt ?? 1).clamp(1, options.length);
    date.value = time;
    return true;
  }

  void addChoice() {
    if (!disposed && !busy.peek() && options.length < maxChoices) {
      options.add(VoteChoice());
    }
  }

  void removeChoice(VoteChoice option) {
    if (disposed || busy.peek() || options.length <= minChoices) return;
    if (!options.remove(option)) return;
    option._cancel();
    if (choiceCnt.peek() > options.length) choiceCnt.value = options.length;
  }

  Future<Failure?> uploadImage(VoteChoice option, String path) async {
    if (disposed || busy.peek() || !options.contains(option)) return null;
    option._cancel();
    final request = option._request = CancelToken();
    option.uploading.value = true;
    try {
      final result = await upload(path, request);
      if (disposed || request.isCancelled) return null;
      if (result case Failure error) return error;
      if (result case Success(:final response)) option.image.value = response;
      return null;
    } finally {
      if (!disposed && identical(option._request, request)) {
        option._request = null;
        option.uploading.value = false;
      }
    }
  }

  void _cancelUploads() {
    for (final option in options.peek()) {
      option._cancel();
    }
  }

  @override
  void release() {
    _cancelUploads();
    super.release();
  }

  @override
  Future<LoadingState<VoteInfo>> publish() async {
    final vote = VoteInfo(
      title: title.peek(),
      desc: desc.peek(),
      type: type.peek(),
      duration: date.peek().difference(now).inSeconds,
      options: options.peek().map((choice) => choice.snapshot()).toList(),
      onlyFansLevel: 0,
      choiceCnt: choiceCnt.peek(),
      votePublisher: publisher(),
      voteId: id,
    );
    final result = await save(vote);
    return switch (result) {
      Success(:final response) => Success(vote..voteId = response ?? id),
      Failure error => error,
      _ => malformedResponse(),
    };
  }
}
