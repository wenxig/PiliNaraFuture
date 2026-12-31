import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:pilinarafuture/domain/loading_state.dart';

extension LoadFeedback<T> on LoadingState<T> {
  Future<void> toast() {
    if (this case Failure(kind: FailureKind.cancelled)) return Future.value();
    final message = toString();
    return message.isEmpty ? Future.value() : SmartDialog.showToast(message);
  }
}
