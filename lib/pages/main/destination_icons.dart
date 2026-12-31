import 'package:pilinarafuture/common/widgets/custom_icon.dart';
import 'package:pilinarafuture/models/common/nav_bar_config.dart';
import 'package:material_ui/material_ui.dart';

extension DestinationIcons on NavigationBarType {
  Icon get icon => switch (this) {
    .home => const Icon(Icons.home_outlined),
    .dynamics => const Icon(CustomIcons.motion_photos_on_outlined),
    .mine => const Icon(Icons.person_outline),
    .shorts => const Icon(Icons.smart_display_outlined),
  };

  Icon get selectIcon => switch (this) {
    .home => const Icon(Icons.home),
    .dynamics => const Icon(CustomIcons.motion_photos_on),
    .mine => const Icon(Icons.person),
    .shorts => const Icon(Icons.smart_display),
  };
}
