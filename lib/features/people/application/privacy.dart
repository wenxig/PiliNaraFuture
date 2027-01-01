import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models_new/space_setting/privacy.dart';

/// Own edits independently from the response and commit a single snapshot
/// on leaving the space. An old dialog cannot submit for a later sign-in.
final class SpacePrivacyDraft {
  SpacePrivacyDraft(this.privacy, this._owner);
  final Privacy privacy;
  final MainSession _owner;
  final _changes = <SpaceSettingModel, bool>{};
  bool _finished = false;

  bool visible(SpaceSettingModel field) => _changes[field] ?? field.boolVal;

  void change(SpaceSettingModel field, bool visible) {
    if (_finished || !_owner.current) return;
    if (visible == field.boolVal) {
      _changes.remove(field);
    } else {
      _changes[field] = visible;
    }
  }

  Future<Failure?> finish(
    Future<LoadingState<void>> Function(Map<String, int?> values) save,
  ) async {
    if (_finished || !_owner.current) return null;
    _finished = true;
    if (_changes.isEmpty) return null;
    final values = {
      for (final field in privacy.fields)
        field.key: _changes.containsKey(field)
            ? field.encode(_changes[field]!)
            : field.value,
    };
    final LoadingState<void> result;
    try {
      result = await save(values);
    } catch (_) {
      if (!_owner.current) return null;
      return Failure(
        tr('space.privacy.saveFailed'),
        kind: FailureKind.unavailable,
      );
    }
    if (_owner.current &&
        result is Failure &&
        result.kind != FailureKind.cancelled) {
      return result;
    }
    return null;
  }
}
