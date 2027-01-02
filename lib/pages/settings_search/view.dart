import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:material_ui/material_ui.dart';
import 'package:signals_core/signals_core.dart' show signal;
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/common/widgets/scaffold/simple_scaffold.dart';
import 'package:pilinarafuture/common/widgets/view_sliver_safe_area.dart';
import 'package:pilinarafuture/design/debounced_input.dart';
import 'package:pilinarafuture/design/motion/entry.dart';
import 'package:pilinarafuture/design/route_result.dart';
import 'package:pilinarafuture/design/view_insets.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/common/setting_type.dart';
import 'package:pilinarafuture/models/shorts_background_mode.dart';
import 'package:pilinarafuture/pages/setting/catalog.dart';
import 'package:pilinarafuture/pages/setting/models/model.dart';
import 'package:pilinarafuture/pages/setting/sections.dart';
import 'package:pilinarafuture/presentation/card_grid.dart';
import 'package:pilinarafuture/settings/catalog_index.dart';
import 'package:pilinarafuture/utils/waterfall.dart';

class SettingsSearchPage extends StatefulWidget {
  const SettingsSearchPage({super.key});

  @override
  State<SettingsSearchPage> createState() => _SettingsSearchPageState();
}

class _SettingsSearchPageState
    extends DebouncedInputState<SettingsSearchPage, String> {
  final _textEditingController = TextEditingController();
  final _results = signal<List<SettingsModel>?>(null);
  late final _settings = _buildIndex();

  SettingsIndex<SettingsModel> _buildIndex() {
    final generated = catalogEntries().toList();
    final ids = {for (final (n, _) in generated) n.id};
    final models = SettingsIndex<SettingsModel>();
    for (final type in SettingType.values) {
      for (final item in type.settings) {
        if (item is SwitchModel && ids.contains(item.field.address)) continue;
        if (item is PopupModel<ShortsBackgroundMode>) continue;
        if (item is NormalModel && ids.contains(item.id)) continue;
        final row = switch (item) {
          NormalModel() => item,
          SplitModel() => item.normalModel,
          _ => null,
        };
        if (row != null && (row.getSubtitle != null || row.getTitle != null)) {
          models.add(
            item,
            type.title,
            null,
            extra: () =>
                [item.effectiveTitle, ?item.effectiveSubtitle].join(' '),
          );
        } else {
          models.add(
            item,
            item.effectiveTitle,
            [type.title, ?item.effectiveSubtitle].join(' '),
          );
        }
      }
    }
    for (final entry in generated) {
      final (node, path) = entry;
      models.add(
        WidgetModel(
          child: CatalogTile(key: ValueKey(node.id), node: node, path: path),
          searchTitle: entry.title,
          searchSubtitle: entry.hints,
        ),
        entry.title,
        entry.hints,
      );
    }
    return models;
  }

  @override
  void onValueChanged(String value) {
    _results.value = value.trim().isEmpty ? null : _settings.matching(value);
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
                dismissRoute(context);
              }
            },
            tooltip: tr('settings.clearSearch'),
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
                  if (rows == null || rows.isEmpty) {
                    return SliverFillRemaining(
                      hasScrollBody: false,
                      child: Center(
                        child: EntryFade(
                          key: ValueKey(rows == null),
                          child: Padding(
                            padding: const .all(24),
                            child: Text(
                              rows == null
                                  ? tr('settings.queryHelp')
                                  : tr('settings.empty'),
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.bodyLarge
                                  ?.copyWith(
                                    color: ColorScheme.of(context)
                                        .onSurfaceVariant,
                                  ),
                            ),
                          ),
                        ),
                      ),
                    );
                  }
                  return SliverMasonryGrid(
                    gridDelegate: gridDelegate,
                    delegate: SliverChildBuilderDelegate(
                      (context, index) => KeyedSubtree(
                        key: ObjectKey(rows[index]),
                        child: rows[index].widget,
                      ),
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
