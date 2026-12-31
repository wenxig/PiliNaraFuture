import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/pages/follow_type/followed/controller.dart';
import 'package:pilinarafuture/pages/follow_type/view.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/routes/_session/followed/input.dart';
import 'package:pilinarafuture/routes/_session/members.dart';
import 'package:pilinarafuture/utils/parse_int.dart';
import 'package:pilinarafuture/utils/utils.dart';

class FollowedPage extends StatefulWidget {
  final FollowedBy input;

  const FollowedPage({required this.input, super.key});

  @override
  State<FollowedPage> createState() => _FollowedPageState();

  static void toFollowedPage({dynamic mid, String? name}) {
    if (mid == null) return;
    nav.push(followedTarget((mid: safeToInt(mid), name: name)));
  }
}

class _FollowedPageState extends FollowTypePageState<FollowedPage> {
  @override
  late final controller = Get.put(
    FollowedController(widget.input.mid, widget.input.name),
    tag: Utils.generateRandomString(8),
  );

  @override
  PreferredSizeWidget get appBar => AppBar(
    title: SignalBuilder(
      builder: (_) => Text(
        tr('pages.follow_type.followed.view.text_439a0659', [
          controller.total.value,
          controller.name.value ?? 'TA',
        ]),
      ),
    ),
  );
}
