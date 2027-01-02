import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/motion/modal.dart';
import 'package:pilinarafuture/design/route_result.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/common/video/author_play_speed.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/settings/speeds.dart';

typedef AuthorSpeedResult = ({double? speed});

String? speedMessage(SpeedChange result) => switch (result) {
  .saved => null,
  .duplicate => tr('pages.setting.pages.play_speed_set.showtoast_ea200353'),
  .invalid => tr('speed.invalid'),
  .protected => tr('pages.setting.pages.play_speed_set.showtoast_69c17bdc'),
  .stale => tr('speed.stale'),
  .failed => tr('speed.failed'),
};

/// Cancelling the dialog returns null. A successful removal returns a record
/// with a null speed, distinct from closing without a change.
Future<AuthorSpeedResult?> showAuthorSpeed(
  BuildContext context, {
  required int mid,
  required String name,
  required String title,
  bool quick = false,
}) async {
  if (prefs.speedList.isEmpty) {
    SmartDialog.showToast(
      quick
          ? tr('pages.video.widgets.header_control.showtoast_6b8defe2')
          : tr('pages.setting.pages.play_speed_set.showtoast_f2009b55'),
    );
    return null;
  }
  return showAppDialog<AuthorSpeedResult>(
    context: context,
    builder: (_) =>
        _AuthorSpeed(mid: mid, name: name, title: title, quick: quick),
  );
}

class _AuthorSpeed extends StatefulWidget {
  const _AuthorSpeed({
    required this.mid,
    required this.name,
    required this.title,
    required this.quick,
  });
  final int mid;
  final String name;
  final String title;
  final bool quick;

  @override
  State<_AuthorSpeed> createState() => _AuthorSpeedState();
}

class _AuthorSpeedState extends State<_AuthorSpeed> {
  late List<double> _choices;
  AuthorPlaySpeed? _existing;
  double? _selected;
  String? _notice;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _read();
  }

  void _read() {
    _choices = prefs.speedList;
    _existing = prefs.authorPlaySpeeds[widget.mid];
    final speed = _existing?.speed ?? prefs.defaultSpeed;
    _selected = _choices.contains(speed) ? speed : _choices.firstOrNull;
  }

  Future<void> _save(double? speed) async {
    if (_saving) return;
    setState(() => _saving = true);
    final result = await prefs.editAuthor(
      widget.mid,
      expected: _existing,
      next: speed == null
          ? null
          : AuthorPlaySpeed(
              mid: widget.mid,
              name: widget.name,
              speed: speed,
            ),
    );
    if (!mounted) return;
    if (result == .saved &&
        finishRoute<AuthorSpeedResult>(context, (speed: speed))) {
      return;
    }
    setState(() {
      _saving = false;
      if (result == .stale || result == .saved) _read();
      _notice = speedMessage(result);
    });
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_saving,
    child: AlertDialog(
      scrollable: true,
      title: Text(widget.title),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (widget.quick) ...[
            Text(widget.name, style: const TextStyle(fontSize: 13)),
            const SizedBox(height: 12),
          ],
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final speed in _choices)
                ChoiceChip(
                  label: Text(speed.toString()),
                  selected: _selected == speed,
                  onSelected: _saving
                      ? null
                      : (_) => setState(() {
                          _selected = speed;
                          _notice = null;
                        }),
                ),
            ],
          ),
          if (_notice case final notice?)
            Semantics(liveRegion: true, child: Text(notice)),
        ],
      ),
      actions: [
        if (widget.quick && _existing != null)
          TextButton(
            onPressed: _saving ? null : () => _save(null),
            child: Text(tr('pages.video.widgets.header_control.text_b7cccb29')),
          ),
        TextButton(
          onPressed: _saving ? null : () => dismissRoute(context),
          child: Text(tr('pages.setting.pages.play_speed_set.text_2cd0f3be')),
        ),
        TextButton(
          onPressed: _saving || _selected == null
              ? null
              : () => _save(_selected),
          child: Text(
            widget.quick
                ? tr('pages.video.widgets.header_control.text_a7ec01a6')
                : tr('pages.setting.pages.play_speed_set.text_fac2a67a'),
          ),
        ),
      ],
    ),
  );
}
