import 'package:flutter_test/flutter_test.dart';
import 'package:pilinarafuture/domain/user_visibility.dart';
import 'package:pilinarafuture/models/search/result.dart';
import 'package:pilinarafuture/models_new/live/live_second_list/data.dart';
import 'package:pilinarafuture/models_new/live/live_superchat/data.dart';

void main() {
  final visibility = UserVisibility(
    blocked: const {1, 2},
    allowed: (mid) => mid == 2,
  );

  test('live area honours exemptions and keeps source order', () {
    final data = LiveSecondData.fromJson({
      'list': [
        for (final id in [1, 3, 2]) <String, dynamic>{'uid': id},
      ],
    }, visibility: visibility);
    expect(data.cardList!.map((i) => i.uid), [3, 2]);
  });

  test('aggregate user cards keep strict blocking and live activity stays on the live origin', () {
    const origin = 'https://live.bilibili.com';
    final data = SearchVideoData.fromSearchAll(
      {
        'result': [
          {
            'result_type': 'bili_user',
            'data': [
              for (final id in [1, 2, 3]) <String, dynamic>{'mid': id},
            ],
          },
          {
            'result_type': 'activity',
            'data': [
              <String, dynamic>{'url': '$origin.example/1'},
              <String, dynamic>{'url': '$origin/2'},
            ],
          },
        ],
      },
      visibility: visibility,
      liveOrigin: origin,
    );
    expect(data.searchUser!.single.mid, 3);
    expect(data.searchActivity!.single.url, '$origin/2');
  });

  test(
    'super chat reads the supplied medal preference without a global account',
    () {
      final data = SuperChatData.fromJson(
        {
          'list': [
            <String, dynamic>{
              'id': 123,
              'uid': 7,
              'price': 10,
              'start_time': 10,
              'end_time': 30,
              'message': 'hello',
              'token': '',
              'ts': 10,
              'user_info': <String, dynamic>{'face': '', 'uname': 'A'},
              'uinfo': <String, dynamic>{'medal': 'disabled'},
            },
          ],
        },
        9,
        showMedal: false,
      );
      expect(data.list!.single.roomid, 9);
      expect(data.list!.single.medalInfo, isNull);
      expect(data.list!.single.id, 123);
    },
  );
}
