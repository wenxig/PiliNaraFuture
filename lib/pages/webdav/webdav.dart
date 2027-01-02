import 'dart:convert';

import 'package:flutter/widgets.dart' show BuildContext;
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:webdav_client/webdav_client.dart' as webdav;

import 'package:pilinarafuture/common/constants.dart';
import 'package:pilinarafuture/domain/import_cancelled.dart';
import 'package:pilinarafuture/domain/tuples.dart';
import 'package:pilinarafuture/features/settings/presentation/import_preview.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/storage/local_storage.dart';
import 'package:pilinarafuture/utils/device_utils.dart';

typedef _WebDavConfig = ({
  String uri,
  String username,
  String password,
  String directory,
});

class WebDav {
  _WebDavConfig? _clientConfig;
  webdav.Client? _client;

  WebDav._internal();
  static final WebDav _instance = WebDav._internal();
  factory WebDav() => _instance;

  _WebDavConfig _getConfig() {
    String directory = prefs.read(K.webdavDirectory);
    if (!directory.endsWith('/')) {
      directory += '/';
    }
    return (
      uri: prefs.read(K.webdavUri),
      username: prefs.read(K.webdavUsername),
      password: prefs.stored(K.webdavPassword) ?? '',
      directory: '$directory${Constants.appName}',
    );
  }

  Future<webdav.Client> _connect(
    _WebDavConfig config, {
    bool force = false,
  }) async {
    final cachedClient = _client;
    if (!force && cachedClient != null && _clientConfig == config) {
      return cachedClient;
    }

    final client =
        webdav.newClient(
            config.uri,
            user: config.username,
            password: config.password,
          )
          ..setHeaders({'accept-charset': 'utf-8'})
          ..setConnectTimeout(12000)
          ..setReceiveTimeout(12000)
          ..setSendTimeout(12000);

    await client.mkdirAll(config.directory);
    _clientConfig = config;
    _client = client;
    return client;
  }

  Future<Pair<bool, String?>> init() async {
    try {
      await _connect(_getConfig(), force: true);

      return Pair(first: true, second: null);
    } catch (e) {
      return Pair(first: false, second: e.toString());
    }
  }

  String _getFileName() =>
      'pilinarafuture_settings_${DeviceUtils.platformName}.json';

  Future<void> backup() async {
    // Keep the payload bound to the same settings snapshot as the connection.
    final config = _getConfig();
    final data = appStorage.exportAllSettings();
    final webdav.Client client;
    try {
      client = await _connect(config);
    } catch (e) {
      SmartDialog.showToast(tr('pages.webdav.webdav.showtoast_3f27a3dc', [e]));
      return;
    }
    try {
      final path = '${config.directory}/${_getFileName()}';
      try {
        await client.remove(path);
      } catch (_) {}
      await client.write(path, utf8.encode(data));
      SmartDialog.showToast(tr('pages.webdav.webdav.showtoast_8adf103c'));
    } catch (e) {
      SmartDialog.showToast(tr('pages.webdav.webdav.showtoast_a03cd728', [e]));
    }
  }

  Future<void> restore(BuildContext context) async {
    final config = _getConfig();
    final webdav.Client client;
    try {
      client = await _connect(config);
    } catch (e) {
      SmartDialog.showToast(tr('pages.webdav.webdav.showtoast_e96c1f8a', [e]));
      return;
    }
    try {
      List<int> data;
      try {
        data = await client.read('${config.directory}/${_getFileName()}');
      } catch (_) {
        final legacyDirectory = config.directory.replaceFirst(
          RegExp(r'[^/]+$'),
          'PiliNara',
        );
        final suffix = 'settings_${DeviceUtils.platformName}.json';
        try {
          data = await client.read('$legacyDirectory/pilinara_$suffix');
        } catch (_) {
          data = await client.read('$legacyDirectory/piliplus_$suffix');
        }
      }
      if (!context.mounted) return;
      try {
        await previewSettingsImport(
          context,
          jsonDecode(utf8.decode(data)) as Map<String, dynamic>,
        );
      } on ImportCancelled {
        return;
      }
      SmartDialog.showToast(tr('pages.webdav.webdav.showtoast_9161dcfa'));
    } catch (e) {
      SmartDialog.showToast(tr('pages.webdav.webdav.showtoast_e55f4e3b', [e]));
    }
  }
}
