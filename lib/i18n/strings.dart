import 'dart:convert';
import 'dart:ui' show Locale;

import 'package:flutter/services.dart';

const chineseStringsAsset = 'assets/i18n/zh-CN.json';
const englishStringsAsset = 'assets/i18n/en.json';
const chineseLocale = Locale('zh', 'CN');
const englishLocale = Locale('en');
const appLocales = [chineseLocale, englishLocale];

Locale _locale = chineseLocale;
Locale get appLocale => _locale;

Map<String, String> _strings = const {};
final _placeholder = RegExp(r'\{(0|[1-9][0-9]*)\}');

/// Loads the bundled Chinese catalog before app services or widgets use [tr].
///
/// [bundle] may be supplied by tests. A malformed catalog fails at startup
/// rather than silently displaying message IDs across the app.
Future<void> loadChineseStrings({AssetBundle? bundle}) =>
    loadAppStrings(const [chineseLocale], bundle: bundle);

/// Keep framework widgets and app messages in the same language at startup.
Future<void> loadAppStrings(
  List<Locale> preferred, {
  AssetBundle? bundle,
}) async {
  final locale = preferred
      .map((item) => item.languageCode)
      .firstWhere((code) => code == 'en' || code == 'zh', orElse: () => 'zh');
  final asset = locale == 'en' ? englishStringsAsset : chineseStringsAsset;
  final json = jsonDecode(
    await (bundle ?? rootBundle).loadString(asset),
  );
  if (json is! Map<String, dynamic> ||
      json.isEmpty ||
      json.values.any((value) => value is! String)) {
    throw FormatException(
      'Expected a non-empty JSON object of message IDs and strings',
      asset,
    );
  }
  _locale = locale == 'en' ? englishLocale : chineseLocale;
  _strings = Map<String, String>.unmodifiable(json.cast<String, String>());
}

/// Looks up a UI message and replaces positional placeholders such as `{0}`.
///
/// Unknown IDs fall back to the ID itself. A missing argument leaves its
/// placeholder visible. Argument values are not interpreted as templates.
String tr(String key, [List<Object?> args = const []]) {
  final message = _strings[key] ?? key;
  if (args.isEmpty) return message;
  return message.replaceAllMapped(_placeholder, (match) {
    final index = int.tryParse(match[1]!);
    return index != null && index < args.length ? '${args[index]}' : match[0]!;
  });
}
