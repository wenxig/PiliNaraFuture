import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:pilinarafuture/utils/storage.dart';

abstract final class DefaultSettings {
  static Future<void> apply() async {
    final text = await rootBundle.loadString(
      'assets/settings/default_settings.json',
    );
    final data = jsonDecode(text) as Map<String, dynamic>;
    await GStorage.setting.putAll(data['setting'] as Map);
    await GStorage.video.putAll(data['video'] as Map);
  }
}
