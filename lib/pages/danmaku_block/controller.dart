import 'dart:convert';

import 'package:archive/archive.dart' show getCrc32;
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';

import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/features/danmaku/application/rule_changes.dart';
import 'package:pilinarafuture/features/danmaku/data/rules.dart';
import 'package:pilinarafuture/http/danmaku_block.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/common/dm_block_type.dart';
import 'package:pilinarafuture/models/user/danmaku_block.dart';
import 'package:pilinarafuture/models/user/danmaku_rule.dart';
import 'package:pilinarafuture/runtime/view_model.dart';
import 'package:pilinarafuture/state/signals.dart';
import 'package:pilinarafuture/utils/utils.dart';

class DanmakuBlockController extends ViewModel {
  final rules = List.generate(
    DmBlockType.values.length,
    (_) => signal<List<SimpleRule>>(const []),
  );
  final syncState = signal<LoadingState<void>>(LoadingState.loading());
  final progress = signal<String?>(null);
  int? _owner;
  bool _querying = false;
  bool _editing = false;
  bool get _current => !disposed && activeAccounts.revision == _owner;
  bool get hasLoadedRules => syncState.value.isSuccess && _current;
  Iterable<SimpleRule> get _entries => rules.expand((list) => list.value);

  bool ensureRulesLoaded() {
    if (disposed || _editing) return false;
    if (hasLoadedRules) return true;
    SmartDialog.showToast(
      tr('pages.danmaku_block.controller.showtoast_91414a52'),
    );
    if (!_current) queryDanmakuFilter();
    return false;
  }

  @override
  void initialize() {
    super.initialize();
    queryDanmakuFilter();
  }

  Future<void> queryDanmakuFilter() async {
    if (_querying || hasLoadedRules || disposed || _editing) return;
    _querying = true;
    _owner = activeAccounts.revision;
    syncState.value = LoadingState.loading();
    try {
      final result = await DanmakuFilterHttp.danmakuFilter();
      if (!_current) return;
      if (result case Success(:final response)) {
        rules[0].value = [...response.rule];
        rules[1].value = [...response.rule1];
        rules[2].value = [...response.rule2];
        syncState.value = const Success(null);
        if (response.toast case final toast?) SmartDialog.showToast(toast);
        await _publish();
      } else {
        syncState.value = Failure(result.toString());
        result.toast();
      }
    } catch (_) {
      if (!_current) return;
      syncState.value = Failure(tr('http.response.unknown'));
    } finally {
      _querying = false;
      _rejectStale();
    }
  }

  void _rejectStale() {
    if (!disposed && !_current) {
      syncState.value = Failure(tr('danmaku.block.accountChanged'));
    }
  }

  Future<void> _publish() {
    final filter = RuleFilter.fromRuleTypeEntries(
      [for (final list in rules) list.value],
      onInvalid: (rule, trace) {
        final text = rule.filter;
        final label = text.length <= 40 ? text : '${text.substring(0, 40)}...';
        SmartDialog.showToast(
          tr('models.user.danmaku_rule.showtoast_8b5ed1c4', [label]),
        );
        Utils.reportError('Invalid danmaku regular expression', trace);
      },
    );
    return saveLocalChange(() => danmakuRules.replaceSynced(filter));
  }

  Future<bool> remove(SimpleRule item) => !_entries.contains(item)
      ? Future.value(false)
      : _apply(
          () => DanmakuRuleChanges.remove(item),
          message: 'pages.danmaku_block.controller.msg_ca9a5b90',
          success: 'pages.danmaku_block.controller.showtoast_5223f91b',
        );

  Future<bool> save({
    required String filter,
    required DmBlockType type,
    SimpleRule? original,
  }) => _apply(
    () {
      final wire = type == DmBlockType.uid
          ? getCrc32(ascii.encode(filter), 0).toRadixString(16)
          : filter;
      return DanmakuRuleChanges.save(
        _entries,
        type.index,
        wire,
        original: original,
      );
    },
    message: 'pages.danmaku_block.controller.msg_26a891a7',
    success: 'pages.danmaku_block.controller.showtoast_ee1a3c93',
  );

  List<Map<String, Object>> exportRules() {
    if (!hasLoadedRules) throw StateError(tr('danmaku.block.accountChanged'));
    return [
      for (final row in _entries)
        {'id': row.id, 'type': row.type, 'filter': row.filter, 'opened': true},
    ];
  }

  Future<bool> restore(
    List<Object?> input,
    Future<bool> Function(int, int) confirm,
  ) => _apply(
    () => DanmakuRuleChanges.restore(_entries, input),
    message: 'pages.danmaku_block.controller.msg_5d34a18f',
    confirm: confirm,
  );

  Future<bool> _apply(
    DanmakuRuleChanges Function() plan, {
    required String message,
    String? success,
    Future<bool> Function(int, int)? confirm,
  }) async {
    if (!ensureRulesLoaded()) return false;
    _editing = true;
    var changed = false;
    try {
      final DanmakuRuleChanges changes;
      try {
        changes = plan();
      } on FormatException {
        SmartDialog.showToast(tr('danmaku.block.invalid'));
        return false;
      }
      if (changes.isEmpty) {
        SmartDialog.showToast(
          tr('pages.danmaku_block.controller.showtoast_741e8b60'),
        );
        return true;
      }
      if (confirm != null &&
          !await confirm(changes.additions.length, changes.removals.length)) {
        return false;
      }
      if (!_current) return false;
      progress.value = tr(message);
      final result = await changes.apply(
        current: () => _current,
        add: (e) =>
            DanmakuFilterHttp.danmakuFilterAdd(filter: e.filter, type: e.type),
        remove: (id) => DanmakuFilterHttp.danmakuFilterDel(ids: id),
        added: (row) {
          changed = true;
          final list = rules[row.type];
          list.value = [
            for (final entry in list.value)
              if (entry.id != row.id) entry,
            row,
          ];
        },
        removed: (row) {
          changed = true;
          final list = rules[row.type];
          list.value = [
            for (final entry in list.value)
              if (entry.id != row.id) entry,
          ];
        },
      );
      if (!_current) return false;
      if (result case Success(:final response)) {
        SmartDialog.showToast(
          success == null
              ? tr('pages.danmaku_block.controller.showtoast_5ed08fc2', [
                  response.added,
                  response.removed,
                ])
              : tr(success),
        );
        return true;
      }
      result.toast();
      return false;
    } catch (_) {
      if (_current) SmartDialog.showToast(tr('http.response.unknown'));
      return false;
    } finally {
      try {
        if (_current && changed) await _publish();
      } finally {
        _editing = false;
        if (!disposed) progress.value = null;
        _rejectStale();
      }
    }
  }
}
