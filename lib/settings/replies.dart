import 'package:pilinarafuture/models/common/reply/reply_sort_type.dart';
import 'package:pilinarafuture/settings/settings.dart';

extension ReplySettings on Settings {
  ReplySortType get replySortType => choice(K.replySortType, ReplySortType.hot);

  ReplySortType get reply2SortType =>
      choice(K.reply2SortType, ReplySortType.time);

  bool get biliSendCommAntifraud => isAndroid && read(K.biliSendCommAntifraud);
}
