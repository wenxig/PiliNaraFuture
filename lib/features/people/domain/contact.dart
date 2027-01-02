import 'package:pilinarafuture/models/dynamics/up_item.dart';

final class Contact {
  const Contact({required this.mid, required this.name, required this.avatar});
  factory Contact.fromProfile(UpItem item) => Contact(
    mid: item.mid,
    name: item.uname ?? 'UID ${item.mid}',
    avatar: item.face ?? '',
  );

  final int mid;
  final String name;
  final String avatar;
}
