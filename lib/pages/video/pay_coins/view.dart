import 'dart:async';
import 'dart:math' as math;
import 'dart:math' show max;

import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/common/app_motion.dart';
import 'package:pilinarafuture/common/assets.dart';
import 'package:pilinarafuture/common/widgets/scroll_physics.dart'
    show tabBarScrollPhysics;
import 'package:pilinarafuture/design/image_dimensions.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/balance.dart';
import 'package:pilinarafuture/http/user.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/pages/common/publish/publish_route.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/state/signals.dart';
import 'package:pilinarafuture/utils/extension/num_ext.dart';
import 'package:pilinarafuture/utils/extension/size_ext.dart';
import 'package:pilinarafuture/utils/extension/widget_ext.dart';
import 'package:pilinarafuture/utils/storage_pref.dart';

typedef OnPayCoin = Function(int coin, bool coinWithLike);

class PayCoinsPage extends StatefulWidget {
  const PayCoinsPage({
    super.key,
    required this.onPayCoin,
    required this.hasCoin,
    required this.hasCopyright,
    this.showCoinWithLike = true,
  });

  final OnPayCoin onPayCoin;
  final bool hasCoin;
  final bool hasCopyright;
  final bool showCoinWithLike;

  @override
  State<PayCoinsPage> createState() => _PayCoinsPageState();

  static void toPayCoinsPage({
    required OnPayCoin onPayCoin,
    required bool hasCoin,
    required bool hasCopyright,
    bool showCoinWithLike = true,
  }) {
    Get.key.currentState!.push(
      PublishRoute(
        pageBuilder: (buildContext, animation, secondaryAnimation) {
          return PayCoinsPage(
            onPayCoin: onPayCoin,
            hasCoin: hasCoin,
            hasCopyright: hasCopyright,
            showCoinWithLike: showCoinWithLike,
          );
        },
        motion: PublishMotion.fade,
      ),
    );
  }
}

class _PayCoinsPageState extends State<PayCoinsPage>
    with TickerProviderStateMixin {
  late final _key = GlobalKey();
  late final _hasCopyright = widget.hasCopyright;
  late bool _isPaying = false;
  PageController? _controller;
  late final Signal<bool> _coinWithLike = signal(
    (widget.showCoinWithLike && Pref.coinWithLike),
  );
  late final Signal<int> _pageIndex = signal(0);

  late final AnimationController _slide22Controller;
  late final Animation<Offset> _slide22Anim;
  late final AnimationController _scale22Controller;
  late final AnimationController _coinController;
  late final Animation<Offset> _coinSlideAnim;
  late final Animation<double> _coinFadeAnim;
  late final AnimationController _boxAnimController;
  late final Animation<Offset> _boxAnim;

  Timer? _timer;
  late final Signal<int> _thunderIndex = signal(-1);
  static const List<String> _thunderImages = [
    Assets.thunder1,
    Assets.thunder2,
    Assets.thunder3,
  ];
  void _cancelTimer() {
    _timer?.cancel();
    _timer = null;
  }

  final num? _coins = coinBalances.main.amount;
  final Signal<int?> _todayExp = Signal<int?>(null);

  bool _canPay(int index) {
    if (index == 1 && widget.hasCoin) {
      return false;
    }
    if (_coins == null || _coins >= 1 + index) {
      return true;
    }
    return false;
  }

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

    _slide22Controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 50),
    );
    _slide22Anim = _slide22Controller.drive(
      Tween<Offset>(
        begin: Offset.zero,
        end: const Offset(0.0, -0.2),
      ).chain(CurveTween(curve: AppMotion.move)),
    );
    _scale22Controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 50),
      lowerBound: 1.0,
      upperBound: 1.1,
    );
    _coinController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _coinSlideAnim = _coinController.drive(
      Tween<Offset>(
        begin: Offset.zero,
        end: const Offset(0.0, -2.0),
      ).chain(
        CurveTween(curve: const Interval(0.0, 2 / 3, curve: AppMotion.out)),
      ),
    );
    _coinFadeAnim = _coinController.drive(
      Tween<double>(
        begin: 1.0,
        end: 0.0,
      ).chain(
        CurveTween(curve: const Interval(2 / 3, 1.0, curve: AppMotion.out)),
      ),
    );
    _boxAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 50),
    );
    _boxAnim = _boxAnimController.drive(
      Tween<Offset>(
        begin: Offset.zero,
        end: const Offset(0.0, -0.2),
      ).chain(CurveTween(curve: AppMotion.move)),
    );

    WidgetsBinding.instance.addPostFrameCallback(_scale);
    _fetchTodayExp();
  }

  Future<void> _fetchTodayExp() async {
    final res = await UserHttp.coinTodayExp();
    if (res is Success<int> && mounted) {
      _todayExp.value = res.data;
    }
  }

  @override
  void dispose() {
    _cancelTimer();
    _slide22Controller.dispose();
    _scale22Controller.dispose();
    _coinController.dispose();
    _boxAnimController.dispose();
    _controller?.dispose();
    super.dispose();
  }

  void _scale([_]) {
    if (!mounted || MediaQuery.disableAnimationsOf(context)) return;
    _scale22Controller
        .animateTo(_scale22Controller.upperBound, curve: AppMotion.out)
        .then((_) {
          if (mounted) {
            _scale22Controller.animateBack(
              _scale22Controller.lowerBound,
              curve: AppMotion.out,
            );
          }
        });
  }

  void _onScroll(int index) {
    _controller?.animateToPage(
      index,
      duration: const Duration(milliseconds: 200),
      curve: Curves.ease,
    );
    _scale();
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
    return Listener(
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
          scale: _scale22Controller,
          child: SlideTransition(
            position: _slide22Anim,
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
    );
  }

  Widget _buildBody(bool isV) => Stack(
    key: _key,
    clipBehavior: Clip.none,
    alignment: Alignment.center,
    children: [
      if (_hasCopyright)
        SignalBuilder(
          builder: (_) {
            final index = _thunderIndex.value;
            return Offstage(
              offstage: index == -1 || index == 3,
              child: Image.asset(_thunderImages[index.clamp(0, 2)]),
            );
          },
        ),
      Align(
        alignment: Alignment.bottomCenter,
        child: Listener(
          behavior: HitTestBehavior.opaque,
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
                          return GestureDetector(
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
                          return GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: index == 1 ? null : () => _onScroll(1),
                            child: Padding(
                              padding: const EdgeInsets.only(right: 12),
                              child: Image.asset(
                                width: 16,
                                height: 28,
                                index == 1 ? Assets.rightDisable : Assets.right,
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
              if (_coins != null || widget.hasCoin) ...[
                const SizedBox(height: 10),
                Center(
                  child: Text(
                    '${_coins != null ? tr('pages.video.pay_coins.view.text_9f7d3e54', [max(0.0, _coins.toDouble().toPrecision(1))]) : ''}${widget.hasCoin ? tr('pages.video.pay_coins.view.text_be35a202', [_coins != null ? '，' : '']) : ''}',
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
                  if (widget.showCoinWithLike)
                    GestureDetector(
                      onTap: () {
                        final newVal = !_coinWithLike.value;
                        _coinWithLike.value = newVal;
                        prefs.write(K.coinWithLike.to(newVal));
                      },
                      behavior: HitTestBehavior.opaque,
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
                          Text(
                            tr('pages.video.pay_coins.view.text_84f2ec30'),
                            style: const TextStyle(color: Colors.white),
                          ),
                        ],
                      ),
                    ),
                  Center(
                    child: GestureDetector(
                      onTap: Get.back,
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
                ],
              ),
              SizedBox(
                height:
                    (isV ? 50 : 10) + MediaQuery.viewPaddingOf(context).bottom,
              ),
            ],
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

  void _onPayCoin() {
    final index = _pageIndex.value;
    final like = _coinWithLike.value;
    if (_isPaying || !_canPay(index)) return;
    setState(() => _isPaying = true);
    _controller?.jumpToPage(index);
    _pageIndex.notifyMutation();
    _slide22Controller.forward().whenComplete(() {
      _slide22Controller.reverse().whenComplete(() {
        if (index == 1) {
          _thunderIndex.value += 1;
          _timer ??= Timer.periodic(const Duration(milliseconds: 50 ~/ 3), (_) {
            final index = _thunderIndex.value;
            if (index == _thunderImages.length) {
              _cancelTimer();
            } else {
              _thunderIndex.value = index + 1;
            }
          });
        }
        _boxAnimController.forward().whenComplete(_boxAnimController.reverse);
        _coinController.forward().whenComplete(() {
          Get.back();
          widget.onPayCoin(index + 1, like);
        });
      });
    });
  }
}
