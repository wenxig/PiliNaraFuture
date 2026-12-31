import 'package:pilinarafuture/features/accounts/application/profile.dart';
import 'package:pilinarafuture/runtime/view_model.dart';
import 'package:pilinarafuture/state/signals.dart';

mixin ProfileBinding on ViewModel {
  EffectCleanup? _listener;

  AccountProfile get profile => mainProfile;

  void onChangeAccount(bool isLogin);

  @override
  void initialize() {
    super.initialize();
    _listener = profile.isLogin.listenChanges(onChangeAccount);
  }

  @override
  void release() {
    _listener?.call();
    _listener = null;
    super.release();
  }
}
