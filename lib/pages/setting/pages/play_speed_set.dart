import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart' hide ListTile;

import 'package:pilinarafuture/common/widgets/flutter/list_tile.dart';
import 'package:pilinarafuture/common/widgets/scaffold/simple_scaffold.dart';
import 'package:pilinarafuture/common/widgets/view_safe_area.dart';
import 'package:pilinarafuture/design/route_result.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/http/member.dart';
import 'package:pilinarafuture/http/search.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/common/search/search_type.dart';
import 'package:pilinarafuture/models/common/video/author_play_speed.dart';
import 'package:pilinarafuture/models/search/result.dart';
import 'package:pilinarafuture/pages/setting/widgets/switch_item.dart';
import 'package:pilinarafuture/plugin/pl_player/controller.dart';
import 'package:pilinarafuture/settings/settings.dart' show K, prefs;
import 'package:pilinarafuture/utils/filtering_text.dart';
import 'package:pilinarafuture/utils/storage_key.dart';
import 'package:pilinarafuture/utils/storage_pref.dart';

class PlaySpeedPage extends StatefulWidget {
  const PlaySpeedPage({super.key});

  @override
  State<PlaySpeedPage> createState() => _PlaySpeedPageState();
}

class _PlaySpeedPageState extends State<PlaySpeedPage> {
  late double playSpeedDefault = Pref.playSpeedDefault;
  late double longPressSpeedDefault = Pref.longPressSpeedDefault;
  late List<double> speedList = Pref.speedList;
  late bool enableAutoLongPressSpeed = Pref.enableAutoLongPressSpeed;
  late Map<int, AuthorPlaySpeed> authorPlaySpeeds = Pref.authorPlaySpeeds;
  List<({int id, String title, Icon icon})> sheetMenu = [
    (
      id: 1,
      title: tr('pages.setting.pages.play_speed_set.title_94f9acbe'),
      icon: const Icon(Icons.speed, size: 21),
    ),
    (
      id: 2,
      title: tr('pages.setting.pages.play_speed_set.title_bb7b970d'),
      icon: const Icon(Icons.speed_sharp, size: 21),
    ),
    (
      id: -1,
      title: tr('pages.setting.pages.play_speed_set.title_63e9093c'),
      icon: const Icon(Icons.delete_outline, size: 21),
    ),
  ];

  void _persistAuthorSpeeds(Map<int, AuthorPlaySpeed> next) {
    Pref.authorPlaySpeeds = next;
    setState(() => authorPlaySpeeds = next);
  }

  Future<void> _pickSpeed({
    required String title,
    required double initial,
    required ValueChanged<double> onPicked,
  }) async {
    if (speedList.isEmpty) {
      SmartDialog.showToast(
        tr('pages.setting.pages.play_speed_set.showtoast_f2009b55'),
      );
      return;
    }
    double selected = speedList.contains(initial) ? initial : speedList.first;
    final res = await showDialog<double>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(title),
          content: StatefulBuilder(
            builder: (context, setLocal) {
              return Wrap(
                spacing: 8,
                runSpacing: 8,
                children: speedList
                    .map(
                      (s) => ChoiceChip(
                        label: Text(s.toString()),
                        selected: selected == s,
                        onSelected: (_) => setLocal(() => selected = s),
                      ),
                    )
                    .toList(),
              );
            },
          ),
          actions: [
            TextButton(
              onPressed: () => finishRoute(context),
              child: Text(
                tr('pages.setting.pages.play_speed_set.text_2cd0f3be'),
              ),
            ),
            TextButton(
              onPressed: () => finishRoute(context, selected),
              child: Text(
                tr('pages.setting.pages.play_speed_set.text_fac2a67a'),
              ),
            ),
          ],
        );
      },
    );
    if (res != null) onPicked(res);
  }

  Future<void> _saveAuthorSpeed({
    required int mid,
    required String name,
  }) async {
    var resolvedName = name;
    final existing = authorPlaySpeeds[mid];
    if (existing != null) {
      SmartDialog.showToast(
        tr('pages.setting.pages.play_speed_set.showtoast_8802d22b'),
      );
      if (existing.name.isNotEmpty) {
        resolvedName = existing.name;
      }
    }

    await _pickSpeed(
      title: tr('pages.setting.pages.play_speed_set.title_fc6e5464', [
        resolvedName,
      ]),
      initial: existing?.speed ?? playSpeedDefault,
      onPicked: (speed) {
        final next = Map<int, AuthorPlaySpeed>.from(authorPlaySpeeds);
        next[mid] = AuthorPlaySpeed(mid: mid, name: resolvedName, speed: speed);
        _persistAuthorSpeeds(next);
        SmartDialog.showToast(
          tr('pages.setting.pages.play_speed_set.showtoast_1bd91a7d'),
        );
      },
    );
  }

  Future<void> onAddAuthorSpeed() async {
    final keywordCtrl = TextEditingController();
    final uidCtrl = TextEditingController();
    try {
      final result = await showDialog<({int mid, String name})>(
        context: context,
        builder: (context) {
          var searching = false;
          var uidSubmitting = false;
          var results = <SearchUserItemModel>[];
          return StatefulBuilder(
            builder: (context, setLocal) {
              Future<void> doSearch() async {
                final keyword = keywordCtrl.text.trim();
                if (keyword.isEmpty) {
                  SmartDialog.showToast(
                    tr('pages.setting.pages.play_speed_set.showtoast_c975aa81'),
                  );
                  return;
                }
                if (searching) return;
                setLocal(() {
                  searching = true;
                  results = <SearchUserItemModel>[];
                });
                try {
                  final res = await SearchHttp.searchByType<SearchUserData>(
                    searchType: SearchType.bili_user,
                    keyword: keyword,
                    page: 1,
                  );
                  if (!context.mounted) return;
                  if (res case Success(:final response)) {
                    setLocal(() {
                      results = response.list ?? <SearchUserItemModel>[];
                      searching = false;
                    });
                    if (results.isEmpty) {
                      SmartDialog.showToast(
                        tr(
                          'pages.setting.pages.play_speed_set.showtoast_b509e9d9',
                        ),
                      );
                    }
                  } else {
                    setLocal(() => searching = false);
                    SmartDialog.showToast(
                      tr(
                        'pages.setting.pages.play_speed_set.showtoast_9096bdbc',
                      ),
                    );
                  }
                } catch (_) {
                  if (!context.mounted) return;
                  setLocal(() => searching = false);
                  SmartDialog.showToast(
                    tr('pages.setting.pages.play_speed_set.showtoast_9096bdbc'),
                  );
                }
              }

              Future<void> onNextByUid() async {
                if (uidSubmitting) return;
                final mid = int.tryParse(uidCtrl.text.trim());
                if (mid == null || mid <= 0) {
                  SmartDialog.showToast(
                    tr('pages.setting.pages.play_speed_set.showtoast_5f3772eb'),
                  );
                  return;
                }
                setLocal(() => uidSubmitting = true);
                var name = 'UID:$mid';
                try {
                  final res = await MemberHttp.memberCardInfo(mid: mid);
                  if (res case Success(:final response)) {
                    final n = response.card?.name?.trim();
                    if (n != null && n.isNotEmpty) name = n;
                  }
                } catch (_) {}
                if (!context.mounted) return;
                finishRoute(context, (mid: mid, name: name));
              }

              return AlertDialog(
                title: Text(
                  tr('pages.setting.pages.play_speed_set.text_929ccde6'),
                ),
                content: SizedBox(
                  width: double.maxFinite,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextField(
                        controller: keywordCtrl,
                        textInputAction: TextInputAction.search,
                        decoration: InputDecoration(
                          labelText: tr(
                            'pages.setting.pages.play_speed_set.labeltext_1cd0ce34',
                          ),
                          border: const OutlineInputBorder(
                            borderRadius: BorderRadius.all(Radius.circular(6)),
                          ),
                        ),
                        onSubmitted: (_) => doSearch(),
                      ),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: searching ? null : doSearch,
                          child: Text(
                            tr(
                              'pages.setting.pages.play_speed_set.text_44ce7ae9',
                            ),
                          ),
                        ),
                      ),
                      if (searching) const LinearProgressIndicator(),
                      if (results.isNotEmpty)
                        SizedBox(
                          height: 180,
                          child: ListView.builder(
                            itemCount: results.length,
                            itemBuilder: (_, i) {
                              final u = results[i];
                              final mid = u.mid;
                              final uname = u.uname?.trim();
                              final title = (uname != null && uname.isNotEmpty)
                                  ? uname
                                  : 'UID:${mid ?? ''}';
                              return ListTile(
                                title: Text(title),
                                subtitle: Text(
                                  tr(
                                    'pages.setting.pages.play_speed_set.text_92942a6d',
                                    [mid ?? '-'],
                                  ),
                                ),
                                onTap: mid == null || mid <= 0
                                    ? null
                                    : () {
                                        finishRoute(context, (
                                          mid: mid,
                                          name: title,
                                        ));
                                      },
                              );
                            },
                          ),
                        ),
                      const Divider(),
                      TextField(
                        controller: uidCtrl,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        decoration: InputDecoration(
                          labelText: tr(
                            'pages.setting.pages.play_speed_set.labeltext_d88249f5',
                          ),
                          border: const OutlineInputBorder(
                            borderRadius: BorderRadius.all(Radius.circular(6)),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: () => finishRoute(context),
                    child: Text(
                      tr('pages.setting.pages.play_speed_set.text_2cd0f3be'),
                    ),
                  ),
                  TextButton(
                    onPressed: uidSubmitting ? null : onNextByUid,
                    child: Text(
                      tr('pages.setting.pages.play_speed_set.text_acfc4e74'),
                    ),
                  ),
                ],
              );
            },
          );
        },
      );
      if (result == null) return;
      await _saveAuthorSpeed(mid: result.mid, name: result.name);
    } finally {
      keywordCtrl.dispose();
      uidCtrl.dispose();
    }
  }

  // 添加自定义倍速
  void onAddSpeed() {
    String initialValue = '';
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr('pages.setting.pages.play_speed_set.text_c6428e35')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 12),
            TextFormField(
              autofocus: true,
              initialValue: initialValue,
              keyboardType: const .numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: tr(
                  'pages.setting.pages.play_speed_set.labeltext_314c39b8',
                ),
                border: const OutlineInputBorder(
                  borderRadius: .all(.circular(6)),
                ),
              ),
              onChanged: (value) => initialValue = value,
              inputFormatters: FilteringText.decimal,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => finishRoute(context),
            child: Text(
              tr('pages.setting.pages.play_speed_set.text_2cd0f3be'),
              style: TextStyle(color: Theme.of(context).colorScheme.outline),
            ),
          ),
          TextButton(
            onPressed: () {
              try {
                final val = double.parse(initialValue);
                if (speedList.contains(val)) {
                  SmartDialog.showToast(
                    tr('pages.setting.pages.play_speed_set.showtoast_ea200353'),
                  );
                } else {
                  finishRoute(context);
                  speedList
                    ..add(val)
                    ..sort();
                  prefs.write(K.speedsList.to(speedList));
                  setState(() {});
                }
              } catch (e) {
                SmartDialog.showToast(e.toString());
              }
            },
            child: Text(tr('pages.setting.pages.play_speed_set.text_36f33ada')),
          ),
        ],
      ),
    );
  }

  // 设定倍速弹窗
  void showBottomSheet(ThemeData theme, int index) {
    showModalBottomSheet(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      clipBehavior: Clip.hardEdge,
      constraints: BoxConstraints(
        maxWidth: min(640, MediaQuery.sizeOf(context).shortestSide),
      ),
      builder: (context) {
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 10),
            ...sheetMenu.map(
              (item) => ListTile(
                enabled: enableAutoLongPressSpeed && item.id == 2
                    ? false
                    : true,
                onTap: () {
                  finishRoute(context);
                  menuAction(index, item.id);
                },
                minLeadingWidth: 0,
                iconColor: theme.colorScheme.onSurface,
                leading: item.icon,
                title: Text(item.title, style: const TextStyle(fontSize: 14)),
              ),
            ),
            SizedBox(height: 25 + MediaQuery.viewPaddingOf(context).bottom),
          ],
        );
      },
    );
  }

  //
  void menuAction(int index, int id) {
    double speed = speedList[index];
    // 设置
    if (id == 1) {
      // 设置默认倍速
      playSpeedDefault = speed;
      prefs.write(K.playSpeedDefault.to(playSpeedDefault));
    } else if (id == 2) {
      // 设置默认长按倍速
      longPressSpeedDefault = speed;
      prefs.write(K.longPressSpeedDefault.to(longPressSpeedDefault));
    } else if (id == -1) {
      if ([1.0, playSpeedDefault, longPressSpeedDefault].contains(speed)) {
        SmartDialog.showToast(
          tr('pages.setting.pages.play_speed_set.showtoast_69c17bdc'),
        );
        return;
      }
      speedList.removeAt(index);
      prefs.write(K.speedsList.to(speedList));
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SimpleScaffold(
      appBar: AppBar(
        title: Text(tr('pages.setting.pages.play_speed_set.text_7cf512a0')),
        actions: [
          TextButton(
            onPressed: () async {
              await prefs.reset(K.speedsList);
              speedList = Pref.speedList;
              setState(() {});
            },
            child: Text(tr('pages.setting.pages.play_speed_set.text_cb5d682b')),
          ),
          const SizedBox(width: 16),
        ],
      ),
      body: ViewSafeArea(
        child: ListView(
          padding: .only(
            bottom: MediaQuery.viewPaddingOf(context).bottom + 100,
          ),
          children: [
            Padding(
              padding: const EdgeInsets.only(
                left: 14,
                right: 14,
                top: 6,
                bottom: 0,
              ),
              child: Text(
                tr('pages.setting.pages.play_speed_set.text_173c0689'),
                style: TextStyle(color: theme.colorScheme.outline),
              ),
            ),
            ListTile(
              title: Text(
                tr('pages.setting.pages.play_speed_set.text_36d80e8e'),
              ),
              subtitle: Text(playSpeedDefault.toString()),
            ),
            SetSwitchItem(
              title: tr('pages.setting.pages.play_speed_set.title_9e9fef11'),
              subtitle: tr(
                'pages.setting.pages.play_speed_set.subtitle_a47fd53c',
              ),
              setKey: SettingBoxKey.enableAutoLongPressSpeed,
              defaultVal: enableAutoLongPressSpeed,
              onChanged: (val) =>
                  setState(() => enableAutoLongPressSpeed = val),
            ),
            SetSwitchItem(
              title: tr('pages.setting.pages.play_speed_set.title_6ad44324'),
              subtitle: tr(
                'pages.setting.pages.play_speed_set.subtitle_27360293',
              ),
              setKey: SettingBoxKey.enableLongPressSpeedLock,
              defaultVal: true,
              onChanged: (val) {
                if (!val) {
                  PlPlayerController.instance?.releaseSpeedLock();
                }
              },
            ),
            if (!enableAutoLongPressSpeed)
              ListTile(
                title: Text(
                  tr('pages.setting.pages.play_speed_set.text_de112f61'),
                ),
                subtitle: Text(longPressSpeedDefault.toString()),
              ),
            Padding(
              padding: const EdgeInsets.only(
                left: 14,
                right: 14,
                bottom: 10,
                top: 20,
              ),
              child: Row(
                children: [
                  Text(
                    tr('pages.setting.pages.play_speed_set.text_73aaedaa'),
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(width: 12),
                  TextButton(
                    onPressed: onAddSpeed,
                    child: Text(
                      tr('pages.setting.pages.play_speed_set.text_7a8a11ea'),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(left: 18, right: 18, bottom: 30),
              child: Wrap(
                alignment: WrapAlignment.start,
                spacing: 8,
                runSpacing: 2,
                children: List.generate(
                  speedList.length,
                  (index) => FilledButton.tonal(
                    style: FilledButton.styleFrom(tapTargetSize: .padded),
                    onPressed: () => showBottomSheet(theme, index),
                    child: Text(speedList[index].toString()),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(
                left: 14,
                right: 14,
                top: 12,
                bottom: 6,
              ),
              child: Row(
                children: [
                  Text(
                    tr('pages.setting.pages.play_speed_set.text_b9c001b4'),
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(width: 12),
                  TextButton(
                    onPressed: onAddAuthorSpeed,
                    child: Text(
                      tr('pages.setting.pages.play_speed_set.text_7a8a11ea'),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(left: 14, right: 14, bottom: 8),
              child: Text(
                tr('pages.setting.pages.play_speed_set.text_a0f2c2c1'),
                style: TextStyle(
                  color: theme.colorScheme.outline,
                  fontSize: 12,
                ),
              ),
            ),
            if (authorPlaySpeeds.isEmpty)
              ListTile(
                title: Text(
                  tr('pages.setting.pages.play_speed_set.text_30b625c9'),
                ),
              )
            else
              ...authorPlaySpeeds.values.map((item) {
                return ListTile(
                  title: Text(item.name),
                  subtitle: Text(
                    tr('pages.setting.pages.play_speed_set.text_92942a6d', [
                      item.mid,
                    ]),
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        tr('pages.setting.pages.play_speed_set.text_17c1da00', [
                          item.speed,
                        ]),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () {
                          final next = Map<int, AuthorPlaySpeed>.from(
                            authorPlaySpeeds,
                          )..remove(item.mid);
                          _persistAuthorSpeeds(next);
                        },
                      ),
                    ],
                  ),
                  onTap: () => _pickSpeed(
                    title: tr(
                      'pages.setting.pages.play_speed_set.title_77e5b52f',
                      [item.name],
                    ),
                    initial: item.speed,
                    onPicked: (speed) {
                      final next = Map<int, AuthorPlaySpeed>.from(
                        authorPlaySpeeds,
                      );
                      next[item.mid] = item.copyWith(speed: speed);
                      _persistAuthorSpeeds(next);
                    },
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }
}
