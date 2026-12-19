import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/common/widgets/loading_widget/http_error.dart';
import 'package:pilinarafuture/common/widgets/scaffold/simple_scaffold.dart';
import 'package:pilinarafuture/common/widgets/view_insets_safe_area.dart';
import 'package:pilinarafuture/common/widgets/view_sliver_safe_area.dart';
import 'package:pilinarafuture/pages/search/controller.dart'
    show DebounceStreamState;
import 'package:pilinarafuture/pages/setting/models/dm_settings.dart';
import 'package:pilinarafuture/pages/setting/models/dynamics_settings.dart';
import 'package:pilinarafuture/pages/setting/models/extra_settings.dart';
import 'package:pilinarafuture/pages/setting/models/model.dart';
import 'package:pilinarafuture/pages/setting/models/play_settings.dart';
import 'package:pilinarafuture/pages/setting/models/privacy_settings.dart';
import 'package:pilinarafuture/pages/setting/models/recommend_settings.dart';
import 'package:pilinarafuture/pages/setting/models/reply_settings.dart';
import 'package:pilinarafuture/pages/setting/models/style_settings.dart';
import 'package:pilinarafuture/pages/setting/models/video_settings.dart';
import 'package:pilinarafuture/utils/grid.dart';
import 'package:pilinarafuture/utils/waterfall.dart';
import 'package:pilinarafuture/pages/setting/models/roaming_settings.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';

class SettingsSearchPage extends StatefulWidget {
  const SettingsSearchPage({super.key});

  @override
  State<SettingsSearchPage> createState() => _SettingsSearchPageState();
}

class _SettingsSearchPageState
    extends DebounceStreamState<SettingsSearchPage, String> {
  final _textEditingController = TextEditingController();
  final RxList<SettingsModel> _list = <SettingsModel>[].obs;
  late final _settings = [
    ...roamingSettings,
    ...extraSettings,
    ...dmSettings,
    ...replySettings,
    ...privacySettings,
    ...recommendSettings,
    ...dynamicsSettings,
    ...videoSettings,
    ...dmSettings,
    ...replySettings,
    ...playSettings,
    ...styleSettings,
  ];

  @override
  void onValueChanged(String value) {
    if (value.isEmpty) {
      _list.clear();
    } else {
      value = value.toLowerCase();
      _list.value = _settings
          .where(
            (item) =>
                item.effectiveTitle.toLowerCase().contains(value) ||
                item.effectiveSubtitle?.toLowerCase().contains(value) == true,
          )
          .toList();
    }
  }

  @override
  void dispose() {
    _textEditingController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SimpleScaffold(
      appBar: AppBar(
        actions: [
          IconButton(
            onPressed: () {
              if (_textEditingController.text.isNotEmpty) {
                _textEditingController.clear();
                _list.clear();
              } else {
                Get.back();
              }
            },
            icon: const Icon(Icons.clear),
          ),
          const SizedBox(width: 10),
        ],
        title: TextField(
          autofocus: true,
          controller: _textEditingController,
          textAlignVertical: TextAlignVertical.center,
          onChanged: ctr!.add,
          decoration: InputDecoration(
            isDense: true,
            hintText: tr('pages.settings_search.view.hinttext_44ce7ae9'),
            visualDensity: .standard,
            border: InputBorder.none,
          ),
        ),
      ),
      body: ViewInsetsSafeArea(
        child: CustomScrollView(
          slivers: [
            ViewSliverSafeArea(
              sliver: Obx(
                () => _list.isEmpty
                    ? const HttpError()
                    : SliverMasonryGrid(
                        gridDelegate: gridDelegate,
                        delegate: SliverChildBuilderDelegate(
                          (context, index) => _list[index].widget,
                          childCount: _list.length,
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  late final gridDelegate = SliverSimpleGridDelegateWithMaxCrossAxisExtent_(
    maxCrossAxisExtent: Grid.smallCardWidth * 2,
  );
}
