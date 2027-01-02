import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/balance.dart';
import 'package:pilinarafuture/features/accounts/application/coins.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/features/video/application/reactions.dart';
import 'package:pilinarafuture/features/video/presentation/coins.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/state/signals.dart';

mixin TripleMixin {
  bool get favoriteActive;
  Object? get reactionOwner => coinTarget;
  late final reactions = Reactions(
    owner: () {
      if (!favoriteActive) return null;
      final content = reactionOwner;
      return content == null ? null : (activeAccounts.revision, content);
    },
    wallet: () => coinBalances.main,
    onChange: updateReactions,
  );
  Signal<bool> get hasLike => reactions.liked;
  Signal<num> get coinNum => reactions.given;
  Signal<bool> get hasFav => reactions.saved;
  bool get hasCoin => coinNum.value != 0;
  bool get hasTriple => hasLike.value && hasCoin && hasFav.value;
  void updateReactions(ReactionDelta delta);

  Future<void> react(
    ReactionAction action,
    Future<LoadingState<ReactionReceipt>> Function() send,
  ) async {
    if (!favoriteActive) return;
    if (!isLogin) {
      SmartDialog.showToast(
        tr('pages.video.introduction.ugc.controller.showtoast_14a2c5dc'),
      );
      return;
    }
    final triple = action == ReactionAction.triple;
    if (triple && hasTriple) {
      SmartDialog.showToast(
        tr('pages.video.introduction.ugc.controller.showtoast_d424f8d1'),
      );
      return;
    }
    await reactions.send(
      action,
      request: send,
      tripleCoins: triple && copyright == 2 ? 1 : 2,
      completed: (result) {
        if (result case Success(:final response)) {
          final message = response.message;
          if (triple) {
            SmartDialog.showToast(
              hasTriple
                  ? tr(
                      'pages.video.introduction.ugc.controller.showtoast_dc3a40a6',
                    )
                  : !hasCoin
                  ? tr(
                      'pages.video.introduction.ugc.controller.showtoast_d5ccb826',
                    )
                  : tr('video.triple.partial'),
            );
          } else if (message != null && message.isNotEmpty) {
            SmartDialog.showToast(message);
          }
        } else {
          result.toast();
        }
      },
    );
  }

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
    }

    _coins.run(
      wallet: () => coinBalances.main,
      target: () => favoriteActive && coinTarget != null
          ? (activeAccounts.revision, coinTarget)
          : null,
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
