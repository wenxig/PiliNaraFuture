import 'package:pilinarafuture/features/favorites/domain/folder.dart';
import 'package:pilinarafuture/i18n/strings.dart';

String folderPrivacy(int? attributes) => switch (attributes) {
  null => '',
  _ =>
    FolderAccess(attributes).isPublic
        ? tr('favorites.public')
        : tr('favorites.private'),
};
