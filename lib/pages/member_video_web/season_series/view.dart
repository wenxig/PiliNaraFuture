import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/models/common/member/archive_sort_type_app.dart';
import 'package:pilinarafuture/models/common/member/web_ss_type.dart';
import 'package:pilinarafuture/models_new/member/season_web/archive.dart';
import 'package:pilinarafuture/models_new/member/season_web/data.dart';
import 'package:pilinarafuture/pages/member_video_web/base/view.dart';
import 'package:pilinarafuture/pages/member_video_web/season_series/controller.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/routes/_session/ss-web/input.dart';
import 'package:pilinarafuture/runtime/view_model.dart';

class MemberSSWeb extends StatefulWidget {
  final ArchiveSeries input;

  const MemberSSWeb({required this.input, super.key});

  @override
  State<MemberSSWeb> createState() => _MemberSSWebState();

  static Future<void>? toMemberSSWeb({
    required WebSsType type,
    required Object id,
    required Object mid,
    required String name,
  }) {
    return nav.push(
      ssWebTarget((
        type: type,
        id: id,
        mid: mid,
        name: name,
      )),
    );
  }
}

class _MemberSSWebState
    extends
        BaseVideoWebState<
          MemberSSWeb,
          SeasonWebData,
          SeasonArchive,
          ArchiveSortTypeApp
        >
    with ModelOwner {
  @override
  String get name => widget.input.name;

  @override
  late final MemberSSWebCtr controller;

  @override
  void initState() {
    super.initState();
    controller = own(MemberSSWebCtr(widget.input));
  }

  @override
  List<ArchiveSortTypeApp> get values => ArchiveSortTypeApp.values;
}
