import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:pilinarafuture/utils/storage.dart';

abstract final class DefaultSettings {
  static Future<void> apply() async {
    final text = await rootBundle.loadString(
      'assets/settings/default_settings.json',
    );
    final data = jsonDecode(text) as Map<String, dynamic>;
    await GStorage.importAllJsonSettings(data, merge: true);
  }
}
