import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/pages/follow_type/follow_same/controller.dart';
import 'package:pilinarafuture/pages/follow_type/view.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/routes/_session/members.dart';
import 'package:pilinarafuture/routes/_session/same-following/input.dart';
import 'package:pilinarafuture/utils/parse_int.dart';
import 'package:pilinarafuture/utils/utils.dart';

class FollowSamePage extends StatefulWidget {
  final FollowedBy input;

  const FollowSamePage({required this.input, super.key});

  @override
  State<FollowSamePage> createState() => _FollowSamePageState();

  static void toFollowSamePage({dynamic mid, String? name}) {
    if (mid == null) return;
    nav.push(sameFollowingTarget((mid: safeToInt(mid), name: name)));
  }
}

class _FollowSamePageState extends FollowTypePageState<FollowSamePage> {
  @override
  late final controller = Get.put(
    FollowSameController(widget.input.mid, widget.input.name),
    tag: Utils.generateRandomString(8),
  );

  @override
  PreferredSizeWidget get appBar => AppBar(
    title: SignalBuilder(
      builder: (_) {
        final name = controller.name.value;
        return Text(
          tr('pages.follow_type.follow_same.view.text_ae1e719a', [
            name == null
                ? ''
                : tr('pages.follow_type.follow_same.view.argument_47c0e247', [
                    name,
                  ]),
          ]),
        );
      },
    ),
  );
}
