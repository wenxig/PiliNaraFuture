import 'package:pilinarafuture/common/widgets/pendant_avatar.dart';
import 'package:pilinarafuture/models/model_owner.dart';
import 'package:collection/collection.dart';
import 'package:material_ui/material_ui.dart';

Widget avatars({
  required ColorScheme colorScheme,
  required Iterable<Owner> users,
  double gap = 6.0,
}) {
  const size = 22.0;
  const padding = 0.8;
  final offset = size - gap;
  const imgSize = size - 2 * padding;
  if (users.length == 1) {
    return PendantAvatar(
      users.first.face,
      size: imgSize,
      mid: users.first.mid,
    );
  } else {
    final decoration = BoxDecoration(
      shape: .circle,
      border: Border.all(color: colorScheme.surface),
    );
    return SizedBox(
      height: size,
      width: offset * users.length + gap,
      child: Stack(
        clipBehavior: .none,
        children: users
            .mapIndexed(
              (i, e) => Positioned(
                top: 0,
                bottom: 0,
                width: size,
                left: i * offset,
                child: DecoratedBox(
                  decoration: decoration,
                  child: Padding(
                    padding: const .all(padding),
                    child: PendantAvatar(
                      e.face,
                      size: imgSize,
                      mid: e.mid,
                    ),
                  ),
                ),
              ),
            )
            .toList(),
      ),
    );
  }
}
