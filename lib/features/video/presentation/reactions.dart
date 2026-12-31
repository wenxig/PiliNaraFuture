import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/balance.dart';
import 'package:pilinarafuture/features/accounts/application/coins.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/pages/video/pay_coins/view.dart';
import 'package:pilinarafuture/state/signals.dart';

mixin TripleMixin {
  bool get favoriteActive;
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
      target: () => favoriteActive ? coinTarget : null,
      read: _offer,
      choose: (offer) => chooseCoins(context, offer),
      send: sendCoins,
      completed: showCoinResult,
    );
  }

  void actionTriple();
  void actionLikeVideo();

  // no need for pugv
}
