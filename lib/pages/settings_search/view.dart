import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:material_ui/material_ui.dart';
import 'package:signals_core/signals_core.dart' show signal;
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/common/widgets/loading_widget/http_error.dart';
import 'package:pilinarafuture/common/widgets/scaffold/simple_scaffold.dart';
import 'package:pilinarafuture/common/widgets/view_sliver_safe_area.dart';
import 'package:pilinarafuture/design/debounced_input.dart';
import 'package:pilinarafuture/design/view_insets.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/common/setting_type.dart';
import 'package:pilinarafuture/models/shorts_background_mode.dart';
import 'package:pilinarafuture/pages/setting/catalog.dart';
import 'package:pilinarafuture/pages/setting/models/model.dart';
import 'package:pilinarafuture/pages/setting/sections.dart';
import 'package:pilinarafuture/presentation/card_grid.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/utils/waterfall.dart';

class SettingsSearchPage extends StatefulWidget {
  const SettingsSearchPage({super.key});

  @override
  State<SettingsSearchPage> createState() => _SettingsSearchPageState();
}

class _SettingsSearchPageState
    extends DebouncedInputState<SettingsSearchPage, String> {
  final _textEditingController = TextEditingController();
  final _results = signal<List<SettingsModel>>(const []);
  late final _settings = _buildIndex();

  List<SettingsModel> _buildIndex() {
    final generated = catalogEntries().toList();
    final ids = {for (final (n, _) in generated) n.id};
    final models = <SettingsModel>[];
    for (final type in SettingType.values) {
      for (final item in type.settings) {
        if (item is SwitchModel && ids.contains(item.field.address)) continue;
        if (item is PopupModel<ShortsBackgroundMode>) continue;
        if (item is NormalModel && ids.contains(item.id)) continue;
        models.add(item);
      }
    }
    for (final (node, path) in generated) {
      models.add(
        WidgetModel(
          child: CatalogTile(key: ValueKey(node.id), node: node, path: path),
          searchTitle: tr(node.title),
          searchSubtitle: [
            path,
            if (node.description != null) tr(node.description!),
            if (node.field is BackgroundKey)
              ...ShortsBackgroundMode.values.map((e) => e.label),
          ].join(' '),
        ),
      );
    }
    return models;
  }

  @override
  void onValueChanged(String value) {
    if (value.isEmpty) {
      _results.value = const [];
    } else {
      value = value.toLowerCase();
      _results.value = _settings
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
    _results.dispose();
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
                replaceInput('');
              } else {
                Navigator.of(context).pop();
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
          onChanged: schedule,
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
              sliver: SignalBuilder(
                builder: (_) {
                  final rows = _results.value;
                  if (rows.isEmpty) return const HttpError();
                  return SliverMasonryGrid(
                    gridDelegate: gridDelegate,
                    delegate: SliverChildBuilderDelegate(
                      (context, index) => rows[index].widget,
                      childCount: rows.length,
                    ),
                  );
                },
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
