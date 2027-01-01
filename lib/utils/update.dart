import 'dart:io' show Platform;

import 'package:collection/collection.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/build_config.dart';
import 'package:pilinarafuture/common/constants.dart';
import 'package:pilinarafuture/http/browser_ua.dart';
import 'package:pilinarafuture/http/client.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/platform/environment.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/utils/accounts/account.dart';
import 'package:pilinarafuture/utils/link_opener.dart';

class UpdateVersionInfo {
  const UpdateVersionInfo({
    required this.versionCode,
    required this.releaseTag,
  });

  final int versionCode;
  final String releaseTag;
}

abstract final class Update {
  static const String _releaseManifestName = 'release-manifest.json';
  static final RegExp _legacyAssetVersionCodeRegExp = RegExp(
    r'\+(\d+)(?:[^0-9]|$)',
  );

  static UpdateVersionInfo? parseReleaseManifest(Map<String, dynamic>? json) {
    if (json == null) return null;

    final versionCode = json['version_code'];
    final releaseTag = json['release_tag'];
    if (versionCode is! int || releaseTag is! String || releaseTag.isEmpty) {
      return null;
    }

    return UpdateVersionInfo(versionCode: versionCode, releaseTag: releaseTag);
  }

  static Iterable<Map<String, dynamic>> _assets(Map<String, dynamic> release) =>
      (release['assets'] as List<Object?>? ?? const [])
          .whereType<Map<String, dynamic>>();

  static int? extractVersionCodeFromAssets(Iterable<Object?> assets) {
    for (final item in assets) {
      final name = item is Map ? item['name']?.toString() : null;
      if (name == null || name.isEmpty) continue;

      final match = _legacyAssetVersionCodeRegExp.firstMatch(name);
      final value = match?.group(1);
      if (value != null) {
        final versionCode = int.tryParse(value);
        if (versionCode != null) return versionCode;
      }
    }
    return null;
  }

  static bool shouldNotifyUpdate({
    required int localVersionCode,
    required int remoteVersionCode,
  }) => remoteVersionCode > localVersionCode;

  static UpdateVersionInfo? resolveRemoteVersionInfo(
    Map<String, dynamic> release, {
    Map<String, dynamic>? manifest,
  }) {
    final manifestInfo = parseReleaseManifest(manifest);
    if (manifestInfo != null) return manifestInfo;

    final versionCode = extractVersionCodeFromAssets(_assets(release));
    final releaseTag = release['tag_name']?.toString();
    if (versionCode == null || releaseTag == null || releaseTag.isEmpty) {
      return null;
    }

    return UpdateVersionInfo(versionCode: versionCode, releaseTag: releaseTag);
  }

  static Future<Map<String, dynamic>?> _fetchReleaseManifest(
    Map<String, dynamic> release,
  ) async {
    final assets = _assets(release);
    final manifestAsset = assets.firstWhereOrNull(
      (item) => item['name'] == _releaseManifestName,
    );
    if (manifestAsset == null) return null;

    final String? url = manifestAsset['browser_download_url']?.toString();
    if (url == null || url.isEmpty) return null;

    final manifestRes = await biliHttp.get(
      url,
      options: Options(
        headers: {'user-agent': BrowserUa.mob},
        extra: {'account': const NoAccount()},
      ),
    );

    final data = manifestRes.data;
    if (data is Map<String, dynamic>) return data;
    return data is Map ? Map<String, dynamic>.from(data) : null;
  }

  static Map<String, dynamic>? selectRelease(
    Object? response, {
    required bool includePreRelease,
  }) {
    if (response is Map && response['tag_name'] is String) {
      response = [response];
    }
    if (response is! List) return null;
    return response.whereType<Map<String, dynamic>>().firstWhereOrNull(
      (release) =>
          release['draft'] != true &&
          (includePreRelease || release['prerelease'] != true),
    );
  }

  // 检查更新
  static Future<void> checkUpdate([bool isAuto = true]) async {
    if (kDebugMode) return;
    SmartDialog.dismiss<void>();
    try {
      final includePreRelease = prefs.read(K.preReleaseUpdate);
      final res = await biliHttp.get(
        includePreRelease
            ? Constants.releasesApi
            : '${Constants.releasesApi}/latest',
        options: Options(
          headers: {'user-agent': BrowserUa.mob},
          extra: {'account': const NoAccount()},
        ),
      );
      final data = selectRelease(
        res.data,
        includePreRelease: includePreRelease,
      );
      if (data == null) {
        if (!isAuto) {
          SmartDialog.showToast(tr('utils.update.showtoast_7dd7e6df'));
        }
        return;
      }

      // 同一 release 且本地版本未变时，直接复用上次比较结果，避免每次启动都下载 manifest
      final String? remoteTag = data['tag_name']?.toString();
      final bool useCachedInfo =
          remoteTag != null &&
          remoteTag.isNotEmpty &&
          remoteTag == prefs.read(K.updateCheckTag) &&
          prefs.read(K.updateCheckLocalVersionCode) ==
              BuildConfig.versionCode &&
          prefs.read(K.updateCheckRemoteVersionCode) > 0;
      final UpdateVersionInfo? remoteVersionInfo = useCachedInfo
          ? UpdateVersionInfo(
              versionCode: prefs.read(K.updateCheckRemoteVersionCode),
              releaseTag: remoteTag,
            )
          : resolveRemoteVersionInfo(
              data,
              manifest: await _fetchReleaseManifest(data),
            );
      if (remoteVersionInfo == null) {
        if (!isAuto) {
          SmartDialog.showToast(tr('utils.update.showtoast_0c9559f0'));
        }
        return;
      }

      if (!useCachedInfo && remoteTag != null && remoteTag.isNotEmpty) {
        await prefs.writeAll([
          K.updateCheckTag.to(remoteTag),
          K.updateCheckLocalVersionCode.to(BuildConfig.versionCode),
          K.updateCheckRemoteVersionCode.to(remoteVersionInfo.versionCode),
        ]);
      }

      if (!shouldNotifyUpdate(
        localVersionCode: BuildConfig.versionCode,
        remoteVersionCode: remoteVersionInfo.versionCode,
      )) {
        if (!isAuto) {
          SmartDialog.showToast(tr('utils.update.showtoast_bc310480'));
        }
      } else if (isAuto &&
          prefs.read(K.skipVersion) == remoteVersionInfo.releaseTag) {
        // 用户已选择跳过此版本，静默忽略
      } else {
        Map<String, dynamic>? bestAsset;
        if (PlatformUtils.isAndroid) {
          bestAsset = await _findBestAsset(data);
        }
        SmartDialog.show<void>(
          animationType: SmartAnimationType.centerFade_otherSlide,
          builder: (context) {
            final colorScheme = ColorScheme.of(context);
            Widget downloadBtn(String text, {String? ext, String? url}) =>
                FilledButton(
                  onPressed: () => onDownload(data, ext: ext, url: url),
                  child: Text(text),
                );
            return UpdateDialog(
              version: data['tag_name'] as String,
              body: data['body'] as String? ?? '',
              actions: [
                if (isAuto)
                  TextButton(
                    onPressed: () {
                      SmartDialog.dismiss<void>();
                      prefs.write(
                        K.skipVersion.to(remoteVersionInfo.releaseTag),
                      );
                    },
                    child: Text(
                      tr('utils.update.text_c944c392'),
                      style: TextStyle(color: colorScheme.onSurfaceVariant),
                    ),
                  ),
                TextButton(
                  onPressed: SmartDialog.dismiss<void>,
                  child: Text(
                    tr('utils.update.text_2cd0f3be'),
                    style: TextStyle(color: colorScheme.onSurfaceVariant),
                  ),
                ),
                if (PlatformUtils.isWindows) ...[
                  downloadBtn('zip', ext: 'zip'),
                  downloadBtn('exe', ext: 'exe'),
                ] else if (PlatformUtils.isLinux) ...[
                  downloadBtn('rpm', ext: 'rpm'),
                  downloadBtn('deb', ext: 'deb'),
                  downloadBtn('targz', ext: 'tar.gz'),
                ] else if (PlatformUtils.isAndroid) ...[
                  if (bestAsset != null)
                    downloadBtn(
                      tr('utils.update.downloadApk'),
                      url: bestAsset['browser_download_url'] as String?,
                    )
                  else
                    downloadBtn('Github'),
                ] else
                  downloadBtn('Github'),
              ],
            );
          },
        );
      }
    } catch (e) {
      if (kDebugMode) debugPrint('failed to check update: $e');
    }
  }

  // 下载适用于当前系统的安装包
  static Future<void> onDownload(
    Map<String, dynamic> data, {
    String? ext,
    String? url,
  }) async {
    SmartDialog.dismiss<void>();
    if (url != null) {
      LinkOpener.open(url);
      return;
    }
    try {
      void download(String plat) {
        for (final asset in _assets(data)) {
          final name = asset['name'];
          final link = asset['browser_download_url'];
          if (name is String &&
              link is String &&
              name.contains(plat) &&
              (ext == null || ext.isEmpty || name.endsWith(ext))) {
            LinkOpener.open(link);
            return;
          }
        }
        throw UnsupportedError('platform not found: $plat');
      }

      if (PlatformUtils.isAndroid) {
        // 获取设备信息
        AndroidDeviceInfo androidInfo = await DeviceInfoPlugin().androidInfo;
        // [arm64-v8a]
        download(androidInfo.supportedAbis.first);
      } else {
        download(Platform.operatingSystem);
      }
    } catch (e) {
      if (kDebugMode) debugPrint('download error: $e');
      LinkOpener.open(
        data['html_url'] as String? ?? '${Constants.sourceCodeUrl}/releases',
      );
    }
  }

  static Future<Map<String, dynamic>?> _findBestAsset(
    Map<String, dynamic> data,
  ) async {
    final assets = _assets(data);
    if (assets.isEmpty) return null;

    if (PlatformUtils.isAndroid) {
      final AndroidDeviceInfo androidInfo =
          await DeviceInfoPlugin().androidInfo;
      final List<String> abis = androidInfo.supportedAbis;
      for (final String abi in abis) {
        final asset = assets.firstWhereOrNull(
          (e) => e['name'].toString().toLowerCase().contains(abi.toLowerCase()),
        );
        if (asset != null) return asset;
      }
      // fallback to universal if available
      return assets.firstWhereOrNull(
        (e) => e['name'].toString().toLowerCase().contains('universal'),
      );
    }
    return null;
  }
}

class UpdateDialog extends StatelessWidget {
  const UpdateDialog({
    required this.version,
    required this.body,
    required this.actions,
    super.key,
  });

  final String version;
  final String body;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final colors = ColorScheme.of(context);
    final compact = MediaQuery.sizeOf(context).height < 500;
    return SafeArea(
      child: Dialog(
        insetPadding: EdgeInsets.symmetric(
          horizontal: 12,
          vertical: compact ? 8 : 24,
        ),
        constraints: const BoxConstraints(maxWidth: 680, maxHeight: 840),
        backgroundColor: colors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        clipBehavior: Clip.antiAlias,
        child: LayoutBuilder(
          builder: (context, bounds) {
            final gutter = bounds.maxWidth < 480 ? 20.0 : 32.0;
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Flexible(
                  child: SingleChildScrollView(
                    primary: false,
                    padding: EdgeInsets.fromLTRB(
                      gutter,
                      compact ? 12 : 24,
                      gutter,
                      12,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          tr('utils.update.text_61580acf'),
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: colors.onSurface,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          version,
                          style: TextStyle(
                            fontSize: 15,
                            color: colors.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 20),
                        SizedBox(
                          width: double.infinity,
                          child: UpdateNotes(body),
                        ),
                        const SizedBox(height: 12),
                        TextButton.icon(
                          onPressed: () => LinkOpener.open(
                            '${Constants.sourceCodeUrl}/commits/main',
                          ),
                          icon: const Icon(Icons.open_in_new, size: 16),
                          label: Text(tr('utils.update.text_a1aed89d')),
                        ),
                      ],
                    ),
                  ),
                ),
                Divider(height: 1, color: colors.outlineVariant),
                ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight: bounds.maxHeight * 0.4,
                  ),
                  child: SingleChildScrollView(
                    primary: false,
                    padding: EdgeInsets.symmetric(
                      horizontal: gutter - 8,
                      vertical: compact ? 4 : 10,
                    ),
                    child: Wrap(
                      alignment: WrapAlignment.end,
                      spacing: 6,
                      runSpacing: 4,
                      children: actions,
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class UpdateNotes extends StatelessWidget {
  const UpdateNotes(this.body, {super.key});

  final String body;

  @override
  Widget build(BuildContext context) {
    final colors = ColorScheme.of(context);
    final text = TextStyle(color: colors.onSurface, fontSize: 16, height: 1.6);
    final heading = text.copyWith(fontWeight: FontWeight.bold, height: 1.35);
    final accent = TextStyle(color: colors.primary);
    final panel = BoxDecoration(
      color: colors.surfaceContainerHigh,
      borderRadius: BorderRadius.circular(6),
    );
    return MarkdownBody(
      data: body,
      styleSheet: MarkdownStyleSheet(
        blockSpacing: 12,
        listIndent: 22,
        p: text,
        h1: heading.copyWith(fontSize: 22),
        h2: heading.copyWith(fontSize: 20),
        h3: heading.copyWith(fontSize: 18),
        h4: heading.copyWith(fontSize: 16),
        h5: heading.copyWith(fontSize: 16),
        h6: heading.copyWith(fontSize: 16),
        a: accent,
        listBullet: text,
        checkbox: accent,
        blockquote: text,
        blockquoteDecoration: panel,
        code: text.copyWith(backgroundColor: colors.surfaceContainerHigh),
        codeblockDecoration: panel,
        tableHead: text,
        tableBody: text,
        tableBorder: TableBorder.all(color: colors.outlineVariant),
      ),
      onTapLink: (_, href, _) {
        if (href == null) return;
        final uri = Uri.tryParse(href);
        if (uri != null &&
            uri.host.isNotEmpty &&
            (uri.scheme == 'https' || uri.scheme == 'http')) {
          LinkOpener.open(href);
        }
      },
    );
  }
}
