import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/design/motion/modal.dart';
import 'package:pilinarafuture/design/route_result.dart';
import 'package:pilinarafuture/features/player/presentation/cdn_select_dialog.dart';
import 'package:pilinarafuture/http/bangumi_roaming.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/pages/setting/models/model.dart';
import 'package:pilinarafuture/pages/setting/widgets/switch_item.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/settings/cdn.dart';
import 'package:pilinarafuture/settings/roaming.dart';
import 'package:pilinarafuture/settings/settings.dart';

List<SettingsModel> get roamingSettings => [
  SwitchModel(
    title: tr('pages.setting.models.roaming_settings.title_c8dd008d'),
    subtitle: tr('pages.setting.models.roaming_settings.subtitle_effdec77'),
    leading: const Icon(Icons.lock_open_outlined),
    field: K.bangumiRoamingEnabled,
  ),
  NormalModel(
    title: tr('pages.setting.models.roaming_settings.title_7f771df2'),
    subtitle: tr('pages.setting.models.roaming_settings.subtitle_1635ffb4'),
    leading: const Icon(Icons.dns_outlined),
    onTap: _showRegionServers,
  ),
  NormalModel(
    title: tr('pages.setting.models.roaming_settings.title_4d3bab32'),
    getSubtitle: () =>
        prefs.bangumiUpos?.desc ??
        tr('pages.setting.models.roaming_settings.getsubtitle_0f0aaedd'),
    leading: const Icon(Icons.cloud_outlined),
    onTap: (context, setState) =>
        _showUpos(context, setState, speedTest: false),
  ),
  NormalModel(
    title: tr('pages.setting.models.roaming_settings.title_1c30689d'),
    subtitle: tr('pages.setting.models.roaming_settings.subtitle_e2f7d4c6'),
    leading: const Icon(Icons.speed),
    onTap: (context, setState) => _showUpos(context, setState, speedTest: true),
  ),
  SwitchModel(
    title: tr('pages.setting.models.roaming_settings.title_3bb0ab9e'),
    subtitle: tr('pages.setting.models.roaming_settings.subtitle_cb7c4ef9'),
    leading: const Icon(Icons.video_settings_outlined),
    field: K.bangumiUposForAll,
  ),
  WidgetModel(
    searchTitle: tr(
      'pages.setting.models.roaming_settings.searchtitle_dabf41f8',
    ),
    child: StreamBuilder(
      stream: prefs.watchStored(K.bangumiRegionServers),
      builder: (context, _) {
        final servers = prefs.bangumiRegionServers.values.toSet().join('、');
        return SetSwitchItem(
          key: ValueKey(servers),
          title: tr('pages.setting.models.roaming_settings.title_dabf41f8'),
          subtitle: servers.isEmpty
              ? tr('pages.setting.models.roaming_settings.subtitle_fc51182d')
              : tr('pages.setting.models.roaming_settings.subtitle_1f3199ca', [
                  servers,
                ]),
          leading: const Icon(Icons.verified_user_outlined),
          field: K.bangumiAppAuth,
        );
      },
    ),
  ),
  NormalModel(
    title: tr('pages.setting.models.roaming_settings.title_806e72b0'),
    subtitle: tr('pages.setting.models.roaming_settings.subtitle_dd409f89'),
    leading: const Icon(Icons.receipt_long_outlined),
    onTap: (context, setState) => nav.open<void>(RouteId.playbackDiagnostics),
  ),
  NormalModel(
    title: tr('pages.setting.models.roaming_settings.title_4dabbb68'),
    getSubtitle: () => prefs.read(K.bangumiRoamingUrl).isEmpty
        ? tr('pages.setting.models.roaming_settings.getsubtitle_80a57e03')
        : tr('pages.setting.models.roaming_settings.getsubtitle_54459f12'),
    leading: const Icon(Icons.public),
    onTap: _showBangumiRoamingDialog,
  ),
  NormalModel(
    title: tr('pages.setting.models.roaming_settings.title_a2196125'),
    getSubtitle: () => prefs.read(K.bangumiSearchUrl).isEmpty
        ? tr('pages.setting.models.roaming_settings.getsubtitle_2a8880d1')
        : tr('pages.setting.models.roaming_settings.getsubtitle_484ed9e7'),
    leading: const Icon(Icons.search),
    onTap: (context, setState) =>
        _showBangumiRoamingDialog(context, setState, search: true),
  ),
];

Future<void> _showUpos(
  BuildContext context,
  VoidCallback setState, {
  required bool speedTest,
}) async {
  final result = await showAppDialog<CdnSelectResult>(
    context: context,
    builder: (context) => CdnSelectDialog(uposOnly: true, speedTest: speedTest),
  );
  final change = switch (result) {
    CdnBuiltinResult(:final service) => K.bangumiUpos.to(service.name),
    CdnClearCustomResult() => K.bangumiUpos.clear,
    _ => null,
  };
  if (change != null &&
      await saveLocalChange(() => prefs.write(change)) &&
      context.mounted) {
    setState();
  }
}

String _serverAddress(String value) {
  final address = value.trim();
  return address.isEmpty || address.contains('://')
      ? address
      : 'https://$address';
}

Future<void> _showRegionServers(
  BuildContext context,
  VoidCallback setState,
) async {
  final original = prefs.bangumiRegionServers;
  final values = Map<String, String>.of(original);
  final formKey = GlobalKey<FormState>();
  final result = await showAppDialog<Map<String, String>>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(tr('pages.setting.models.roaming_settings.text_7f771df2')),
      content: SingleChildScrollView(
        child: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final MapEntry(key: area, value: label)
                  in RoamingSettings.bangumiRegions.entries)
                TextFormField(
                  initialValue: values[area],
                  keyboardType: TextInputType.url,
                  decoration: InputDecoration(labelText: label),
                  onChanged: (value) => values[area] = _serverAddress(value),
                  validator: (value) {
                    final address = values[area] ?? '';
                    if (address.isNotEmpty &&
                        BangumiRoaming.appEndpoint(address, area: area) ==
                            null) {
                      return tr(
                        'pages.setting.models.roaming_settings.validator_84e72c85',
                      );
                    }
                    return null;
                  },
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => dismissRoute(context),
          child: Text(
            tr('pages.setting.models.roaming_settings.text_2cd0f3be'),
          ),
        ),
        TextButton(
          onPressed: () => launchUrl(
            Uri.parse(
              'https://github.com/yujincheng08/BiliRoaming/wiki/公共解析服务器',
            ),
            mode: LaunchMode.externalApplication,
          ),
          child: Text(
            tr('pages.setting.models.roaming_settings.text_110c1af3'),
          ),
        ),
        TextButton(
          onPressed: () {
            if (formKey.currentState!.validate()) {
              values.removeWhere((area, address) => address.isEmpty);
              finishRoute(context, values);
            }
          },
          child: Text(
            tr('pages.setting.models.roaming_settings.text_fac2a67a'),
          ),
        ),
      ],
    ),
  );
  if (result == null ||
      RoamingSettings.bangumiRegions.keys.every(
        (area) => original[area] == result[area],
      )) {
    return;
  }
  await prefs.write(K.bangumiAppAuth.to(false));
  await prefs.write(K.bangumiRegionServers.to(result));
  if (context.mounted) setState();
}

Future<void> _showBangumiRoamingDialog(
  BuildContext context,
  VoidCallback setState, {
  bool search = false,
}) async {
  var address = search
      ? prefs.read(K.bangumiSearchUrl)
      : prefs.read(K.bangumiRoamingUrl);
  final formKey = GlobalKey<FormState>();
  final result = await showAppDialog<String>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(
        search
            ? tr('pages.setting.models.roaming_settings.text_85bd6d23')
            : tr('pages.setting.models.roaming_settings.text_7d1cf911'),
      ),
      content: Form(
        key: formKey,
        child: TextFormField(
          initialValue: address,
          keyboardType: TextInputType.url,
          decoration: InputDecoration(
            hintText: tr(
              'pages.setting.models.roaming_settings.hinttext_100680ad',
            ),
            helperText: search
                ? tr(
                    'pages.setting.models.roaming_settings.helpertext_a053c4a1',
                  )
                : tr(
                    'pages.setting.models.roaming_settings.helpertext_a0cfaeb5',
                  ),
            helperMaxLines: 2,
          ),
          onChanged: (value) => address = value.trim(),
          validator: (value) {
            if (address.isNotEmpty &&
                BangumiRoaming.endpoint(address) == null) {
              return tr(
                'pages.setting.models.roaming_settings.validator_84e72c85',
              );
            }
            return null;
          },
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => dismissRoute(context),
          child: Text(
            tr('pages.setting.models.roaming_settings.text_2cd0f3be'),
          ),
        ),
        TextButton(
          onPressed: () {
            if (formKey.currentState!.validate()) finishRoute(context, address);
          },
          child: Text(
            tr('pages.setting.models.roaming_settings.text_a3030bf8'),
          ),
        ),
      ],
    ),
  );
  if (result != null) {
    await prefs.write(
      (search ? K.bangumiSearchUrl : K.bangumiRoamingUrl).to(result),
    );
    if (context.mounted) setState();
  }
}
