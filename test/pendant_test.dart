import 'package:flutter_test/flutter_test.dart';
import 'package:pilinarafuture/models/model_avatar.dart';
import 'package:pilinarafuture/models/user/info.dart';
import 'package:pilinarafuture/models_new/member_card_info/card.dart';

void main() {
  test('作者名片优先使用动态头像框', () {
    final card = Card.fromJson({
      'pendant': {'image': 'a.png', 'image_enhance': 'a.webp'},
    });
    expect(card.pendant?.image, 'a.webp');
    expect(Card.fromJson({}).pendant, isNull);
  });

  test('增强图为空时使用静态图，不展示逐帧序列', () {
    expect(
      Pendant.imageFrom({'image_enhance': ' ', 'image': 'a.png'}),
      'a.png',
    );
    expect(Pendant.imageFrom({'image_enhance_frame': 'sheet.png'}), isNull);
    expect(Pendant.imageFrom(null), isNull);
  });

  test('只更换或摘下头像框也会更新账号缓存', () {
    final cached = UserInfoData(pendant: <dynamic, dynamic>{'image': 'a.png'});
    expect(cached, UserInfoData(pendant: {'image': 'a.png'}));
    expect(cached, isNot(UserInfoData(pendant: {'image': 'b.png'})));
    expect(cached, isNot(UserInfoData(pendant: {'image': ''})));
  });
}
