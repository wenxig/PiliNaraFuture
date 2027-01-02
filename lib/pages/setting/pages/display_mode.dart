import 'dart:async';

import 'package:flutter_displaymode/flutter_displaymode.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/widgets/scaffold/simple_scaffold.dart';
import 'package:pilinarafuture/design/motion/entry.dart';
import 'package:pilinarafuture/design/motion/size.dart';
import 'package:pilinarafuture/design/motion/tokens.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/settings/display_modes.dart';

class SetDisplayMode extends StatefulWidget {
  const SetDisplayMode({super.key, this.preferences});
  final DisplayPreferences? preferences;

  @override
  State<SetDisplayMode> createState() => _SetDisplayModeState();
}

class _SetDisplayModeState extends State<SetDisplayMode>
    with WidgetsBindingObserver {
  DisplayPreferences get _preferences => widget.preferences ?? displayModes;
  DisplaySnapshot? _current;
  bool _busy = false, _queued = false, _failed = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_load());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeMetrics() => _refresh();
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refresh();
  }

  void _refresh() {
    if (_busy) {
      _queued = true;
    } else {
      unawaited(_load());
    }
  }

  Future<void> _load([DisplayMode? mode]) async {
    if (_busy) return;
    setState(() => _busy = true);
    var failed = false;
    DisplaySnapshot? next;
    try {
      next = mode == null
          ? await _preferences.read()
          : await _preferences.select(mode);
    } catch (_) {
      if (mode != null && mounted) {
        failed = true;
        try {
          next = await _preferences.read();
        } catch (_) {
          // The screen may have detached. Keep the explicit retry available.
        }
      }
    }
    if (!mounted) return;
    setState(() {
      _current = next;
      _failed = failed;
      _busy = false;
    });
    if (_queued) {
      _queued = false;
      _refresh();
    }
  }

  @override
  Widget build(BuildContext context) {
    final current = _current;
    return SimpleScaffold(
      appBar: AppBar(
        title: Text(tr('pages.setting.pages.display_mode.text_b85c42da')),
        actions: [
          IconButton(
            tooltip: tr('display.refresh'),
            icon: const Icon(Icons.refresh),
            onPressed: _busy ? null : _refresh,
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: current == null
            ? Center(
                child: _busy
                    ? const CircularProgressIndicator()
                    : FilledButton.tonalIcon(
                        onPressed: _refresh,
                        icon: const Icon(Icons.refresh),
                        label: Text(tr('collection.retry')),
                      ),
              )
            : _list(context, current),
      ),
    );
  }

  Widget _list(
    BuildContext context,
    DisplaySnapshot current,
  ) => RadioGroup<DisplayMode>(
    groupValue: current.preferred,
    onChanged: (selection) {
      if (selection != null && !_busy) unawaited(_load(selection));
    },
    child: ListView(
      padding: const EdgeInsets.only(bottom: 16),
      children: [
        if (_busy)
          const LinearProgressIndicator(minHeight: 2)
        else
          const SizedBox(height: 2),
        MotionSize(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(25, 10, 16, 5),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tr('pages.setting.pages.display_mode.text_c04bc377'),
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                if (_failed)
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      tr('display.failed'),
                      style: TextStyle(color: ColorScheme.of(context).error),
                    ),
                  ),
              ],
            ),
          ),
        ),
        for (final mode in current.supported)
          RadioListTile<DisplayMode>(
            key: ValueKey(mode),
            value: mode,
            enabled: !_busy,
            title: EntryFade(
              key: ValueKey(mode == current.active),
              duration: AppMotion.feedback,
              child: Text(
                mode == DisplayMode.auto
                    ? tr('pages.setting.pages.display_mode.text_7eb336e4')
                    : '$mode${mode == current.active ? tr('pages.setting.pages.display_mode.text_44dbfb91') : ''}',
              ),
            ),
          ),
      ],
    ),
  );
}
