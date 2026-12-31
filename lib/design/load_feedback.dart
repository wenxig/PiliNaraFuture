import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/i18n/strings.dart';

extension LoadFeedback<T> on LoadingState<T> {
  Future<void> toast() {
    if (this case Failure(kind: FailureKind.cancelled)) return Future.value();
    final message = toString();
    return message.isEmpty ? Future.value() : SmartDialog.showToast(message);
  }
}

/// Keep a failed local preference write distinct from a confirmed server
/// operation. The caller only changes visible rows after a durable save.
Future<bool> saveLocalChange(Future<void> Function() save) async {
  try {
    await save();
    return true;
  } catch (_) {
    SmartDialog.showToast(tr('people.saveFailed'));
    return false;
  }
}
