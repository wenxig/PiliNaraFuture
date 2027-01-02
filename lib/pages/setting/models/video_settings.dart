import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show FilteringTextInputFormatter;
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_design_icons_flutter/material_design_icons_flutter.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/design/motion/modal.dart';
import 'package:pilinarafuture/design/multi_select_dialog.dart';
import 'package:pilinarafuture/design/route_result.dart';
import 'package:pilinarafuture/features/player/presentation/cdn_node_dialog.dart';
import 'package:pilinarafuture/features/player/presentation/cdn_select_dialog.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/common/video/base_quality.dart';
import 'package:pilinarafuture/models/common/video/video_decode_type.dart';
import 'package:pilinarafuture/pages/setting/models/model.dart';
import 'package:pilinarafuture/pages/setting/widgets/select_dialog.dart';
import 'package:pilinarafuture/platform/environment.dart';
import 'package:pilinarafuture/playback/media_system.dart';
import 'package:pilinarafuture/plugin/pl_player/models/audio_output_type.dart';
import 'package:pilinarafuture/plugin/pl_player/models/hwdec_type.dart';
import 'package:pilinarafuture/settings/cdn.dart';
import 'package:pilinarafuture/settings/playback.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/settings/streams.dart';
import 'package:pilinarafuture/utils/filtering_text.dart';
import 'package:pilinarafuture/utils/video_utils.dart';

NormalModel get videoCdnSetting => NormalModel(
  title: tr('pages.setting.models.video_settings.title_7121f01e'),
  leading: const Icon(MdiIcons.cloudPlusOutline),
  getSubtitle: () {
    final base = tr('cdn.current', [VideoUtils.effectiveCdnDesc()]);
    // Thread Ripper 开启时节点偏好旁路（互斥语义）
    return prefs.read(K.enableThreadRipper)
        ? tr('pages.setting.models.video_settings.getsubtitle_0a4f816d', [base])
        : base;
  },
  onTap: _showCDNDialog,
);

final cdnSpeedTestSetting = SwitchModel(
  title: tr('pages.setting.models.video_settings.title_e79933a0'),
  leading: const Icon(Icons.speed),
  subtitle: tr('pages.setting.models.video_settings.subtitle_8ca12374'),
  field: K.cdnSpeedTest,
);

List<SettingsModel> get videoSettings => [
  SwitchModel(
    title: tr('pages.setting.models.video_settings.title_f80c7980'),
    subtitle: tr('pages.setting.models.video_settings.subtitle_26a059d6'),
    leading: const Icon(Icons.flash_on_outlined),
    field: K.enableHA,
  ),
  SwitchModel(
    title: tr('pages.setting.models.video_settings.title_ec3f4049'),
    subtitle: tr('pages.setting.models.video_settings.subtitle_2f3e9b7d'),
    leading: const Icon(Icons.hd_outlined),
    field: K.p1080,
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
          prefs.stored(K.liveCdnUrl) ??
              tr('pages.setting.models.video_settings.argument_844b8cc8'),
        ]),
    onTap: _showLiveCDNDialog,
  ),
  cdnSpeedTestSetting,
  SwitchModel(
    title: tr('pages.setting.models.video_settings.title_e079cda7'),
    subtitle: tr('pages.setting.models.video_settings.subtitle_9e5199e6'),
    leading: const Icon(MdiIcons.musicNotePlus),
    field: K.disableAudioCDN,
  ),
  SwitchModel(
    title: tr('pages.setting.models.video_settings.title_f4af27ba'),
    leading: const Icon(Icons.radar),
    subtitle: tr('pages.setting.models.video_settings.subtitle_c0de6ea3'),
    field: K.enableThreadRipper,
  ),
  SwitchModel(
    title: tr('pages.setting.models.video_settings.title_9d9f4948'),
    leading: const Icon(Icons.block),
    subtitle: tr('pages.setting.models.video_settings.subtitle_45ebb654'),
    field: K.threadRipperBlockPcdn,
  ),
  if (PlatformUtils.isAndroid || PlatformUtils.isIOS)
    NormalModel(
      title: tr('pages.setting.models.video_settings.title_6ee257b2'),
      leading: const Icon(Icons.video_settings_outlined),
      getSubtitle: () {
        final qa = prefs.defaultVideoQaHalfScreen;
        if (qa == null) {
          return tr(
            'pages.setting.models.video_settings.getsubtitle_f7afe4d5',
            [
              VideoQuality.fromCode(prefs.defaultVideoQa).desc,
              VideoQuality.fromCode(prefs.defaultVideoQaCellular).desc,
            ],
          );
        }
        // 半屏实际画质 = min(半屏设置, 当前网络的全屏画质)，被夹持时提示实际值
        final clamped = [
          if (prefs.defaultVideoQa < qa)
            tr('pages.setting.models.video_settings.clamped_fdff9e87', [
              VideoQuality.fromCode(prefs.defaultVideoQa).desc,
            ]),
          if (prefs.defaultVideoQaCellular < qa)
            tr('pages.setting.models.video_settings.clamped_0664edc2', [
              VideoQuality.fromCode(prefs.defaultVideoQaCellular).desc,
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
      [VideoQuality.fromCode(prefs.defaultVideoQa).desc],
    ),
    onTap: _showVideoQaDialog,
  ),
  NormalModel(
    title: tr('pages.setting.models.video_settings.title_5de68a42'),
    leading: const Icon(Icons.video_settings_outlined),
    getSubtitle: () => tr(
      'pages.setting.models.video_settings.getsubtitle_f3549697',
      [VideoQuality.fromCode(prefs.defaultVideoQaCellular).desc],
    ),
    onTap: _showVideoCellularQaDialog,
  ),
  NormalModel(
    title: tr('pages.setting.models.video_settings.title_d91d1e07'),
    leading: const Icon(MdiIcons.eyeOffOutline),
    getSubtitle: () {
      final blocked = prefs.blockedVideoQualities;
      if (blocked.isEmpty) {
        return tr('pages.setting.models.video_settings.getsubtitle_f82ce5da');
      }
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
      [AudioQuality.fromCode(prefs.defaultAudioQa).desc],
    ),
    onTap: _showAudioQaDialog,
  ),
  NormalModel(
    title: tr('pages.setting.models.video_settings.title_53e3f533'),
    leading: const Icon(Icons.music_video_outlined),
    getSubtitle: () => tr(
      'pages.setting.models.video_settings.getsubtitle_c26d09d6',
      [AudioQuality.fromCode(prefs.defaultAudioQaCellular).desc],
    ),
    onTap: _showAudioCellularQaDialog,
  ),
  NormalModel(
    title: tr('pages.setting.models.video_settings.title_41fb1b55'),
    leading: const Icon(Icons.video_settings_outlined),
    getSubtitle: () => tr(
      'pages.setting.models.video_settings.getsubtitle_f3549697',
      [LiveQuality.fromCode(prefs.liveQuality).desc],
    ),
    onTap: _showLiveQaDialog,
  ),
  NormalModel(
    title: tr('pages.setting.models.video_settings.title_01b46797'),
    leading: const Icon(Icons.video_settings_outlined),
    getSubtitle: () => tr(
      'pages.setting.models.video_settings.getsubtitle_f3549697',
      [LiveQuality.fromCode(prefs.liveQualityCellular).desc],
    ),
    onTap: _showLiveCellularQaDialog,
  ),
  NormalModel(
    title: tr('pages.setting.models.video_settings.title_1cd1e9e3'),
    leading: const Icon(Icons.movie_creation_outlined),
    getSubtitle: () => tr(
      'pages.setting.models.video_settings.getsubtitle_f25b1896',
      [(prefs.preferCodecs.map((i) => i.name).join(","))],
    ),
    onTap: _showCodecsDialog,
  ),
  NormalModel(
    title: tr('pages.setting.models.video_settings.title_19d86f9e'),
    leading: const Icon(Icons.movie_creation_outlined),
    getSubtitle: () => tr(
      'pages.setting.models.video_settings.getsubtitle_f25b1896',
      [(prefs.preferCodecsCellular.map((i) => i.name).join(","))],
    ),
    onTap: _showCellularCodecsDialog,
  ),
  if (kDebugMode || PlatformUtils.isAndroid)
    NormalModel(
      title: tr('pages.setting.models.video_settings.title_0ac93aa7'),
      leading: const Icon(Icons.speaker_outlined),
      getSubtitle: () => tr(
        'pages.setting.models.video_settings.getsubtitle_4c0a929b',
        [prefs.audioOutput],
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
    field: K.mixWithOthers,
    onChanged: (value) {
      mediaSystem?.focus.reconfigure();
    },
  ),
  NormalModel(
    title: tr('pages.setting.models.video_settings.title_af2d7dd5'),
    leading: const Icon(Icons.storage_outlined),
    getSubtitle: () => tr(
      'pages.setting.models.video_settings.getsubtitle_b70a0afc',
      [prefs.read(K.bufferSize)],
    ),
    onTap: _showBufferSizeDialog,
  ),
  NormalModel(
    title: tr('pages.setting.models.video_settings.title_f4ab51ba'),
    leading: const Icon(Icons.av_timer),
    getSubtitle: () => tr(
      'pages.setting.models.video_settings.getsubtitle_08779b34',
      [prefs.read(K.bufferSec)],
    ),
    onTap: _showBufferSecDialog,
  ),
  NormalModel(
    title: tr('pages.setting.models.video_settings.title_ef0daee4'),
    leading: const Icon(Icons.storage_outlined),
    getSubtitle: () =>
        tr('pages.setting.models.video_settings.getsubtitle_5a18e443', [
          prefs.read(K.liveBufferSize) > 0
              ? '${prefs.read(K.liveBufferSize)}MB'
              : tr('pages.setting.models.video_settings.argument_5546da80', [
                  (prefs.read(K.bufferSize) * 2).toStringAsFixed(0),
                ]),
        ]),
    onTap: _showLiveBufferSizeDialog,
  ),
  NormalModel(
    title: tr('pages.setting.models.video_settings.title_ca6e466e'),
    leading: const Icon(Icons.av_timer),
    getSubtitle: () =>
        tr('pages.setting.models.video_settings.getsubtitle_d3c69e30', [
          prefs.read(K.liveBufferSec) > 0
              ? '${prefs.read(K.liveBufferSec)}s'
              : tr('pages.setting.models.video_settings.argument_65feea2c'),
        ]),
    onTap: _showLiveBufferSecDialog,
  ),
  NormalModel(
    title: tr('pages.setting.models.video_settings.title_6e9adb42'),
    leading: const Icon(Icons.sync_rounded),
    getSubtitle: () => tr(
      'pages.setting.models.video_settings.getsubtitle_36cecd59',
      [prefs.autosync],
    ),
    onTap: _showAutoSyncDialog,
  ),
  NormalModel(
    title: tr('pages.setting.models.video_settings.title_795dd7d2'),
    leading: const Icon(Icons.view_timeline_outlined),
    getSubtitle: () => tr(
      'pages.setting.models.video_settings.getsubtitle_9f75042d',
      [prefs.read(K.videoSync)],
    ),
    onTap: _showVideoSyncDialog,
  ),
  NormalModel(
    title: tr('pages.setting.models.video_settings.title_01f8ad68'),
    leading: const Icon(Icons.memory_outlined),
    getSubtitle: () => tr(
      'pages.setting.models.video_settings.getsubtitle_2d1ee087',
      [prefs.hardwareDecoding],
    ),
    onTap: _showHwDecDialog,
  ),
];

Future<void> _showCDNDialog(BuildContext context, VoidCallback setState) async {
  final res = await showAppDialog<CdnSelectResult>(
    context: context,
    builder: (context) => const CdnSelectDialog(),
  );
  if (res != null && await applyCdnSelectResult(res) && context.mounted) {
    setState();
  }
}

Future<void> _showLiveCDNDialog(
  BuildContext context,
  VoidCallback setState,
) async {
  String host = prefs.stored(K.liveCdnUrl) ?? '';
  String? res = await showAppDialog<String>(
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
              final node = await showAppDialog<String>(
                context: context,
                builder: (context) => const CdnNodeDialog(isLive: true),
              );
              if (node != null && context.mounted) {
                finishRoute(context, node);
              }
            },
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => dismissRoute(context),
          child: Text(
            tr('pages.setting.models.video_settings.text_2cd0f3be'),
            style: TextStyle(color: ColorScheme.of(context).outline),
          ),
        ),
        TextButton(
          onPressed: () => finishRoute(context, host),
          child: Text(tr('pages.setting.models.video_settings.text_fac2a67a')),
        ),
      ],
    ),
  );
  if (res == null) return;
  final source = res.trim();
  final value = source.isEmpty
      ? null
      : source.startsWith('http')
      ? source
      : 'https://$source';
  if (await saveLocalChange(() => prefs.write(K.liveCdnUrl.optional(value))) &&
      context.mounted) {
    setState();
  }
}

Future<void> _showVideoQaDialog(
  BuildContext context,
  VoidCallback setState,
) async {
  final res = await showAppDialog<int>(
    context: context,
    builder: (context) => SelectDialog<int>(
      title: tr('pages.setting.models.video_settings.title_58df37d0'),
      value: prefs.defaultVideoQa,
      values: VideoQuality.values.map((e) => (e.code, e.desc)).toList(),
    ),
  );
  if (res != null) {
    await prefs.write(K.defaultVideoQa.to(res));
    setState();
  }
}

Future<void> _showVideoQaHalfScreenDialog(
  BuildContext context,
  VoidCallback setState,
) async {
  final currentQa = prefs.defaultVideoQaHalfScreen;
  final res = await showAppDialog<int>(
    context: context,
    builder: (context) => SelectDialog<int>(
      title: tr('pages.setting.models.video_settings.title_6ee257b2'),
      value: currentQa ?? -1,
      values: [
        (-1, tr('quality.match')),
        ...VideoQuality.values.map((e) => (e.code, e.desc)),
      ],
    ),
  );
  if (res != null) {
    await prefs.write(K.defaultVideoQaHalfScreen.to(res));
    setState();
  }
}

Future<void> _showVideoCellularQaDialog(
  BuildContext context,
  VoidCallback setState,
) async {
  final res = await showAppDialog<int>(
    context: context,
    builder: (context) => SelectDialog<int>(
      title: tr('pages.setting.models.video_settings.title_5de68a42'),
      value: prefs.defaultVideoQaCellular,
      values: VideoQuality.values.map((e) => (e.code, e.desc)).toList(),
    ),
  );
  if (res != null) {
    await prefs.write(K.defaultVideoQaCellular.to(res));
    setState();
  }
}

Future<void> _showBlockedVideoQaDialog(
  BuildContext context,
  VoidCallback setState,
) async {
  final res = await showAppDialog<Set<int>>(
    context: context,
    builder: (context) => MultiSelectDialog<int>(
      title: tr('pages.setting.models.video_settings.title_d91d1e07'),
      initValues: prefs.blockedVideoQualities,
      values: {for (final e in VideoQuality.values) e.code: e.desc},
    ),
  );
  if (res != null) {
    await prefs.write(K.blockedVideoQualities.to(res.toList()));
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
  final res = await showAppDialog<int>(
    context: context,
    builder: (context) => SelectDialog<int>(
      title: tr('pages.setting.models.video_settings.title_58bc6b23'),
      value: prefs.defaultAudioQa,
      values: AudioQuality.values.map((e) => (e.code, e.desc)).toList(),
    ),
  );
  if (res != null) {
    await prefs.write(K.defaultAudioQa.to(res));
    setState();
  }
}

Future<void> _showAudioCellularQaDialog(
  BuildContext context,
  VoidCallback setState,
) async {
  final res = await showAppDialog<int>(
    context: context,
    builder: (context) => SelectDialog<int>(
      title: tr('pages.setting.models.video_settings.title_53e3f533'),
      value: prefs.defaultAudioQaCellular,
      values: AudioQuality.values.map((e) => (e.code, e.desc)).toList(),
    ),
  );
  if (res != null) {
    await prefs.write(K.defaultAudioQaCellular.to(res));
    setState();
  }
}

Future<void> _showLiveQaDialog(
  BuildContext context,
  VoidCallback setState,
) async {
  final res = await showAppDialog<int>(
    context: context,
    builder: (context) => SelectDialog<int>(
      title: tr('pages.setting.models.video_settings.title_41fb1b55'),
      value: prefs.liveQuality,
      values: LiveQuality.values.map((e) => (e.code, e.desc)).toList(),
    ),
  );
  if (res != null) {
    await prefs.write(K.liveQuality.to(res));
    setState();
  }
}

Future<void> _showLiveCellularQaDialog(
  BuildContext context,
  VoidCallback setState,
) async {
  final res = await showAppDialog<int>(
    context: context,
    builder: (context) => SelectDialog<int>(
      title: tr('pages.setting.models.video_settings.title_01b46797'),
      value: prefs.liveQualityCellular,
      values: LiveQuality.values.map((e) => (e.code, e.desc)).toList(),
    ),
  );
  if (res != null) {
    await prefs.write(K.liveQualityCellular.to(res));
    setState();
  }
}

Future<void> _showCodecsDialog(
  BuildContext context,
  VoidCallback setState,
) async {
  final res = await showAppDialog<List<VideoDecodeFormatType>>(
    context: context,
    builder: (context) => OrderedMultiSelectDialog<VideoDecodeFormatType>(
      title: Text(tr('pages.setting.models.video_settings.text_1cd1e9e3')),
      initValues: prefs.preferCodecs,
      values: {for (final e in VideoDecodeFormatType.values) e: e.name},
    ),
  );
  if (res != null && res.isNotEmpty) {
    await prefs.write(K.preferCodecs.to(res.map((i) => i.name).toList()));
    setState();
  }
}

Future<void> _showCellularCodecsDialog(
  BuildContext context,
  VoidCallback setState,
) async {
  final res = await showAppDialog<List<VideoDecodeFormatType>>(
    context: context,
    builder: (context) => OrderedMultiSelectDialog<VideoDecodeFormatType>(
      title: Text(tr('pages.setting.models.video_settings.text_19d86f9e')),
      initValues: prefs.preferCodecsCellular,
      values: {for (final e in VideoDecodeFormatType.values) e: e.name},
    ),
  );
  if (res != null && res.isNotEmpty) {
    await prefs.write(
      K.preferCodecsCellular.to(res.map((i) => i.name).toList()),
    );
    setState();
  }
}

Future<void> _showAudioOutputDialog(
  BuildContext context,
  VoidCallback setState,
) async {
  final res = await showAppDialog<List<String>>(
    context: context,
    builder: (context) => OrderedMultiSelectDialog<String>(
      title: Text(tr('pages.setting.models.video_settings.text_0ac93aa7')),
      initValues: prefs.audioOutput.split(','),
      values: {for (final e in AudioOutput.values) e.name: e.label},
    ),
  );
  if (res != null && res.isNotEmpty) {
    await prefs.write(K.audioOutput.to(res.join(',')));
    setState();
  }
}

Future<void> _showVideoSyncDialog(
  BuildContext context,
  VoidCallback setState,
) async {
  final res = await showAppDialog<String>(
    context: context,
    builder: (context) => SelectDialog<String>(
      title: tr('pages.setting.models.video_settings.title_795dd7d2'),
      value: prefs.read(K.videoSync),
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
    await prefs.write(K.videoSync.to(res));
    setState();
  }
}

Future<void> _showHwDecDialog(
  BuildContext context,
  VoidCallback setState,
) async {
  final res = await showAppDialog<List<String>>(
    context: context,
    builder: (context) => OrderedMultiSelectDialog<String>(
      title: Text(tr('pages.setting.models.video_settings.text_01f8ad68')),
      initValues: prefs.hardwareDecoding.split(','),
      values: {
        for (final e in HwDecType.values) e.hwdec: '${e.hwdec}\n${e.desc}',
      },
    ),
  );
  if (res != null && res.isNotEmpty) {
    await prefs.write(K.hardwareDecoding.to(res.join(',')));
    setState();
  }
}

void _showAutoSyncDialog(BuildContext context, VoidCallback setState) {
  String autosync = prefs.autosync.toString();
  showAppDialog<void>(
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
          onPressed: () => dismissRoute(context),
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
              dismissRoute(context);
              await prefs.write(K.autosync.to(autosync));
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
  required DoubleKey key,

  required String title,
  required String? suffix,
}) {
  String value = prefs.read(key).toString();
  showAppDialog<void>(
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
          onPressed: () => dismissRoute(context),
          child: Text(
            tr('pages.setting.models.video_settings.text_2cd0f3be'),
            style: TextStyle(color: ColorScheme.of(context).outline),
          ),
        ),
        TextButton(
          onPressed: () async {
            try {
              final val = double.parse(value);
              dismissRoute(context);
              await prefs.write(key.to(val));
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
      key: K.bufferSize,

      title: tr('pages.setting.models.video_settings.title_af2d7dd5'),
      suffix: 'MB',
    );

void _showBufferSecDialog(BuildContext context, VoidCallback setState) =>
    _showDecimalDialog(
      context,
      setState,
      key: K.bufferSec,

      title: tr('pages.setting.models.video_settings.title_f4ab51ba'),
      suffix: 's',
    );

void _showLiveBufferSizeDialog(BuildContext context, VoidCallback setState) =>
    _showDecimalDialog(
      context,
      setState,
      key: K.liveBufferSize,

      title: tr('pages.setting.models.video_settings.title_ef0daee4'),
      suffix: 'MB',
    );

void _showLiveBufferSecDialog(BuildContext context, VoidCallback setState) =>
    _showDecimalDialog(
      context,
      setState,
      key: K.liveBufferSec,

      title: tr('pages.setting.models.video_settings.title_ca6e466e'),
      suffix: 's',
    );
