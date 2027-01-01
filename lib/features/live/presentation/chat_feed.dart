import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';

import 'package:pilinarafuture/features/live/application/chat.dart';
import 'package:pilinarafuture/features/live/domain/event.dart';
import 'package:pilinarafuture/observability/performance.dart';

/// At most one immutable publication per frame. While reading or using a
/// menu, the retained snapshot stays put and the bounded history advances.
final class ChatFeed extends ChangeNotifier {
  final _history = ChatHistory();
  bool get isEmpty => _history.isEmpty;
  final _reading = ValueNotifier(false);
  ValueListenable<bool> get reading => _reading;
  List<ChatLine> _lines = const [];
  List<ChatLine> get lines {
    if (!hasListeners && !_paused && _dirty) _snapshot();
    return _lines;
  }

  int _holds = 0;
  bool _hidden = false;
  bool _dirty = false;
  bool _closed = false;
  int _revision = 0;
  int? _scheduled;
  int _added = 0;
  int _arrivals = 0;
  int get arrivals => _arrivals;
  bool get _paused => _reading.value || _holds > 0 || _hidden;

  bool append(ChatEntry entry) {
    if (_closed || !_history.append(entry)) return false;
    _added++;
    _changed();
    return true;
  }

  void prepend(List<ChatEntry> history) {
    if (!_closed && _history.prepend(history)) _changed();
  }

  void _changed() {
    _dirty = true;
    if (_paused || !hasListeners || _scheduled != null) return;
    _scheduled = SchedulerBinding.instance.scheduleFrameCallback((_) {
      _scheduled = null;
      if (_paused || !hasListeners || !_dirty) return;
      appPerformance.measureSync(Operation.liveChat, () {
        _snapshot();
        notifyListeners();
      });
    });
  }

  void _snapshot() {
    _arrivals = _added;
    _lines = _history.snapshot();
    _dirty = false;
    _added = 0;
  }

  void readOlder() {
    if (!_closed) _reading.value = true;
  }

  void follow() {
    if (_closed) return;
    _reading.value = false;
    if (_dirty) _changed();
  }

  set hidden(bool value) {
    if (_closed || _hidden == value) return;
    _hidden = value;
    if (_dirty) _changed();
  }

  VoidCallback hold() {
    final revision = _revision;
    _holds++;
    var released = false;
    return () {
      if (_closed || revision != _revision || released) return;
      released = true;
      _holds--;
      if (_dirty) _changed();
    };
  }

  void reset() {
    if (_closed) return;
    _revision++;
    _history.clear();
    _holds = 0;
    _added = 0;
    _reading.value = false;
    _snapshot();
    notifyListeners();
  }

  @override
  void dispose() {
    _closed = true;
    if (_scheduled case final id?) {
      SchedulerBinding.instance.cancelFrameCallbackWithId(id);
    }
    _reading.dispose();
    _history.clear();
    _lines = const [];
    super.dispose();
  }
}
