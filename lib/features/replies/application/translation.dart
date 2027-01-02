import 'package:flutter/foundation.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/grpc/bilibili/main/community/reply/v1.pb.dart';
import 'package:pilinarafuture/grpc/reply.dart';
import 'package:pilinarafuture/http/transport/request_slot.dart';

final replyTranslations = ReplyTranslations(
  revision: () => activeAccounts.revision,
);

/// Sharing follows the actual message lifetime, including temporary recycling
/// by a sliver. A refreshed protobuf with the same ID owns a separate request.
final class ReplyTranslations {
  ReplyTranslations({required this.revision, this.source = const ReplyGrpc()});
  final int Function() revision;
  final ReplyGrpc source;
  final _entries = Expando<ReplyTranslation>();

  ReplyTranslation forRow(ReplyInfo row) =>
      _entries[row] ??= ReplyTranslation._(this, row);
}

final class ReplyTranslation extends ChangeNotifier {
  ReplyTranslation._(this._owner, this._row) {
    if (_row.hasTranslatedContent()) {
      _translation = _row.translatedContent;
      _showing = _row.replyControl.showTranslation;
    }
  }

  final ReplyTranslations _owner;
  final ReplyInfo _row;
  final _read = RequestSlot();
  Content? _translation;
  bool _showing = false;
  bool _busy = false;
  bool _changed = false;
  bool get changed => _changed;
  bool get busy => _busy;
  bool get showing => _showing;
  Content get content => _showing ? _translation! : _row.content;

  Future<void> toggle(void Function(Failure?) onUnavailable) {
    if (_read.pending case final call?) return call;
    if (_translation != null) {
      _showing = !_showing;
      _changed = true;
      notifyListeners();
      return Future.value();
    }
    final session = _owner.revision();
    final id = _row.id;
    final type = _row.type;
    final subject = _row.oid;
    return _read.run((attempt) async {
      _busy = true;
      notifyListeners();
      bool current() =>
          attempt.current &&
          session == _owner.revision() &&
          _row.id == id &&
          _row.oid == subject &&
          _row.type == type;
      try {
        final result = await _owner.source.translateReply(
          TranslateReplyReq(type: type, oid: subject, rpids: [id]),
          attempt.token,
        );
        if (!current()) return;
        if (result case final Failure error) {
          if (error.kind != FailureKind.cancelled) onUnavailable(error);
          return;
        }
        final translated = result.dataOrNull?.translatedReplies[id];
        if (translated == null ||
            !translated.hasTranslatedContent() ||
            translated.hasId() && translated.id != id ||
            translated.hasOid() && translated.oid != subject ||
            translated.hasType() && translated.type != type) {
          onUnavailable(null);
          return;
        }
        _translation = translated.translatedContent;
        _showing = true;
        _changed = true;
      } finally {
        if (attempt.current) {
          _busy = false;
          notifyListeners();
        }
      }
    });
  }

  @override
  void removeListener(VoidCallback listener) {
    super.removeListener(listener);
    if (!hasListeners) {
      _read.invalidate();
      _busy = false;
    }
  }
}
