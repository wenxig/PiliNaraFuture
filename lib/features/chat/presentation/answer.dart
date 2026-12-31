import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/features/chat/application/message.dart';

/// The conversation owns structural changes. Token updates invalidate one row.
class AnswerBuilder extends StatelessWidget {
  const AnswerBuilder({
    super.key,
    required this.message,
    required this.builder,
  });

  final ChatMessage message;
  final Widget Function(ChatMessage message) builder;

  @override
  Widget build(BuildContext context) => SignalBuilder(
    builder: (_) => builder(message.updates.value),
  );
}

/// Only this small label ticks, and only while visible in an active route.
/// Elapsed time comes from the response, independent of the label's lifetime.
class ReasoningTime extends StatefulWidget {
  const ReasoningTime({
    super.key,
    required this.message,
    required this.builder,
  });
  final ChatMessage message;
  final Widget Function(double seconds) builder;

  @override
  State<ReasoningTime> createState() => _ReasoningTimeState();
}

class _ReasoningTimeState extends State<ReasoningTime> {
  Timer? _timer;
  bool _visible = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _visible = TickerMode.valuesOf(context).enabled;
    _updateTimer();
  }

  @override
  void didUpdateWidget(ReasoningTime oldWidget) {
    super.didUpdateWidget(oldWidget);
    _updateTimer();
  }

  void _updateTimer() {
    if (_visible && widget.message.timing) {
      _timer ??= Timer.periodic(const Duration(milliseconds: 100), (_) {
        if (!widget.message.timing) _updateTimer();
        setState(() {});
      });
    } else {
      _timer?.cancel();
      _timer = null;
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      widget.builder(widget.message.reasoningSeconds);
}
