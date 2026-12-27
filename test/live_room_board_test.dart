import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pilinarafuture/common/widgets/pendant_avatar.dart';
import 'package:pilinarafuture/models_new/live/room_board.dart';
import 'package:pilinarafuture/models_new/live/live_room_info_h5/room_info.dart';
import 'package:pilinarafuture/pages/live_room/widgets/room_board.dart';

void main() {
  test('榜单保留实际名次和上时段数据', () {
    for (final board in [
      RoomBoard.hot,
      RoomBoard.newcomers,
      RoomBoard.popular,
    ]) {
      final result = RoomBoardData.fromJson(
        {
          board == RoomBoard.popular ? 'list_new' : 'list': [
            {
              'rank': 4,
              'score': 770,
              'room_id': 30,
              'area_parent_id': 2,
              'uinfo': {
                'uid': 100,
                'base': {'name': '主播', 'face': 'avatar'},
              },
            },
          ],
          'last_top': [
            {'room_id': 20, 'rank': 1},
          ],
        },
        board,
        10,
      );
      final item = result.entries.single;
      expect(
        (
          item.rank,
          item.score,
          item.uid,
          item.name,
          item.roomId,
          item.parentAreaId,
        ),
        (4, 770, 100, '主播', 30, 2),
      );
      expect(result.previous.single.roomId, 20);
    }
  });

  test('联播列表合并分组和实时视角，去除本房、重复与下播房间', () {
    final result = RoomBoardData.fromJson(
      {
        'anchor_infos': [
          {'room_id': 10},
          {'room_id': 11, 'live_status': 0},
        ],
        'relation_view': [
          {'room_id': 12, 'anchor_name': 'A'},
        ],
        'compose_info': {
          'whole_session': {
            'members': [
              {'room_id': 12, 'name': 'A'},
            ],
          },
          'split_sessions': [
            {
              'members': [
                {'room_id': 13, 'name': 'B', 'live_status': true},
              ],
            },
          ],
        },
      },
      RoomBoard.views,
      10,
    );
    expect(result.entries.map((e) => e.roomId), [12, 13]);
    expect(
      RoomBoardData.fromJson(
        {'anchor_infos': null, 'compose_info': null},
        RoomBoard.views,
        10,
      ).entries,
      isEmpty,
    );
  });

  testWidgets('窄屏视角抽屉选择对应的联播房间', (tester) async {
    PendantAvatar.showDecorate = false;
    RoomEntry? selected;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async {
                selected = await showModalBottomSheet<RoomEntry>(
                  context: context,
                  builder: (sheet) => SizedBox(
                    width: 280,
                    height: 250,
                    child: RoomBoardPanel(
                      board: RoomBoard.views,
                      onSelected: (entry) => Navigator.pop(sheet, entry),
                      room: RoomInfo.fromJson({'uid': 1}),
                      roomId: 1,
                      views: [
                        RoomEntry.fromJson({'room_id': 2, 'name': '另一位主播'}),
                      ],
                    ),
                  ),
                );
              },
              child: const Text('选择'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('选择'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('另一位主播'));
    await tester.pumpAndSettle();
    expect(selected?.roomId, 2);
  });
}
