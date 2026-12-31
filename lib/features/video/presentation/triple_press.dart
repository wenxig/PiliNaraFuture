import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';

import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/features/video/presentation/reactions.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/runtime/feature_scope.dart';
import 'package:pilinarafuture/utils/platform_utils.dart';

abstract interface class TripleInput {
  Animation<double> get progress;
  void start();
  void end([bool tap = false]);
}

/// Keyboard, intro, fullscreen and end screen share one press per visible page.
/// No ticker or pending user action is handed off to a detached mini player.
class TriplePress extends StatefulWidget {
  const TriplePress({super.key, required this.target, required this.child});
  final TripleMixin target;
  final Widget child;

  @override
  State<TriplePress> createState() => _TriplePressState();
}

class _TriplePressState extends State<TriplePress>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver
    implements TripleInput {
  static const _hold = Duration(milliseconds: 1200);
  static final _threshold = Duration(
    milliseconds: PlatformUtils.isMobile ? 200 : 255,
  );
  late final _controller = AnimationController(
    vsync: this,
    duration: _hold,
    reverseDuration: const Duration(milliseconds: 400),
  );
  @override
  late final progress = _controller.drive(CurveTween(curve: Curves.easeInOut));

  Timer? _timer;
  bool _holding = false;
  bool _reduced = false;
  bool _enabled = true;
  Object? _target;
  int _revision = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didUpdateWidget(TriplePress oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.target, widget.target)) end();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _enabled =
        TickerMode.valuesOf(context).enabled &&
        ModalRoute.isCurrentOf(context) != false;
    _reduced = MediaQuery.disableAnimationsOf(context);
    if (!_enabled) end();
    if (_reduced) _controller.value = _holding ? 1 : 0;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) end();
  }

  bool get _valid =>
      _enabled &&
      widget.target.favoriteActive &&
      _revision == activeAccounts.revision &&
      _target == widget.target.coinTarget;

  @override
  void start() {
    if (!_enabled || _timer != null || !widget.target.favoriteActive) return;
    _target = widget.target.coinTarget;
    _revision = activeAccounts.revision;
    _timer = Timer(_threshold, () {
      if (!_valid) {
        end();
        return;
      }
      HapticFeedback.lightImpact();
      if (widget.target.hasTriple) {
        end();
        SmartDialog.showToast(
          tr(
            'pages.video.introduction.ugc.widgets.triple_mixin.showtoast_bfd946d8',
          ),
        );
        return;
      }
      _holding = true;
      if (_reduced) {
        _controller.value = 1;
      } else {
        _controller.animateTo(1, duration: _hold);
      }
      // A platform animation speed change must never shorten the user's hold.
      _timer = Timer(_hold, () {
        _timer = null;
        _holding = false;
        _controller.reset();
        if (_valid && !widget.target.hasTriple) widget.target.actionTriple();
      });
    });
  }

  @override
  void end([bool tap = false]) {
    if (_timer == null) return;
    _timer?.cancel();
    _timer = null;
    if (_holding) {
      _holding = false;
      if (_reduced || !_enabled) {
        _controller.reset();
      } else {
        _controller.reverse();
      }
    } else if (tap && _valid) {
      widget.target.actionLikeVideo();
    }
  }

  @override
  Widget build(BuildContext context) =>
      FeatureScope<TripleInput>(value: this, child: widget.child);

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _enabled = false;
    _timer?.cancel();
    _timer = null;
    _controller.dispose();
    super.dispose();
  }
}
