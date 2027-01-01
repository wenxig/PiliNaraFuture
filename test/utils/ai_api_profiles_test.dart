import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';

import 'package:pilinarafuture/features/chat/application/playback.dart';
import 'package:pilinarafuture/pages/ai_chat/controller.dart';
import 'package:pilinarafuture/services/ai_chat/ai_chat_service.dart';
import 'package:pilinarafuture/settings/ai_profiles.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/storage/boxes.dart';
import 'package:pilinarafuture/utils/storage_key.dart';

class _Playback extends Fake implements ChatPlayback {}

void main() {
  late Directory temp;
  setUpAll(() async {
    temp = await Directory.systemTemp.createTemp('ai-profiles-');
    Hive.init(temp.path);
    localBoxes.setting = await Hive.openBox('settings');
  });
  tearDownAll(() async {
    await Hive.close();
    await temp.delete(recursive: true);
  });

  test(
    'legacy settings supply the default and recover from invalid profiles',
    () async {
      await localBoxes.setting.putAll({
        SettingBoxKey.aiApiUrl: 'https://example.org/v1',
        SettingBoxKey.aiModel: 'legacy',
        SettingBoxKey.aiApiKey: 'legacy-key',
        SettingBoxKey.aiApiProfiles: '{"active":3,"profiles":[]}',
      });
      expect(prefs.aiProfiles.items.single['url'], 'https://example.org/v1');
      expect((prefs.aiProfiles.selected['model'] ?? ''), 'legacy');
      expect((prefs.aiProfiles.selected['key'] ?? ''), 'legacy-key');
    },
  );

  test('invalid snapshots never expose partial credentials or replace a valid list', () async {
    for (final raw in [
      '{',
      '[]',
      '{"active":-1,"profiles":[{"name":"a"}]}',
      '{"active":0,"profiles":[{"name":"a"},{"key":4}]}',
      '{"active":0,"profiles":[{"name":2}]}',
    ]) {
      expect(AiProfiles.parse(raw), isNull);
    }
    await prefs.saveAiApiProfiles([
      {'name': 'one'},
      {'name': 'two'},
    ], 1);
    final snapshot = prefs.aiProfiles;
    expect(snapshot.selected['name'], 'two');
    expect(snapshot.selected.clear, throwsUnsupportedError);
    expect(snapshot.items.clear, throwsUnsupportedError);
    expect(() => prefs.saveAiApiProfiles([], 1), throwsArgumentError);
    expect(prefs.aiProfiles.selected, snapshot.selected);
    await prefs.saveAiApiProfiles([
      {'name': 'next'},
    ], 0);
    expect(snapshot.selected['name'], 'two');
    expect(prefs.aiProfiles.selected['name'], 'next');
  });

  test(
    'video override routes model discovery and chat to its own endpoint',
    () async {
      // Flutter's test binding otherwise intercepts even the loopback server.
      final previous = HttpOverrides.current;
      HttpOverrides.global = null;
      addTearDown(() => HttpOverrides.global = previous);
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close(force: true));
      final profile = {
        'name': 'local',
        'url': 'http://127.0.0.1:${server.port}/v1',
        'key': 'local-key',
        'model': 'local-model',
        'effort': 'high',
      };
      await prefs.saveAiApiProfiles([
        {'name': 'global', 'model': 'global-model'},
        profile,
      ], 0);
      final first = AiChatController(_Playback())
        ..selectedProfile.value = profile;
      expect(
        AiChatController(_Playback()).currentProfile['model'],
        'global-model',
      );
      final paths = <String>[];
      server.listen((request) async {
        paths.add(request.uri.path);
        expect(request.headers.value('authorization'), 'Bearer local-key');
        if (request.method == 'GET') {
          request.response.headers.contentType = ContentType.json;
          request.response.write('{"data":[{"id":"local-model"}]}');
        } else {
          final body = jsonDecode(await utf8.decoder.bind(request).join());
          expect(body['model'], 'local-model');
          expect(body['reasoning_effort'], 'high');
          request.response.write('data: [DONE]\n\n');
        }
        await request.response.close();
      });
      final selected = first.currentProfile;
      expect(await AiChatService.fetchModels(profile: selected), [
        'local-model',
      ]);
      await AiChatService.streamChat(
        profile: selected,
        model: selected['model'],
        reasoningEffort: selected['effort'],
        messages: const [],
        cancelToken: CancelToken(),
      ).drain<void>();
      expect(paths, ['/v1/models', '/v1/chat/completions']);
      expect((prefs.aiProfiles.selected['model'] ?? ''), 'global-model');
    },
  );
}
