import 'dart:async';

import 'package:pilinarafuture/domain/in_flight.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/models_new/msg/im_user_infos/datum.dart';
import 'package:pilinarafuture/runtime/view_model.dart';
import 'package:pilinarafuture/state/signals.dart';

enum ConversationOption { push, pin, mute, block }

typedef ConversationAccess = ({bool? push, bool blocked});

abstract interface class ConversationSource {
  bool get current;
  Future<LoadingState<List<ImUserInfosData>?>> user();
  Future<LoadingState<ConversationAccess>> access();
  Future<LoadingState<bool?>> pin();
  Future<LoadingState<bool?>> mute();
  Future<LoadingState<void>> update(ConversationOption option, bool enabled);
}

/// The two access fields share an initial read, but each switch commits
/// independently. Null means the server did not offer this option.
final class ConversationSettings extends ViewModel {
  ConversationSettings(this.source);
  final ConversationSource source;
  final userState = signal(LoadingState<List<ImUserInfosData>?>.loading());
  final _reads = InFlight<ConversationOption, void>();
  final _fields = {
    for (final item in ConversationOption.values)
      item: signal(LoadingState<bool?>.loading()),
  };
  final _saving = SetSignal(<ConversationOption>{});
  bool get _active => !disposed && source.current;
  ReadonlySignal<LoadingState<bool?>> operator [](ConversationOption option) =>
      _fields[option]!;
  bool saving(ConversationOption option) => _saving.contains(option);

  @override
  void initialize() {
    super.initialize();
    unawaited(getUserInfo());
    for (final item in ConversationOption.values) {
      if (item != .block) unawaited(load(item));
    }
  }

  Future<void> getUserInfo() async {
    if (!_active) return;
    final result = await source.user();
    if (_active) userState.value = result;
  }

  Future<void> load(ConversationOption option) {
    final key = option == .block ? ConversationOption.push : option;
    if (!_active || _fields[key]!.peek().isSuccess) return Future.value();
    return _reads.run(key, () async {
      if (key == .push) {
        final result = await source.access();
        if (!_active) return;
        switch (result) {
          case Success(:final response):
            _fields[ConversationOption.push]!.value = Success(response.push);
            _fields[ConversationOption.block]!.value = Success(
              response.blocked,
            );
          case Failure():
            _fields[ConversationOption.push]!.value = result;
          case Loading():
            break;
        }
      } else {
        final result = await (key == .pin ? source.pin() : source.mute());
        if (_active) _fields[key]!.value = result;
      }
    });
  }

  Future<Failure?> change(
    ConversationOption option,
    bool enabled, {
    Future<bool> Function()? confirm,
  }) async {
    final field = _fields[option]!;
    final previous = field.peek().dataOrNull;
    if (!_active ||
        previous == null ||
        previous == enabled ||
        !_saving.add(option)) {
      return null;
    }
    try {
      if (confirm != null && !await confirm()) return null;
      if (!_active) return null;
      final result = await source.update(option, enabled);
      if (!_active) return null;
      if (result case final Failure error) return error;
      if (result.isSuccess) field.value = Success(enabled);
      return null;
    } finally {
      _saving.remove(option);
    }
  }
}
