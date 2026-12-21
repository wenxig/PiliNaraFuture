import 'package:pilinarafuture/i18n/strings.dart';

import 'package:pilinarafuture/models/common/enum_with_label.dart';

enum SuperChatType implements EnumWithLabel {
  valid('models.superChatType.valid'),
  persist('models.superChatType.persist'),
  disable('models.superChatType.disable');

  @override
  String get label => tr(_labelKey);
  final String _labelKey;
  const SuperChatType(this._labelKey);
}
