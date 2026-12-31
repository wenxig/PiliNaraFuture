import 'package:get/get.dart' show GetLifeCycleBase;

import 'package:pilinarafuture/features/accounts/application/profile.dart';
import 'package:pilinarafuture/state/signals.dart';

mixin ProfileListener on GetLifeCycleBase {
  EffectCleanup? _listener;

  AccountProfile get profile => mainProfile;

  void onChangeAccount(bool isLogin);

  @override
  void onInit() {
    super.onInit();
    _listener = profile.isLogin.listenChanges(onChangeAccount);
  }

  @override
  void onClose() {
    _listener?.call();
    _listener = null;
    super.onClose();
  }
}
