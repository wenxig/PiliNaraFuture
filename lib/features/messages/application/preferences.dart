import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/grpc/bilibili/app/im/v1.pb.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/state/signals.dart';

typedef WritePreference = Future<LoadingState<void>> Function(
  Map<int, Setting> values,
);

/// Stage one new protobuf per edit. A rejected write restores the exact old
/// object, including an absent selection, duplicate labels and nested settings.
final class MessagePreference {
  MessagePreference(this.key, Setting original, this._write, this._current)
    : _state = signal((item: original, saving: false));
  final int key;
  final WritePreference _write;
  final bool Function() _current;
  final Signal<({Setting item, bool saving})> _state;
  ReadonlySignal<({Setting item, bool saving})> get state => _state;
  static const _cancelled = Failure(null, kind: FailureKind.cancelled);

  void children(Map<int, Setting> saved) {
    final old = _state.peek();
    if (!_current() || old.saving || !old.item.redirect.hasSettingPage()) {
      return;
    }
    final next = old.item.deepCopy();
    next.redirect.settingPage.subSettings.addAll(saved);
    _state.value = (item: next, saving: false);
  }

  /// null selects the switch. Selection rows are matched by identity so an
  /// old menu can never select an unrelated option in a refreshed setting.
  Future<LoadingState<Setting>> update(
    Setting item, [
    SelectItem? choice,
  ]) async {
    final old = _state.peek();
    if (!_current() || !identical(item, old.item) || old.saving) {
      return _cancelled;
    }
    final next = item.deepCopy();
    if (choice == null) {
      if (!item.hasSwitch_1()) return _cancelled;
      next.switch_1.switchOn = !item.switch_1.switchOn;
    } else {
      final window = item.redirect.hasWindowSelect();
      final options = window
          ? item.redirect.windowSelect.item
          : item.select.item;
      final index = options.indexWhere((option) => identical(choice, option));
      if (choice.selected || index < 0) return _cancelled;
      final updated = window
          ? next.redirect.windowSelect.item
          : next.select.item;
      for (var i = 0; i < updated.length; i++) {
        updated[i].selected = i == index;
      }
      if (window) next.redirect.selectedSummary = choice.text;
    }
    _state.value = (item: next, saving: true);
    var committed = false;
    try {
      final result = await _write({key: next});
      if (!_current()) return _cancelled;
      committed = result.isSuccess;
      return result.mapSuccess((_) => next);
    } on Failure catch (error) {
      return _current() ? error : _cancelled;
    } catch (_) {
      return _current()
          ? Failure(tr('messages.failedAction'), kind: FailureKind.unavailable)
          : _cancelled;
    } finally {
      if (_current()) {
        _state.value = committed ? (item: next, saving: false) : old;
      }
    }
  }
}
