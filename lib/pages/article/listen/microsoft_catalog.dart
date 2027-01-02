import 'package:dio/dio.dart';

import 'package:pilinarafuture/http/network_proxy.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/pages/article/listen/voice.dart';
import 'package:pilinarafuture/settings/settings.dart';

class MicrosoftDemoCatalog {
  static List<SpeechVoice> cached() {
    try {
      return (prefs.stored(K.articleSpeechMicrosoftDemoCatalog) ?? [])
          .map((e) => SpeechVoice.fromJson(e as Map))
          .toList();
    } catch (_) {
      return [];
    }
  }

  static Future<List<SpeechVoice>> fetch() async {
    final http = createApiClient(
      BaseOptions(
        connectTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 15),
      ),
    );
    try {
      final response = await http.get<List<dynamic>>(
        'https://eastus.api.speech.microsoft.com/cognitiveservices/voices/list',
        options: Options(
          headers: {
            'Origin': 'https://azure.microsoft.com',
            'Referer': 'https://azure.microsoft.com',
            'X-Ms-Useragent': 'SpeechStudio/2021.05.001',
          },
        ),
      );
      final voices = parse(response.data ?? []);
      if (voices.isEmpty) {
        throw StateError(
          tr('pages.article.listen.microsoft_catalog.error_b57fc515'),
        );
      }
      await prefs.write(
        K.articleSpeechMicrosoftDemoCatalog.to(
          voices.map((e) => e.toJson()).toList(),
        ),
      );
      return voices;
    } finally {
      http.close();
    }
  }

  static List<SpeechVoice> parse(List<dynamic> data) => [
    for (final entry in data.whereType<Map<String, dynamic>>())
      if (entry['ShortName'] is String && entry['Locale'] is String)
        SpeechVoice(
          model: 'microsoft-demo',
          id: entry['ShortName'] as String,
          name:
              entry['LocalName'] as String? ??
              entry['DisplayName'] as String? ??
              entry['ShortName'] as String,
          locale: entry['Locale'] as String,
          gender: switch (entry['Gender']) {
            'Female' => '女',
            'Male' => '男',
            _ => entry['Gender'] as String? ?? '',
          },
          style: (entry['StyleList'] as List? ?? []).whereType<String>().join(
            '、',
          ),
          age: '',
        ),
  ];
}
