import 'dart:convert';

import 'package:pilinarafuture/settings/settings.dart';

/// The profile list and its active index are one versioned value. Never
/// resolve them by parsing the same JSON twice, or expose a mutable secret.
final class AiProfiles {
  const AiProfiles._(this.items, this.active);
  final List<Map<String, String>> items;
  final int active;
  Map<String, String> get selected => items[active];

  static AiProfiles? parse(String? raw) {
    if (raw == null) return null;
    try {
      if (jsonDecode(raw)
          case {
            'profiles': final List<Object?> profiles,
            'active': final int active,
          }
          when active >= 0 && active < profiles.length) {
        final items = <Map<String, String>>[];
        for (final profile in profiles) {
          if (profile is! Map<String, dynamic> ||
              profile['name'] is! String ||
              profile.values.any((v) => v is! String)) {
            return null;
          }
          items.add(Map<String, String>.unmodifiable(profile));
        }
        return AiProfiles._(List.unmodifiable(items), active);
      }
    } on FormatException {
      return null;
    }
    return null;
  }
}

extension ChatProfiles on Settings {
  AiProfiles get aiProfiles =>
      AiProfiles.parse(stored(K.aiApiProfiles)) ??
      AiProfiles._(
        List.unmodifiable([
          Map<String, String>.unmodifiable({
            'name': '默认配置',
            'url': stored(K.aiApiUrl) ?? '',
            'key': stored(K.aiApiKey) ?? '',
            'model': stored(K.aiModel) ?? '',
            'effort': stored(K.aiReasoningEffort) ?? 'default',
          }),
        ]),
        0,
      );

  Future<void> saveAiApiProfiles(
    List<Map<String, String>> profiles,
    int active,
  ) {
    if (active < 0 ||
        active >= profiles.length ||
        profiles.any((item) => !item.containsKey('name'))) {
      throw ArgumentError('无效的配置序号或名称');
    }
    return write(
      K.aiApiProfiles.to(jsonEncode({'profiles': profiles, 'active': active})),
    );
  }
}
