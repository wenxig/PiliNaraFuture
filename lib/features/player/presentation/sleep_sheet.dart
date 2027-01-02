import 'dart:async';

import 'package:collection/collection.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoPicker;
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/common/widgets/node_slider.dart';
import 'package:pilinarafuture/common/widgets/video_sheet.dart';
import 'package:pilinarafuture/design/motion/modal.dart';
import 'package:pilinarafuture/design/route_result.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/playback/media_system.dart';
import 'package:pilinarafuture/playback/sleep_timer.dart';
import 'package:pilinarafuture/settings/appearance.dart';
import 'package:pilinarafuture/utils/duration_utils.dart';

void showPlaybackTimer(
  BuildContext context, {
  bool audio = false,
  bool live = false,
  PlaybackTimer? timer,
}) {
  final panel = _SleepSheet(
    timer: timer ?? playbackTimer,
    audio: audio,
    live: live,
  );
  if (audio) {
    showAppSheet<void>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      constraints: const BoxConstraints(maxWidth: 512),
      builder: (_) => panel,
    );
  } else {
    showVideoBottomSheet(
      context,
      maxWidth: 512,
      child: live ? Theme(data: appTheme.darkTheme, child: panel) : panel,
    );
  }
}

String _format(int minutes) {
  if (minutes <= 60) {
    return tr('ui_metadata.shutdown_timer.duration_minutes', [minutes]);
  }
  final hour = minutes ~/ 60;
  final minute = minutes % 60;
  if (minute == 0) {
    return tr('ui_metadata.shutdown_timer.duration_hours', [hour]);
  }
  return tr('ui_metadata.shutdown_timer.duration_hours_minutes', [
    hour,
    minute,
  ]);
}

class SleepCountdown extends StatelessWidget {
  const SleepCountdown({
    super.key,
    required this.timer,
    this.showRemaining = false,
  });
  final PlaybackTimer timer;
  final bool showRemaining;
  @override
  Widget build(BuildContext context) => SignalBuilder(
    builder: (_) {
      final entry = timer.state.value;
      return switch (entry.phase) {
        SleepPhase.idle => const SizedBox.shrink(),
        SleepPhase.waiting ||
        SleepPhase.deferred => Text(tr('ui_metadata.shutdown_timer.waiting')),
        SleepPhase.counting => _Seconds(
          key: ValueKey(entry),
          timer: timer,
          showRemaining: showRemaining,
        ),
      };
    },
  );
}

/// Only this text rebuilds once per second. A covered route holds no ticker.
class _Seconds extends StatefulWidget {
  const _Seconds({super.key, required this.timer, required this.showRemaining});
  final PlaybackTimer timer;
  final bool showRemaining;
  @override
  State<_Seconds> createState() => _SecondsState();
}

class _SecondsState extends State<_Seconds> {
  Timer? _ticker;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (TickerMode.valuesOf(context).enabled) {
      _ticker ??= Timer.periodic(
        const Duration(seconds: 1),
        (_) => setState(() {}),
      );
    } else {
      _ticker?.cancel();
      _ticker = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final seconds =
        (widget.timer.remaining.inMicroseconds / Duration.microsecondsPerSecond)
            .ceil();
    final value = DurationUtils.formatDuration(seconds);
    return Text(
      widget.showRemaining
          ? tr('pages.video.widgets.header_control.text_05122b0c', [value])
          : value,
    );
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }
}

class _SleepSheet extends StatefulWidget {
  const _SleepSheet({
    required this.timer,
    required this.live,
    required this.audio,
  });
  final PlaybackTimer timer;
  final bool live;
  final bool audio;
  @override
  State<_SleepSheet> createState() => _SleepSheetState();
}

class _SleepSheetState extends State<_SleepSheet> {
  PlaybackTimer get timer => widget.timer;
  static const _audioPresets = {0, 5, 10, 15, 20, 30, 45, 60, 90, 120};
  static const _videoPresets = {0, 15, 30, 45, 60};
  late int _minutes = timer.state.peek().minutes;
  late List<int> _options = _audioOptions();

  List<int> _audioOptions() =>
      {..._audioPresets, _minutes}.sorted(Comparable.compare);

  void _start(int minutes, {bool close = true}) {
    if (close && !dismissRoute(context)) return;
    timer.start(minutes, audio: widget.audio);
    SmartDialog.showToast(
      minutes == 0
          ? tr('ui_metadata.shutdown_timer.cancelled')
          : tr('ui_metadata.shutdown_timer.started', [_format(minutes)]),
    );
  }

  Future<void> _custom() async {
    final initial = widget.audio ? _minutes : timer.state.peek().minutes;
    final value = await showAppDialog<int>(
      context: context,
      builder: (_) => _TimePicker(initial),
    );
    if (!mounted || value == null || ModalRoute.isCurrentOf(context) != true) {
      return;
    }
    if (widget.audio) {
      setState(() {
        _minutes = value;
        _options = _audioOptions();
      });
    }
    _start(value, close: false);
  }

  Widget _title(BuildContext context) {
    final title = Text(
      widget.audio
          ? tr('ui_metadata.shutdown_timer.audio_title')
          : tr('ui_metadata.shutdown_timer.video_title'),
      style: widget.audio
          ? Theme.of(context).textTheme.titleMedium
          : const TextStyle(fontSize: 14),
    );
    return SignalBuilder(
      builder: (_) => Wrap(
        alignment: widget.audio
            ? WrapAlignment.spaceBetween
            : WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 12,
        runSpacing: 4,
        children: [
          title,
          if (timer.state.value.phase != SleepPhase.idle)
            SleepCountdown(timer: timer),
        ],
      ),
    );
  }

  Widget _optionsPanel() {
    final audio = widget.audio;
    return SignalBuilder(
      builder: (_) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (!widget.live)
            SwitchListTile(
              dense: !audio,
              contentPadding: audio ? EdgeInsets.zero : null,
              title: Text(
                audio
                    ? tr('ui_metadata.shutdown_timer.wait_audio')
                    : tr('ui_metadata.shutdown_timer.wait_video'),
              ),
              subtitle: audio
                  ? Text(tr('ui_metadata.shutdown_timer.wait_audio_detail'))
                  : null,
              value: timer.waitForEnd.value,
              onChanged: (value) => timer.waitForEnd.value = value,
            ),
          Padding(
            padding: audio
                ? EdgeInsets.zero
                : const EdgeInsets.symmetric(horizontal: 16),
            child: Wrap(
              alignment: audio ? WrapAlignment.center : WrapAlignment.start,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              runSpacing: 4,
              children: [
                if (!audio)
                  Text(
                    tr('ui_metadata.shutdown_timer.on_expiry'),
                    style: const TextStyle(fontSize: 14),
                  ),
                for (final action in SleepAction.values)
                  ChoiceChip(
                    label: Text(switch ((action, audio)) {
                      (SleepAction.pause, true) => tr(
                        'ui_metadata.shutdown_timer.pause_audio',
                      ),
                      (SleepAction.exit, true) => tr(
                        'ui_metadata.shutdown_timer.exit_audio',
                      ),
                      (SleepAction.pause, false) => tr(
                        'ui_metadata.shutdown_timer.pause_video',
                      ),
                      (SleepAction.exit, false) => tr(
                        'ui_metadata.shutdown_timer.exit_video',
                      ),
                    }),
                    selected: timer.action.value == action,
                    onSelected: (_) => timer.action.value = action,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _audio(BuildContext context) {
    final label = _minutes == 0
        ? tr('ui_metadata.shutdown_timer.turn_off')
        : _format(_minutes);
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _title(context),
          const SizedBox(height: 20),
          Center(child: Text(label)),
          NodeSlider(
            value: _options.indexOf(_minutes).toDouble(),
            min: 0,
            max: (_options.length - 1).toDouble(),
            divisions: _options.length - 1,
            label: label,
            onChanged: (value) =>
                setState(() => _minutes = _options[value.round()]),
          ),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            children: [
              Text(tr('ui_metadata.shutdown_timer.off')),
              Text(_format(_options.last)),
            ],
          ),
          TextButton(
            onPressed: _custom,
            child: Text(tr('ui_metadata.shutdown_timer.custom_time')),
          ),
          _optionsPanel(),
          const SizedBox(height: 16),
          Center(
            child: FilledButton(
              onPressed: () => _start(_minutes),
              child: Text(
                _minutes == 0
                    ? tr('ui_metadata.shutdown_timer.turn_off')
                    : tr('ui_metadata.shutdown_timer.start'),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.audio) return _audio(context);
    final theme = Theme.of(context);
    const titleStyle = TextStyle(fontSize: 14);
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Material(
        clipBehavior: Clip.hardEdge,
        color: theme.colorScheme.surface,
        borderRadius: const BorderRadius.all(Radius.circular(12)),
        child: ListView(
          padding: const EdgeInsets.symmetric(vertical: 14),
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: _title(context),
            ),
            const SizedBox(height: 10),
            SignalBuilder(
              builder: (_) {
                final selected = timer.state.value.minutes;
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (final minutes in {
                      ..._videoPresets,
                      selected,
                    }.sorted(Comparable.compare))
                      ListTile(
                        dense: true,
                        onTap: () => _start(minutes),
                        title: Text(
                          minutes == 0
                              ? tr('ui_metadata.shutdown_timer.disabled')
                              : _format(minutes),
                          style: titleStyle,
                        ),
                        trailing: minutes == selected
                            ? Icon(
                                Icons.done,
                                size: 20,
                                color: theme.colorScheme.primary,
                              )
                            : null,
                      ),
                  ],
                );
              },
            ),
            ListTile(
              dense: true,
              onTap: _custom,
              title: Text(
                tr('ui_metadata.shutdown_timer.custom'),
                style: titleStyle,
              ),
            ),
            _optionsPanel(),
          ],
        ),
      ),
    );
  }
}

class _TimePicker extends StatefulWidget {
  const _TimePicker(this.minutes);
  final int minutes;
  @override
  State<_TimePicker> createState() => _TimePickerState();
}

class _TimePickerState extends State<_TimePicker> {
  late int _hour = widget.minutes ~/ 60;
  late int _minute = widget.minutes % 60;
  late final _hours = FixedExtentScrollController(initialItem: _hour);
  late final _minutes = FixedExtentScrollController(initialItem: _minute);

  Widget _picker(
    FixedExtentScrollController controller,
    int count,
    ValueChanged<int> onChanged,
  ) {
    return Expanded(
      child: CupertinoPicker(
        squeeze: 1.25,
        itemExtent: 38,
        scrollController: controller,
        onSelectedItemChanged: onChanged,
        children: List.generate(
          count,
          (index) => Center(
            child: Text(
              index.toString().padLeft(2, '0'),
              style: const TextStyle(fontSize: 20, letterSpacing: .4),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    contentPadding: const EdgeInsets.fromLTRB(20, 6, 20, 0),
    actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
    constraints: const BoxConstraints.tightFor(width: 320, height: 320),
    content: Row(
      children: [
        _picker(_hours, 25, (value) => _hour = value),
        Text(tr('ui_metadata.shutdown_timer.hours_picker')),
        const SizedBox(width: 10),
        _picker(_minutes, 60, (value) => _minute = value),
        Text(tr('ui_metadata.shutdown_timer.minutes_picker')),
      ],
    ),
    actions: [
      TextButton(
        onPressed: () => dismissRoute(context),
        child: Text(
          tr('ui_metadata.shutdown_timer.cancel'),
          style: TextStyle(color: ColorScheme.of(context).outline),
        ),
      ),
      TextButton(
        onPressed: () => finishRoute(context, _hour * 60 + _minute),
        child: Text(tr('ui_metadata.shutdown_timer.confirm')),
      ),
    ],
  );
  @override
  void dispose() {
    _hours.dispose();
    _minutes.dispose();
    super.dispose();
  }
}
