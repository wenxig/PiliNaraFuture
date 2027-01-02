import 'dart:async';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/profile.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/common/member/profile_type.dart';
import 'package:pilinarafuture/models_new/account_myinfo/data.dart';
import 'package:pilinarafuture/runtime/view_model.dart';
import 'package:pilinarafuture/state/signals.dart';
import 'package:pilinarafuture/utils/accounts/account.dart';

/// One edit at a time. Profile cache updates after an acknowledged command
/// belong to the login, even if the initiating dialog has already closed.
final class ProfileEditor extends ViewModel {
  ProfileEditor({
    required this._profile,
    required this._accounts,
    required this._read,
    required this._save,
    this.avatarDelay = const Duration(milliseconds: 500),
  }) : _account = _accounts.main;

  final AccountProfile _profile;
  final AccountSelection _accounts;
  final Account _account;
  final Future<LoadingState<AccountMyInfoData>> Function() _read;
  final Future<LoadingState<void>> Function(ProfileType, String) _save;
  final Duration avatarDelay;
  final state = signal(LoadingState<AccountMyInfoData>.loading());
  final busy = signal(false);
  EffectCleanup? _detach;
  bool _expired = false;
  bool get _sameSession =>
      !_expired && identical(_account, _accounts.main) && _account.isLogin;
  bool get active => !disposed && _sameSession;
  static const _cancelled = Failure(null, kind: FailureKind.cancelled);

  @override
  void initialize() {
    super.initialize();
    _detach = _profile.isLogin.listenChanges((_) {
      if (!_sameSession) {
        _expired = true;
        state.value = Failure(
          tr('pages.member_profile.view.showtoast_4b746560'),
        );
      }
    });
    unawaited(load());
  }

  @override
  void release() {
    _detach?.call();
    super.release();
  }

  Future<void> load() async {
    if (busy.peek() || disposed) return;
    if (!_sameSession) {
      state.value = Failure(tr('pages.member_profile.view.showtoast_4b746560'));
      return;
    }
    busy.value = true;
    state.value = LoadingState.loading();
    try {
      await _refresh();
    } finally {
      if (!disposed) busy.value = false;
    }
  }

  Future<void> _refresh() async {
    final result = await _read();
    if (!active) return;
    state.value = result;
    if (result case Success(:final response)) {
      await _profile.updateIdentity(
        _account,
        name: response.name,
        avatar: response.face,
      );
    }
  }

  Future<LoadingState<void>> _run(
    Future<LoadingState<void>> Function(AccountMyInfoData current) command,
  ) async {
    final current = state.peek().dataOrNull;
    if (!active || busy.peek() || current == null) return _cancelled;
    busy.value = true;
    try {
      final result = await command(current);
      return active ? result : _cancelled;
    } finally {
      if (!disposed) busy.value = false;
    }
  }

  Future<LoadingState<void>> edit(ProfileType field, String value) =>
      _run((current) async {
        if (field == .uname && !current.canRename) {
          return Failure(tr('pages.member_profile.view.showtoast_54e5e114'));
        }
        final edited = current.edited(field, value);
        final result = await _save(field, value);
        if (result.isSuccess && _sameSession) {
          if (!disposed) state.value = Success(edited);
          if (field == .uname) {
            await _profile.updateIdentity(
              _account,
              name: value,
              spent: AccountMyInfoData.renameCost,
            );
          }
        }
        return result;
      });

  Future<LoadingState<void>> avatar(
    Future<LoadingState<void>?> Function(bool Function() active)
    chooseAndUpload,
  ) => _run((_) async {
    final result = await chooseAndUpload(() => active) ?? _cancelled;
    if (result.isSuccess && active) {
      // The upload acknowledges before the profile endpoint changes.
      await Future<void>.delayed(avatarDelay);
      if (active) await _refresh();
    }
    return result;
  });
}
