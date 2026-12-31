import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/balance.dart';
import 'package:pilinarafuture/features/accounts/application/coins.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/pages/video/pay_coins/view.dart';
import 'package:pilinarafuture/state/signals.dart';
import 'package:pilinarafuture/utils/platform_utils.dart';

mixin TripleMixin on GetxController, TickerProvider {
  // 是否点赞
  final Signal<bool> hasLike = signal(false);
  // 投币数量
  final Signal<num> coinNum = Signal<num>(0);
  // 是否投币
  bool get hasCoin => coinNum.value != 0;
  // 是否收藏
  final Signal<bool> hasFav = signal(false);

  bool get hasTriple => hasLike.value && hasCoin && hasFav.value;

  bool get isLogin;

  int get copyright;
  final _coins = CoinAction();
  Object? get coinTarget;
  Future<LoadingState<void>> sendCoins(CoinChoice choice);
  void showCoinResult(CoinChoice choice, LoadingState<void> result);
  CoinOffer _offer() => CoinOffer(
    given: coinNum.peek(),
    available: coinBalances.main.amount,
    hasCopyright: copyright != 2,
  );

  void actionCoinVideo(BuildContext context) {
    if (!isLogin || !activeAccounts.main.isLogin) {
      SmartDialog.showToast(
        tr(
          'pages.video.introduction.ugc.widgets.triple_mixin.showtoast_14a2c5dc',
        ),
      );
      return;
    }

    if (_offer().atLimit) {
      SmartDialog.showToast(
        tr(
          'pages.video.introduction.ugc.widgets.triple_mixin.showtoast_52f4b9c1',
        ),
      );
      return;
    }

    if (coinBalances.main.amount case final coins? when coins < 1) {
      SmartDialog.showToast(
        tr(
          'pages.video.introduction.ugc.widgets.triple_mixin.showtoast_54e5e114',
        ),
      );
      // return;
    }

    _coins.run(
      wallet: () => coinBalances.main,
      target: () => isClosed ? null : coinTarget,
      read: _offer,
      choose: (offer) => chooseCoins(context, offer),
      send: sendCoins,
      completed: showCoinResult,
    );
  }

  void actionTriple();
  void actionLikeVideo();

  // no need for pugv
  AnimationController? _tripleAnimCtr;
  Animation<double>? _tripleAnimation;

  AnimationController get tripleAnimCtr =>
      _tripleAnimCtr ??= AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 1200),
        reverseDuration: const Duration(milliseconds: 400),
      );

  Animation<double> get tripleAnimation => _tripleAnimation ??= tripleAnimCtr
      .drive(CurveTween(curve: Curves.easeInOut));

  Timer? _timer;

  void _cancelTimer() {
    _timer?.cancel();
    _timer = null;
  }

  bool get isTripling => _tripleAnimCtr?.status == .forward;

  static final _duration = PlatformUtils.isMobile
      ? const Duration(milliseconds: 200)
      : const Duration(milliseconds: 255);

  void onStartTriple() {
    _timer ??= Timer(_duration, () {
      HapticFeedback.lightImpact();
      if (hasTriple) {
        SmartDialog.showToast(
          tr(
            'pages.video.introduction.ugc.widgets.triple_mixin.showtoast_bfd946d8',
          ),
        );
      } else {
        tripleAnimCtr.forward().whenComplete(() {
          tripleAnimCtr.reset();
          actionTriple();
        });
      }
      _cancelTimer();
    });
  }

  void onCancelTriple([bool isTapUp = false]) {
    if (tripleAnimCtr.status == .forward) {
      tripleAnimCtr.reverse();
    } else if (_timer != null && _timer!.tick == 0) {
      _cancelTimer();
      if (isTapUp) {
        actionLikeVideo();
      }
    }
  }

  @override
  void onClose() {
    _cancelTimer();
    _tripleAnimCtr?.dispose();
    _tripleAnimCtr = null;
    super.onClose();
  }
}
