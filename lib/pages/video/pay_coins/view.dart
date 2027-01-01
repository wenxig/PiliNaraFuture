import 'dart:math' show max;
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/common/assets.dart';
import 'package:pilinarafuture/common/widgets/scroll_physics.dart'
    show tabBarScrollPhysics;
import 'package:pilinarafuture/design/image_dimensions.dart';
import 'package:pilinarafuture/design/motion/tokens.dart';
import 'package:pilinarafuture/design/press_target.dart';
import 'package:pilinarafuture/design/route_result.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/coins.dart';
import 'package:pilinarafuture/http/user.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/pages/common/publish/publish_route.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/state/signals.dart';
import 'package:pilinarafuture/utils/extension/num_ext.dart';
import 'package:pilinarafuture/utils/extension/size_ext.dart';
import 'package:pilinarafuture/utils/extension/widget_ext.dart';
import 'package:pilinarafuture/utils/storage_pref.dart';

Future<CoinChoice?> chooseCoins(
  BuildContext context,
  CoinOffer offer, {
  Future<LoadingState<int>> Function() experience = UserHttp.coinTodayExp,
}) => Navigator.of(context).push<CoinChoice>(
  PublishRoute<CoinChoice>(
    pageBuilder: (_, _, _) => _CoinChooser(offer, experience),
    motion: PublishMotion.fade,
  ),
);

class _CoinChooser extends StatefulWidget {
  const _CoinChooser(this.offer, this.experience);
  final CoinOffer offer;
  final Future<LoadingState<int>> Function() experience;
  @override
  State<_CoinChooser> createState() => _CoinChooserState();
}

class _CoinChooserState extends State<_CoinChooser>
    with TickerProviderStateMixin {
  late final _hasCopyright = widget.offer.hasCopyright;
  late final num? _coins = widget.offer.available;
  late final _coinWithLike = signal(
    widget.offer.allowLike && Pref.coinWithLike,
  );
  final _pageIndex = signal(0);
  final _todayExp = signal<int?>(null);
  CoinChoice? _payment;
  bool get _isPaying => _payment != null;
  bool _reduced = false;
  bool _finished = false;
  PageController? _controller;
  static const _thunderImages = [
    Assets.thunder1,
    Assets.thunder2,
    Assets.thunder3,
  ];
  static const _total = Duration(milliseconds: 400);
  late final _checkout = AnimationController(vsync: this, duration: _total);
  late final _pulse = AnimationController(
    vsync: this,
    duration: AppMotion.press,
  );
  late final _scaleAnim = _pulse.drive(
    TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween(
          begin: 1.0,
          end: 1.1,
        ).chain(CurveTween(curve: AppMotion.out)),
        weight: 1,
      ),
      TweenSequenceItem(
        tween: Tween(
          begin: 1.1,
          end: 1.0,
        ).chain(CurveTween(curve: AppMotion.out)),
        weight: 1,
      ),
    ]),
  );

  Animation<Offset> _bounce(double start) {
    const high = Offset(0, -.2);
    return _checkout.drive(
      TweenSequence<Offset>([
        TweenSequenceItem(
          tween: Tween(
            begin: Offset.zero,
            end: high,
          ).chain(CurveTween(curve: AppMotion.move)),
          weight: 1,
        ),
        TweenSequenceItem(
          tween: Tween(
            begin: high,
            end: Offset.zero,
          ).chain(CurveTween(curve: AppMotion.move)),
          weight: 1,
        ),
      ]).chain(CurveTween(curve: Interval(start, start + .25))),
    );
  }

  late final _gestureSlide = _bounce(0);
  late final _boxAnim = _bounce(.25);
  late final _coinSlideAnim = _checkout.drive(
    Tween(
      begin: Offset.zero,
      end: const Offset(0, -2),
    ).chain(CurveTween(curve: const Interval(.25, .75, curve: AppMotion.out))),
  );
  late final _coinFadeAnim = _checkout.drive(
    Tween(
      begin: 1.0,
      end: 0.0,
    ).chain(CurveTween(curve: const Interval(.75, 1, curve: AppMotion.out))),
  );

  bool _canPay(int index) => widget.offer.accepts(index + 1);
  String _getPayImage(int index, bool canPay) {
    if (!canPay) {
      return Assets.notEnough;
    }
    return index == 0 ? Assets.mario : Assets.gunSister;
  }

  Color _getPayFilter(int index) =>
      _canPay(index) ? Colors.transparent : const Color(0x66000000);

  @override
  void initState() {
    super.initState();
    if (_hasCopyright) {
      _controller = PageController(viewportFraction: 0.30);
    }

    WidgetsBinding.instance.addPostFrameCallback((_) => _scale());
    _fetchTodayExp();
  }

  Future<void> _fetchTodayExp() async {
    final res = await widget.experience();
    if (res is Success<int> && mounted) {
      _todayExp.value = res.data;
    }
  }

  @override
  void dispose() {
    _checkout.dispose();
    _pulse.dispose();
    _controller?.dispose();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduced = MediaQuery.disableAnimationsOf(context);
    if (_reduced) {
      _pulse.reset();
      if (_checkout.isAnimating) {
        _checkout.stop();
        WidgetsBinding.instance.addPostFrameCallback((_) => _finish());
      }
    }
  }

  void _scale() {
    if (mounted && !_reduced && !_isPaying) _pulse.forward(from: 0);
  }

  void _onScroll(int index) {
    if (_reduced) {
      _controller?.jumpToPage(index);
    } else {
      _controller?.animateToPage(
        index,
        duration: AppMotion.standard,
        curve: AppMotion.out,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final isPortrait = size.isPortrait;
    return AbsorbPointer(
      absorbing: _isPaying,
      child: DefaultTextStyle(
        style: TextTheme.of(context).bodyMedium!,
        child: isPortrait
            ? _buildBody(isPortrait)
            : _buildBody(isPortrait).constraintWidth(
                constraints: BoxConstraints(
                  maxWidth: math.min(525, size.width * 0.6),
                ),
              ),
      ),
    );
  }

  Widget _buildCoinWidget(int index, double factor) {
    final filter = _getPayFilter(index);
    final boxSize = 70 + (factor * 30);
    final coinSize = 35 + (factor * 15);
    return Stack(
      alignment: .center,
      clipBehavior: .none,
      children: [
        SlideTransition(
          position: _boxAnim,
          child: Image.asset(
            Assets.payBox,
            color: filter,
            width: boxSize,
            height: boxSize,
            cacheWidth: 100.cacheSize(context),
            colorBlendMode: .srcATop,
          ),
        ),
        SlideTransition(
          position: _coinSlideAnim,
          child: FadeTransition(
            opacity: _coinFadeAnim,
            child: Image.asset(
              height: coinSize,
              width: coinSize,
              cacheWidth: 50.cacheSize(context),
              color: filter,
              colorBlendMode: .srcATop,
              index == 0 ? Assets.coinsOne : Assets.coinsTwo,
            ),
          ),
        ),
      ],
    );
  }

  Widget _build22() {
    final index = _pageIndex.value;
    final canPay = _canPay(index);
    final payImg = _getPayImage(index, canPay);
    return Semantics(
      button: true,
      enabled: canPay,
      label: tr(index == 0 ? 'coins.giveOne' : 'coins.giveTwo'),
      child: Listener(
        onPointerCancel: (_) => _cancelDrag(),
        child: GestureDetector(
          onTap: canPay ? _onPayCoin : null,
          onVerticalDragStart: canPay
              ? (e) {
                  _isHorizontal = false;
                  _onDragDown(e);
                }
              : null,
          onVerticalDragUpdate: canPay ? _onDragUpdate : null,
          onVerticalDragEnd: canPay ? _onDragEnd : null,
          onVerticalDragCancel: canPay
              ? () {
                  if (!_isHorizontal) _cancelDrag();
                }
              : null,
          behavior: HitTestBehavior.opaque,
          child: ScaleTransition(
            scale: _scaleAnim,
            child: SlideTransition(
              position: _gestureSlide,
              child: SizedBox(
                width: 110,
                height: 155,
                child: Image.asset(
                  payImg,
                  width: 110,
                  height: 155,
                  cacheWidth: 110.cacheSize(context),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBody(bool isV) => Stack(
    clipBehavior: Clip.none,
    alignment: Alignment.center,
    children: [
      if (_payment?.count == 2 && !_reduced)
        AnimatedBuilder(
          animation: _checkout,
          builder: (_, _) {
            final index = ((_checkout.value - .25) * 24).floor();
            if (index < 0 || index >= _thunderImages.length) {
              return const SizedBox.shrink();
            }
            return Image.asset(_thunderImages[index]);
          },
        ),
      Align(
        alignment: Alignment.bottomCenter,
        child: Listener(
          behavior: HitTestBehavior.opaque,
          child: SingleChildScrollView(
            reverse: true,
            clipBehavior: Clip.none,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (_hasCopyright)
                  Stack(
                    clipBehavior: Clip.none,
                    alignment: Alignment.center,
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 28),
                        child: SizedBox(
                          height: 100,
                          child: PageView(
                            physics: tabBarScrollPhysics,
                            controller: _controller,
                            onPageChanged: (index) {
                              _scale();
                              _pageIndex.value = index;
                            },
                            children: List.generate(2, (index) {
                              return ListenableBuilder(
                                listenable: _controller!,
                                builder: (context, child) {
                                  double factor = index == 0 ? 1 : 0;
                                  if (_controller!
                                      .position
                                      .hasContentDimensions) {
                                    factor =
                                        1 - (_controller!.page! - index).abs();
                                  }
                                  return SignalBuilder(
                                    builder: (_) {
                                      if (_pageIndex.value != index &&
                                          _isPaying) {
                                        return const SizedBox.shrink();
                                      }
                                      return _buildCoinWidget(index, factor);
                                    },
                                  );
                                },
                              );
                            }),
                          ),
                        ),
                      ),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: SignalBuilder(
                          builder: (_) {
                            final index = _pageIndex.value;
                            if (_isPaying) {
                              return const SizedBox.shrink();
                            }
                            return PressTarget(
                              onTap: index == 0 ? null : () => _onScroll(0),
                              behavior: HitTestBehavior.opaque,
                              child: Padding(
                                padding: const EdgeInsets.only(left: 12),
                                child: Image.asset(
                                  width: 16,
                                  height: 28,
                                  index == 0 ? Assets.leftDisable : Assets.left,
                                  cacheWidth: 16.cacheSize(context),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                      Align(
                        alignment: Alignment.centerRight,
                        child: SignalBuilder(
                          builder: (_) {
                            final index = _pageIndex.value;
                            if (_isPaying) {
                              return const SizedBox.shrink();
                            }
                            return PressTarget(
                              behavior: HitTestBehavior.opaque,
                              onTap: index == 1 ? null : () => _onScroll(1),
                              child: Padding(
                                padding: const EdgeInsets.only(right: 12),
                                child: Image.asset(
                                  width: 16,
                                  height: 28,
                                  index == 1
                                      ? Assets.rightDisable
                                      : Assets.right,
                                  cacheWidth: 16.cacheSize(context),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  )
                else
                  Center(
                    child: SizedBox(height: 100, child: _buildCoinWidget(0, 1)),
                  ),
                if (isV)
                  const SizedBox(height: 25)
                else
                  const SizedBox(height: 10),
                if (_hasCopyright)
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onHorizontalDragStart: (e) {
                      _isHorizontal = true;
                      _onDragDown(e);
                    },
                    onHorizontalDragUpdate: _onDragUpdate,
                    onHorizontalDragEnd: _onDragEnd,
                    onHorizontalDragCancel: () {
                      if (_isHorizontal) _cancelDrag();
                    },
                    child: Center(
                      child: SignalBuilder(builder: (_) => _build22()),
                    ),
                  )
                else
                  Center(child: _build22()),
                if (_coins != null || (widget.offer.given > 0)) ...[
                  const SizedBox(height: 10),
                  Center(
                    child: Text(
                      '${_coins != null ? tr('pages.video.pay_coins.view.text_9f7d3e54', [max(0.0, _coins.toDouble().toPrecision(1))]) : ''}${(widget.offer.given > 0) ? tr('pages.video.pay_coins.view.text_be35a202', [_coins != null ? '，' : '']) : ''}',
                      style: const TextStyle(color: Colors.white, fontSize: 13),
                    ),
                  ),
                ],
                SignalBuilder(
                  builder: (_) {
                    final todayExp = _todayExp.value;
                    if (todayExp == null) return const SizedBox.shrink();
                    final gainExp = (_pageIndex.value + 1) * 10;
                    return Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Center(
                        child: Text(
                          tr('pages.video.pay_coins.view.text_9bcc6139', [
                            gainExp,
                            todayExp,
                          ]),
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.75),
                            fontSize: 12,
                          ),
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 10),
                Stack(
                  clipBehavior: Clip.none,
                  alignment: Alignment.centerLeft,
                  children: [
                    if (widget.offer.allowLike)
                      PressTarget(
                        onTap: () {
                          final newVal = !_coinWithLike.value;
                          _coinWithLike.value = newVal;
                          prefs.write(K.coinWithLike.to(newVal));
                        },
                        behavior: HitTestBehavior.opaque,
                        child: FractionallySizedBox(
                          widthFactor: .45,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const SizedBox(width: 12),
                              SignalBuilder(
                                builder: (_) => Icon(
                                  _coinWithLike.value
                                      ? Icons.check_box_outlined
                                      : Icons.check_box_outline_blank,
                                  size: 20,
                                  color: Colors.white,
                                ),
                              ),
                              Flexible(
                                child: Text(
                                  tr(
                                    'pages.video.pay_coins.view.text_84f2ec30',
                                  ),
                                  style: const TextStyle(color: Colors.white),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    Center(
                      child: Semantics(
                        button: true,
                        label: MaterialLocalizations.of(context)
                            .closeButtonLabel,
                        child: PressTarget(
                          onTap: () => finishRoute(context),
                          behavior: HitTestBehavior.opaque,
                          child: SizedBox(
                            width: 30,
                            height: 30,
                            child: Image.asset(
                              Assets.panelClose,
                              width: 30,
                              height: 30,
                              cacheWidth: 30.cacheSize(context),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(
                  height:
                      (isV ? 50 : 10) +
                      MediaQuery.viewPaddingOf(context).bottom,
                ),
              ],
            ),
          ),
        ),
      ),
    ],
  );

  late bool _isHorizontal = true;
  DragStartDetails? _downPos;
  double _distance = 0;
  void _onDragDown(DragStartDetails detail) {
    _downPos = detail;
    _distance = 0;
  }

  void _cancelDrag() => _downPos = null;

  void _onDragUpdate(DragUpdateDetails e) {
    if (_downPos == null) return;
    final delta = e.globalPosition - _downPos!.globalPosition;
    _distance = _isHorizontal ? delta.dx : delta.dy;
  }

  void _onDragEnd(DragEndDetails _) {
    if (_downPos == null || _isPaying) return;
    _downPos = null;
    if (_isHorizontal) {
      if (_distance.abs() >= 20) _onScroll(_distance > 0 ? 0 : 1);
    } else if (_distance <= -20) {
      _onPayCoin();
    }
  }

  Future<void> _onPayCoin() async {
    final index = _pageIndex.peek();
    if (_isPaying || !_canPay(index)) return;
    setState(() => _payment = (count: index + 1, like: _coinWithLike.peek()));
    _controller?.jumpToPage(index);
    if (!_reduced) {
      try {
        await _checkout.forward().orCancel;
      } on TickerCanceled {
        return;
      }
    }
    _finish();
  }

  void _finish() {
    if (!mounted || _finished || _payment == null) return;
    _finished = true;
    if (!finishRoute(context, _payment)) {
      // A newer route may have taken focus during the animation. Do not
      // complete that route or leave a disabled chooser under it.
      _checkout.reset();
      setState(() {
        _payment = null;
        _finished = false;
      });
    }
  }
}
