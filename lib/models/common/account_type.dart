import 'package:pilinarafuture/i18n/strings.dart';

enum AccountType {
  main('models.accountType.main'),
  heartbeat('models.accountType.heartbeat'),
  recommend('models.accountType.recommend'),
  video('models.accountType.video');

  String get title => tr(_titleKey);
  final String _titleKey;
  const AccountType(this._titleKey);
}
