import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/utils/platform_utils.dart';

import 'package:pilinarafuture/models/common/video/base_quality.dart';
import 'package:pilinarafuture/models/common/video/video_decode_type.dart';
import 'package:pilinarafuture/pages/setting/models/model.dart';
import 'package:pilinarafuture/pages/setting/widgets/cdn_node_dialog.dart';
import 'package:pilinarafuture/pages/setting/widgets/cdn_select_dialog.dart';
import 'package:pilinarafuture/pages/setting/widgets/multi_select_dialog.dart';
import 'package:pilinarafuture/pages/setting/widgets/ordered_multi_select_dialog.dart';
import 'package:pilinarafuture/pages/setting/widgets/select_dialog.dart';
import 'package:pilinarafuture/plugin/pl_player/models/audio_output_type.dart';
import 'package:pilinarafuture/plugin/pl_player/models/hwdec_type.dart';
import 'package:pilinarafuture/services/service_locator.dart';
import 'package:pilinarafuture/utils/filtering_text.dart';
import 'package:pilinarafuture/utils/storage.dart';
import 'package:pilinarafuture/utils/storage_key.dart';
import 'package:pilinarafuture/utils/storage_pref.dart';
import 'package:pilinarafuture/utils/video_utils.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show FilteringTextInputFormatter;
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:get/get.dart';
import 'package:material_design_icons_flutter/material_design_icons_flutter.dart';
import 'package:material_ui/material_ui.dart';

NormalModel get videoCdnSetting => NormalModel(
  title: tr('pages.setting.models.video_settings.title_7121f01e'),
  leading: const Icon(MdiIcons.cloudPlusOutline),
  getSubtitle: () {
    final base = '当前使用：${VideoUtils.effectiveCdnDesc()}，部分 CDN 可能失效，如无法播放请尝试切换';
    // Thread Ripper 开启时节点偏好旁路（互斥语义）
    return Pref.enableThreadRipper
        ? tr('pages.setting.models.video_settings.getsubtitle_0a4f816d', [base])
        : base;
  },
  onTap: _showCDNDialog,
);

final cdnSpeedTestSetting = SwitchModel(
  title: tr('pages.setting.models.video_settings.title_e79933a0'),
  leading: Icon(Icons.speed),
  subtitle: tr('pages.setting.models.video_settings.subtitle_8ca12374'),
  setKey: SettingBoxKey.cdnSpeedTest,
  defaultVal: true,
);

List<SettingsModel> get videoSettings => [
  SwitchModel(
    title: tr('pages.setting.models.video_settings.title_f80c7980'),
    subtitle: tr('pages.setting.models.video_settings.subtitle_26a059d6'),
    leading: Icon(Icons.flash_on_outlined),
    setKey: SettingBoxKey.enableHA,
    defaultVal: true,
  ),
  SwitchModel(
    title: tr('pages.setting.models.video_settings.title_ec3f4049'),
    subtitle: tr('pages.setting.models.video_settings.subtitle_2f3e9b7d'),
    leading: Icon(Icons.hd_outlined),
    setKey: SettingBoxKey.p1080,
    defaultVal: true,
  ),
  NormalModel(
    title: tr('pages.setting.models.video_settings.title_ea2964ae'),
    subtitle: tr('pages.setting.models.video_settings.subtitle_c7137b35'),
    leading: const Icon(Icons.perm_data_setting_outlined),
    getTrailing: (theme) => IgnorePointer(
      child: Transform.scale(
        scale: 0.8,
        alignment: Alignment.centerRight,
        child: Switch(
          value: true,
          onChanged: (_) {},
          thumbIcon: WidgetStateProperty.all(
            const Icon(Icons.lock_outline_rounded),
          ),
        ),
      ),
    ),
  ),
  videoCdnSetting,
  NormalModel(
    title: tr('pages.setting.models.video_settings.title_528e3740'),
    leading: const Icon(MdiIcons.cloudPlusOutline),
    getSubtitle: () =>
        tr('pages.setting.models.video_settings.getsubtitle_99e02600', [
          Pref.liveCdnUrl ??
              tr('pages.setting.models.video_settings.argument_844b8cc8'),
        ]),
    onTap: _showLiveCDNDialog,
  ),
  cdnSpeedTestSetting,
  SwitchModel(
    title: tr('pages.setting.models.video_settings.title_e079cda7'),
    subtitle: tr('pages.setting.models.video_settings.subtitle_9e5199e6'),
    leading: const Icon(MdiIcons.musicNotePlus),
    setKey: SettingBoxKey.disableAudioCDN,
    defaultVal: false,
    onChanged: (value) => VideoUtils.disableAudioCDN = value,
  ),
  SwitchModel(
    title: tr('pages.setting.models.video_settings.title_f4af27ba'),
    leading: Icon(Icons.radar),
    subtitle: tr('pages.setting.models.video_settings.subtitle_c0de6ea3'),
    setKey: SettingBoxKey.enableThreadRipper,
    defaultVal: true,
  ),
  SwitchModel(
    title: tr('pages.setting.models.video_settings.title_9d9f4948'),
    leading: Icon(Icons.block),
    subtitle: tr('pages.setting.models.video_settings.subtitle_45ebb654'),
    setKey: SettingBoxKey.threadRipperBlockPcdn,
    defaultVal: true,
  ),
  if (PlatformUtils.isAndroid || PlatformUtils.isIOS)
    NormalModel(
      title: tr('pages.setting.models.video_settings.title_6ee257b2'),
      leading: const Icon(Icons.video_settings_outlined),
      getSubtitle: () {
        final qa = Pref.defaultVideoQaHalfScreen;
        if (qa == null) {
          return tr(
            'pages.setting.models.video_settings.getsubtitle_f7afe4d5',
            [
              VideoQuality.fromCode(Pref.defaultVideoQa).desc,
              VideoQuality.fromCode(Pref.defaultVideoQaCellular).desc,
            ],
          );
        }
        // 半屏实际画质 = min(半屏设置, 当前网络的全屏画质)，被夹持时提示实际值
        final clamped = [
          if (Pref.defaultVideoQa < qa)
            tr('pages.setting.models.video_settings.clamped_fdff9e87', [
              VideoQuality.fromCode(Pref.defaultVideoQa).desc,
            ]),
          if (Pref.defaultVideoQaCellular < qa)
            tr('pages.setting.models.video_settings.clamped_0664edc2', [
              VideoQuality.fromCode(Pref.defaultVideoQaCellular).desc,
            ]),
        ];
        final desc = VideoQuality.fromCode(qa).desc;
        return clamped.isEmpty
            ? tr('pages.setting.models.video_settings.getsubtitle_f3549697', [
                desc,
              ])
            : tr('pages.setting.models.video_settings.getsubtitle_22d0a842', [
                desc,
                clamped.join('｜'),
              ]);
      },
      onTap: _showVideoQaHalfScreenDialog,
    ),
  NormalModel(
    title: tr('pages.setting.models.video_settings.title_58df37d0'),
    leading: const Icon(Icons.video_settings_outlined),
    getSubtitle: () => tr(
      'pages.setting.models.video_settings.getsubtitle_f3549697',
      [VideoQuality.fromCode(Pref.defaultVideoQa).desc],
    ),
    onTap: _showVideoQaDialog,
  ),
  NormalModel(
    title: tr('pages.setting.models.video_settings.title_5de68a42'),
    leading: const Icon(Icons.video_settings_outlined),
    getSubtitle: () => tr(
      'pages.setting.models.video_settings.getsubtitle_f3549697',
      [VideoQuality.fromCode(Pref.defaultVideoQaCellular).desc],
    ),
    onTap: _showVideoCellularQaDialog,
  ),
  NormalModel(
    title: tr('pages.setting.models.video_settings.title_d91d1e07'),
    leading: const Icon(MdiIcons.eyeOffOutline),
    getSubtitle: () {
      final blocked = Pref.blockedVideoQualities;
      if (blocked.isEmpty)
        return tr('pages.setting.models.video_settings.getsubtitle_f82ce5da');
      final desc = VideoQuality.values
          .where((e) => blocked.contains(e.code))
          .map((e) => e.desc)
          .join('、');
      return tr('pages.setting.models.video_settings.getsubtitle_ba7990f1', [
        desc,
      ]);
    },
    onTap: _showBlockedVideoQaDialog,
  ),
  NormalModel(
    title: tr('pages.setting.models.video_settings.title_58bc6b23'),
    leading: const Icon(Icons.music_video_outlined),
    getSubtitle: () => tr(
      'pages.setting.models.video_settings.getsubtitle_c26d09d6',
      [AudioQuality.fromCode(Pref.defaultAudioQa).desc],
    ),
    onTap: _showAudioQaDialog,
  ),
  NormalModel(
    title: tr('pages.setting.models.video_settings.title_53e3f533'),
    leading: const Icon(Icons.music_video_outlined),
    getSubtitle: () => tr(
      'pages.setting.models.video_settings.getsubtitle_c26d09d6',
      [AudioQuality.fromCode(Pref.defaultAudioQaCellular).desc],
    ),
    onTap: _showAudioCellularQaDialog,
  ),
  NormalModel(
    title: tr('pages.setting.models.video_settings.title_41fb1b55'),
    leading: const Icon(Icons.video_settings_outlined),
    getSubtitle: () => tr(
      'pages.setting.models.video_settings.getsubtitle_f3549697',
      [LiveQuality.fromCode(Pref.liveQuality).desc],
    ),
    onTap: _showLiveQaDialog,
  ),
  NormalModel(
    title: tr('pages.setting.models.video_settings.title_01b46797'),
    leading: const Icon(Icons.video_settings_outlined),
    getSubtitle: () => tr(
      'pages.setting.models.video_settings.getsubtitle_f3549697',
      [LiveQuality.fromCode(Pref.liveQualityCellular).desc],
    ),
    onTap: _showLiveCellularQaDialog,
  ),
  NormalModel(
    title: tr('pages.setting.models.video_settings.title_1cd1e9e3'),
    leading: const Icon(Icons.movie_creation_outlined),
    getSubtitle: () => tr(
      'pages.setting.models.video_settings.getsubtitle_f25b1896',
      [(Pref.preferCodecs.map((i) => i.name).join(","))],
    ),
    onTap: _showCodecsDialog,
  ),
  NormalModel(
    title: tr('pages.setting.models.video_settings.title_19d86f9e'),
    leading: const Icon(Icons.movie_creation_outlined),
    getSubtitle: () => tr(
      'pages.setting.models.video_settings.getsubtitle_f25b1896',
      [(Pref.preferCodecsCellular.map((i) => i.name).join(","))],
    ),
    onTap: _showCellularCodecsDialog,
  ),
  if (kDebugMode || PlatformUtils.isAndroid)
    NormalModel(
      title: tr('pages.setting.models.video_settings.title_0ac93aa7'),
      leading: const Icon(Icons.speaker_outlined),
      getSubtitle: () => tr(
        'pages.setting.models.video_settings.getsubtitle_4c0a929b',
        [Pref.audioOutput],
      ),
      onTap: _showAudioOutputDialog,
    ),
  SwitchModel(
    title: tr('pages.setting.models.video_settings.title_bc1a32c9'),
    subtitle: tr('pages.setting.models.video_settings.subtitle_3bc2656e', [
      PlatformUtils.isIOS
          ? tr('pages.setting.models.video_settings.argument_91b71dbb')
          : '',
    ]),
    leading: const Icon(Icons.compare_arrows_outlined),
    setKey: SettingBoxKey.mixWithOthers,
    defaultVal: true,
    onChanged: (value) {
      audioSessionHandler?.reconfigure();
    },
  ),
  NormalModel(
    title: tr('pages.setting.models.video_settings.title_af2d7dd5'),
    leading: const Icon(Icons.storage_outlined),
    getSubtitle: () => tr(
      'pages.setting.models.video_settings.getsubtitle_b70a0afc',
      [Pref.bufferSize],
    ),
    onTap: _showBufferSizeDialog,
  ),
  NormalModel(
    title: tr('pages.setting.models.video_settings.title_f4ab51ba'),
    leading: const Icon(Icons.av_timer),
    getSubtitle: () => tr(
      'pages.setting.models.video_settings.getsubtitle_08779b34',
      [Pref.bufferSec],
    ),
    onTap: _showBufferSecDialog,
  ),
  NormalModel(
    title: tr('pages.setting.models.video_settings.title_ef0daee4'),
    leading: const Icon(Icons.storage_outlined),
    getSubtitle: () =>
        tr('pages.setting.models.video_settings.getsubtitle_5a18e443', [
          Pref.liveBufferSize > 0
              ? '${Pref.liveBufferSize}MB'
              : tr('pages.setting.models.video_settings.argument_5546da80', [
                  (Pref.bufferSize * 2).toStringAsFixed(0),
                ]),
        ]),
    onTap: _showLiveBufferSizeDialog,
  ),
  NormalModel(
    title: tr('pages.setting.models.video_settings.title_ca6e466e'),
    leading: const Icon(Icons.av_timer),
    getSubtitle: () =>
        tr('pages.setting.models.video_settings.getsubtitle_d3c69e30', [
          Pref.liveBufferSec > 0
              ? '${Pref.liveBufferSec}s'
              : tr('pages.setting.models.video_settings.argument_65feea2c'),
        ]),
    onTap: _showLiveBufferSecDialog,
  ),
  NormalModel(
    title: tr('pages.setting.models.video_settings.title_6e9adb42'),
    leading: const Icon(Icons.sync_rounded),
    getSubtitle: () => tr(
      'pages.setting.models.video_settings.getsubtitle_36cecd59',
      [Pref.autosync],
    ),
    onTap: _showAutoSyncDialog,
  ),
  NormalModel(
    title: tr('pages.setting.models.video_settings.title_795dd7d2'),
    leading: const Icon(Icons.view_timeline_outlined),
    getSubtitle: () => tr(
      'pages.setting.models.video_settings.getsubtitle_9f75042d',
      [Pref.videoSync],
    ),
    onTap: _showVideoSyncDialog,
  ),
  NormalModel(
    title: tr('pages.setting.models.video_settings.title_01f8ad68'),
    leading: const Icon(Icons.memory_outlined),
    getSubtitle: () => tr(
      'pages.setting.models.video_settings.getsubtitle_2d1ee087',
      [Pref.hardwareDecoding],
    ),
    onTap: _showHwDecDialog,
  ),
];

Future<void> _showCDNDialog(BuildContext context, VoidCallback setState) async {
  final res = await showDialog<CdnSelectResult>(
    context: context,
    builder: (context) => const CdnSelectDialog(),
  );
  if (res != null) {
    await applyCdnSelectResult(res);
    setState();
  }
}

Future<void> _showLiveCDNDialog(
  BuildContext context,
  VoidCallback setState,
) async {
  String host = Pref.liveCdnUrl ?? '';
  String? res = await showDialog<String>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(tr('pages.setting.models.video_settings.text_1c208e16')),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextFormField(
            initialValue: host,
            autofocus: true,
            onChanged: (value) => host = value,
          ),
          const SizedBox(height: 4),
          TextButton.icon(
            icon: const Icon(Icons.travel_explore_outlined, size: 18),
            label: Text(
              tr('pages.setting.models.video_settings.text_c1449dae'),
            ),
            onPressed: () async {
              final node = await showDialog<String>(
                context: context,
                builder: (context) => const CdnNodeDialog(isLive: true),
              );
              if (node != null && context.mounted) {
                Navigator.pop(context, node);
              }
            },
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: Get.back,
          child: Text(
            tr('pages.setting.models.video_settings.text_2cd0f3be'),
            style: TextStyle(color: ColorScheme.of(context).outline),
          ),
        ),
        TextButton(
          onPressed: () => Get.back(result: host),
          child: Text(tr('pages.setting.models.video_settings.text_fac2a67a')),
        ),
      ],
    ),
  );
  if (res != null) {
    if (res.isEmpty) {
      res = null;
      await GStorage.setting.delete(SettingBoxKey.liveCdnUrl);
    } else {
      if (!res.startsWith('http')) {
        res = 'https://$res';
      }
      await GStorage.setting.put(SettingBoxKey.liveCdnUrl, res);
    }
    VideoUtils.liveCdnUrl = res;
    setState();
  }
}

Future<void> _showVideoQaDialog(
  BuildContext context,
  VoidCallback setState,
) async {
  final res = await showDialog<int>(
    context: context,
    builder: (context) => SelectDialog<int>(
      title: tr('pages.setting.models.video_settings.title_58df37d0'),
      value: Pref.defaultVideoQa,
      values: VideoQuality.values.map((e) => (e.code, e.desc)).toList(),
    ),
  );
  if (res != null) {
    await GStorage.setting.put(SettingBoxKey.defaultVideoQa, res);
    setState();
  }
}

Future<void> _showVideoQaHalfScreenDialog(
  BuildContext context,
  VoidCallback setState,
) async {
  final currentQa = Pref.defaultVideoQaHalfScreen;
  final res = await showDialog<int>(
    context: context,
    builder: (context) => SelectDialog<int>(
      title: tr('pages.setting.models.video_settings.title_6ee257b2'),
      value: currentQa ?? -1,
      values: [
        (-1, '跟随全屏画质'),
        ...VideoQuality.values.map((e) => (e.code, e.desc)),
      ],
    ),
  );
  if (res != null) {
    await GStorage.setting.put(SettingBoxKey.defaultVideoQaHalfScreen, res);
    setState();
  }
}

Future<void> _showVideoCellularQaDialog(
  BuildContext context,
  VoidCallback setState,
) async {
  final res = await showDialog<int>(
    context: context,
    builder: (context) => SelectDialog<int>(
      title: tr('pages.setting.models.video_settings.title_5de68a42'),
      value: Pref.defaultVideoQaCellular,
      values: VideoQuality.values.map((e) => (e.code, e.desc)).toList(),
    ),
  );
  if (res != null) {
    await GStorage.setting.put(SettingBoxKey.defaultVideoQaCellular, res);
    setState();
  }
}

Future<void> _showBlockedVideoQaDialog(
  BuildContext context,
  VoidCallback setState,
) async {
  final res = await showDialog<Set<int>>(
    context: context,
    builder: (context) => MultiSelectDialog<int>(
      title: tr('pages.setting.models.video_settings.title_d91d1e07'),
      initValues: Pref.blockedVideoQualities,
      values: {for (final e in VideoQuality.values) e.code: e.desc},
    ),
  );
  if (res != null) {
    await GStorage.setting.put(
      SettingBoxKey.blockedVideoQualities,
      res.toList(),
    );
    SmartDialog.showToast(
      tr('pages.setting.models.video_settings.showtoast_c48405ac'),
    );
    setState();
  }
}

Future<void> _showAudioQaDialog(
  BuildContext context,
  VoidCallback setState,
) async {
  final res = await showDialog<int>(
    context: context,
    builder: (context) => SelectDialog<int>(
      title: tr('pages.setting.models.video_settings.title_58bc6b23'),
      value: Pref.defaultAudioQa,
      values: AudioQuality.values.map((e) => (e.code, e.desc)).toList(),
    ),
  );
  if (res != null) {
    await GStorage.setting.put(SettingBoxKey.defaultAudioQa, res);
    setState();
  }
}

Future<void> _showAudioCellularQaDialog(
  BuildContext context,
  VoidCallback setState,
) async {
  final res = await showDialog<int>(
    context: context,
    builder: (context) => SelectDialog<int>(
      title: tr('pages.setting.models.video_settings.title_53e3f533'),
      value: Pref.defaultAudioQaCellular,
      values: AudioQuality.values.map((e) => (e.code, e.desc)).toList(),
    ),
  );
  if (res != null) {
    await GStorage.setting.put(SettingBoxKey.defaultAudioQaCellular, res);
    setState();
  }
}

Future<void> _showLiveQaDialog(
  BuildContext context,
  VoidCallback setState,
) async {
  final res = await showDialog<int>(
    context: context,
    builder: (context) => SelectDialog<int>(
      title: tr('pages.setting.models.video_settings.title_41fb1b55'),
      value: Pref.liveQuality,
      values: LiveQuality.values.map((e) => (e.code, e.desc)).toList(),
    ),
  );
  if (res != null) {
    await GStorage.setting.put(SettingBoxKey.liveQuality, res);
    setState();
  }
}

Future<void> _showLiveCellularQaDialog(
  BuildContext context,
  VoidCallback setState,
) async {
  final res = await showDialog<int>(
    context: context,
    builder: (context) => SelectDialog<int>(
      title: tr('pages.setting.models.video_settings.title_01b46797'),
      value: Pref.liveQualityCellular,
      values: LiveQuality.values.map((e) => (e.code, e.desc)).toList(),
    ),
  );
  if (res != null) {
    await GStorage.setting.put(SettingBoxKey.liveQualityCellular, res);
    setState();
  }
}

Future<void> _showCodecsDialog(
  BuildContext context,
  VoidCallback setState,
) async {
  final res = await showDialog<List<VideoDecodeFormatType>>(
    context: context,
    builder: (context) => OrderedMultiSelectDialog<VideoDecodeFormatType>(
      title: Text(tr('pages.setting.models.video_settings.text_1cd1e9e3')),
      initValues: Pref.preferCodecs,
      values: {for (final e in VideoDecodeFormatType.values) e: e.name},
    ),
  );
  if (res != null && res.isNotEmpty) {
    await GStorage.setting.put(
      SettingBoxKey.preferCodecs,
      res.map((i) => i.name).toList(),
    );
    setState();
  }
}

Future<void> _showCellularCodecsDialog(
  BuildContext context,
  VoidCallback setState,
) async {
  final res = await showDialog<List<VideoDecodeFormatType>>(
    context: context,
    builder: (context) => OrderedMultiSelectDialog<VideoDecodeFormatType>(
      title: Text(tr('pages.setting.models.video_settings.text_19d86f9e')),
      initValues: Pref.preferCodecsCellular,
      values: {for (final e in VideoDecodeFormatType.values) e: e.name},
    ),
  );
  if (res != null && res.isNotEmpty) {
    await GStorage.setting.put(
      SettingBoxKey.preferCodecsCellular,
      res.map((i) => i.name).toList(),
    );
    setState();
  }
}

Future<void> _showAudioOutputDialog(
  BuildContext context,
  VoidCallback setState,
) async {
  final res = await showDialog<List<String>>(
    context: context,
    builder: (context) => OrderedMultiSelectDialog<String>(
      title: Text(tr('pages.setting.models.video_settings.text_0ac93aa7')),
      initValues: Pref.audioOutput.split(','),
      values: {for (final e in AudioOutput.values) e.name: e.label},
    ),
  );
  if (res != null && res.isNotEmpty) {
    await GStorage.setting.put(SettingBoxKey.audioOutput, res.join(','));
    setState();
  }
}

Future<void> _showVideoSyncDialog(
  BuildContext context,
  VoidCallback setState,
) async {
  final res = await showDialog<String>(
    context: context,
    builder: (context) => SelectDialog<String>(
      title: tr('pages.setting.models.video_settings.title_795dd7d2'),
      value: Pref.videoSync,
      values: const [
        'audio',
        'display-resample',
        'display-resample-vdrop',
        'display-resample-desync',
        'display-tempo',
        'display-vdrop',
        'display-adrop',
        'display-desync',
        'desync',
      ].map((e) => (e, e)).toList(),
    ),
  );
  if (res != null) {
    await GStorage.setting.put(SettingBoxKey.videoSync, res);
    setState();
  }
}

Future<void> _showHwDecDialog(
  BuildContext context,
  VoidCallback setState,
) async {
  final res = await showDialog<List<String>>(
    context: context,
    builder: (context) => OrderedMultiSelectDialog<String>(
      title: Text(tr('pages.setting.models.video_settings.text_01f8ad68')),
      initValues: Pref.hardwareDecoding.split(','),
      values: {
        for (final e in HwDecType.values) e.hwdec: '${e.hwdec}\n${e.desc}',
      },
    ),
  );
  if (res != null && res.isNotEmpty) {
    await GStorage.setting.put(SettingBoxKey.hardwareDecoding, res.join(','));
    setState();
  }
}

void _showAutoSyncDialog(BuildContext context, VoidCallback setState) {
  String autosync = Pref.autosync.toString();
  showDialog(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(tr('pages.setting.models.video_settings.text_6e9adb42')),
      content: TextFormField(
        autofocus: true,
        initialValue: autosync,
        keyboardType: TextInputType.number,
        onChanged: (value) => autosync = value,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      ),
      actions: [
        TextButton(
          onPressed: Get.back,
          child: Text(
            tr('pages.setting.models.video_settings.text_2cd0f3be'),
            style: TextStyle(color: ColorScheme.of(context).outline),
          ),
        ),
        TextButton(
          onPressed: () async {
            try {
              // validate
              int.parse(autosync);
              Get.back();
              await GStorage.setting.put(SettingBoxKey.autosync, autosync);
              setState();
            } catch (e) {
              SmartDialog.showToast(e.toString());
            }
          },
          child: Text(tr('pages.setting.models.video_settings.text_fac2a67a')),
        ),
      ],
    ),
  );
}

void _showDecimalDialog(
  BuildContext context,
  VoidCallback setState, {
  required String key,
  required double defVal,
  required String title,
  required String? suffix,
}) {
  String value = (GStorage.setting.get(key) ?? defVal).toString();
  showDialog(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: TextFormField(
        autofocus: true,
        initialValue: value,
        keyboardType: const .numberWithOptions(decimal: true),
        onChanged: (val) => value = val,
        inputFormatters: FilteringText.decimal,
        decoration: suffix == null ? null : InputDecoration(suffixText: suffix),
      ),
      actions: [
        TextButton(
          onPressed: Get.back,
          child: Text(
            tr('pages.setting.models.video_settings.text_2cd0f3be'),
            style: TextStyle(color: ColorScheme.of(context).outline),
          ),
        ),
        TextButton(
          onPressed: () async {
            try {
              final val = double.parse(value);
              Get.back();
              await GStorage.setting.put(key, val);
              setState();
            } catch (e) {
              SmartDialog.showToast(e.toString());
            }
          },
          child: Text(tr('pages.setting.models.video_settings.text_fac2a67a')),
        ),
      ],
    ),
  );
}

void _showBufferSizeDialog(BuildContext context, VoidCallback setState) =>
    _showDecimalDialog(
      context,
      setState,
      key: SettingBoxKey.bufferSize,
      defVal: Pref.bufferSize,
      title: tr('pages.setting.models.video_settings.title_af2d7dd5'),
      suffix: 'MB',
    );

void _showBufferSecDialog(BuildContext context, VoidCallback setState) =>
    _showDecimalDialog(
      context,
      setState,
      key: SettingBoxKey.bufferSec,
      defVal: Pref.bufferSec,
      title: tr('pages.setting.models.video_settings.title_f4ab51ba'),
      suffix: 's',
    );

void _showLiveBufferSizeDialog(BuildContext context, VoidCallback setState) =>
    _showDecimalDialog(
      context,
      setState,
      key: SettingBoxKey.liveBufferSize,
      defVal: Pref.liveBufferSize,
      title: tr('pages.setting.models.video_settings.title_ef0daee4'),
      suffix: 'MB',
    );

void _showLiveBufferSecDialog(BuildContext context, VoidCallback setState) =>
    _showDecimalDialog(
      context,
      setState,
      key: SettingBoxKey.liveBufferSec,
      defVal: Pref.liveBufferSec,
      title: tr('pages.setting.models.video_settings.title_ca6e466e'),
      suffix: 's',
    );
