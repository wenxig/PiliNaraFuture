import 'package:pilinarafuture/i18n/strings.dart';

enum MsgUnReadType {
  pm('models.msgUnReadType.pm'),
  reply('models.msgUnReadType.reply'),
  at('models.msgUnReadType.at'),
  like('models.msgUnReadType.like'),
  sysMsg('models.msgUnReadType.sysMsg');

  String get title => tr(_titleKey);
  final String _titleKey;
  const MsgUnReadType(this._titleKey);
}
