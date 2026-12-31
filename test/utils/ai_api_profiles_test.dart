import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';

import 'package:pilinarafuture/features/chat/application/playback.dart';
import 'package:pilinarafuture/pages/ai_chat/controller.dart';
import 'package:pilinarafuture/services/ai_chat/ai_chat_service.dart';
import 'package:pilinarafuture/storage/boxes.dart';
import 'package:pilinarafuture/utils/storage_key.dart';
import 'package:pilinarafuture/utils/storage_pref.dart';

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
      expect(Pref.aiApiProfiles.single['url'], 'https://example.org/v1');
      expect(Pref.aiModel, 'legacy');
      expect(Pref.aiApiKey, 'legacy-key');
    },
  );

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
      Pref.saveAiApiProfiles([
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
      expect(Pref.aiModel, 'global-model');
    },
  );
}
