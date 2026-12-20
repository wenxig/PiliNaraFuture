import 'package:pilinarafuture/utils/storage_key.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/common/widgets/pair.dart';
import 'package:pilinarafuture/common/widgets/reorder_mixin.dart';
import 'package:pilinarafuture/common/widgets/scaffold/simple_scaffold.dart';
import 'package:pilinarafuture/models/common/enum_with_label.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';

class BarSetPage extends StatefulWidget {
  const BarSetPage({super.key});

  @override
  State<BarSetPage> createState() => _BarSetPageState();
}

class _BarSetPageState extends State<BarSetPage> with ReorderMixin {
  late final StoredKey<List<Object?>> key;
  late final String title;
  late final List<Pair<EnumWithLabel, bool>> list;
  late EdgeInsets padding;

  @override
  void initState() {
    super.initState();
    final Map<String, dynamic> args = Get.arguments;
    key = switch (args['key']) {
      SettingBoxKey.tabBarSort => K.tabBarSort,
      SettingBoxKey.navBarSort => K.navBarSort,
      _ => throw ArgumentError('未知导航栏'),
    };
    title = args['title'];
    final List? cache = prefs.stored(key);
    list = (args['defaultBars'] as List<EnumWithLabel>)
        .map((e) => Pair(first: e, second: cache?.contains(e.index) ?? true))
        .toList();
    if (cache != null && cache.isNotEmpty) {
      final cacheIndex = {for (int i = 0; i < cache.length; i++) cache[i]: i};
      list.sort((a, b) {
        final indexA = cacheIndex[a.first.index] ?? cacheIndex.length;
        final indexB = cacheIndex[b.first.index] ?? cacheIndex.length;
        return indexA.compareTo(indexB);
      });
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final viewPad = MediaQuery.viewPaddingOf(context);
    padding = .only(top: 10, right: viewPad.right + 34, bottom: viewPad.bottom);
  }

  void saveEdit() {
    prefs.write(
      key.to(
        list.where((e) => e.second).map((e) => e.first.index).toList(),
      ),
    );
    SmartDialog.showToast(tr('pages.setting.pages.bar_set.showtoast_0cc12175'));
  }

  void onReset() {
    Get.back();
    prefs.remove(key);
    SmartDialog.showToast(tr('pages.setting.pages.bar_set.showtoast_75d1ba66'));
  }

  void onReorderItem(int oldIndex, int newIndex) {
    list.insert(newIndex, list.removeAt(oldIndex));
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return SimpleScaffold(
      appBar: AppBar(
        title: Text(tr('pages.setting.pages.bar_set.text_239d0755', [title])),
        actions: [
          TextButton(
            onPressed: onReset,
            child: Text(tr('pages.setting.pages.bar_set.text_cb5d682b')),
          ),
          TextButton(
            onPressed: saveEdit,
            child: Text(tr('pages.setting.pages.bar_set.text_a3030bf8')),
          ),
          const SizedBox(width: 12),
        ],
      ),
      body: ReorderableListView(
        onReorderItem: onReorderItem,
        proxyDecorator: proxyDecorator,
        footer: Padding(
          padding: padding,
          child: Align(
            alignment: Alignment.centerRight,
            child: Text(tr('pages.setting.pages.bar_set.text_9b7cace5')),
          ),
        ),
        children: list
            .map(
              (e) => CheckboxListTile(
                key: ValueKey(e.hashCode),
                value: e.second,
                onChanged: (bool? value) {
                  e.second = value!;
                  setState(() {});
                },
                title: Text(e.first.label),
                secondary: const Icon(Icons.drag_indicator_rounded),
              ),
            )
            .toList(),
      ),
    );
  }
}
