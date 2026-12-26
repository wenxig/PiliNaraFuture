import 'package:flutter_test/flutter_test.dart';
import 'package:pilinarafuture/common/widgets/pendant_lookup.dart';
import 'package:pilinarafuture/grpc/bilibili/dagw/component/avatar/common.pb.dart';
import 'package:pilinarafuture/grpc/bilibili/dagw/component/avatar/v1.pb.dart';
import 'package:pilinarafuture/models/avatar_layers.dart';
import 'package:pilinarafuture/models_new/follow/list.dart';

Layer layer(
  String id,
  String url, {
  bool animated = false,
  bool visible = true,
}) {
  final src = ResourceSource(remote: RemoteRes(url: url));
  return Layer(
    layerId: id,
    visible: visible,
    resource: animated
        ? BasicLayerResource(resAnimation: ResAnimation(webpSrc: src))
        : BasicLayerResource(resImage: ResImage(imageSrc: src)),
  );
}

void main() {
  test('评论和私信头像按图层识别挂件，跳过头像、徽章和隐藏图层', () {
    final avatar = AvatarItem(
      fallbackLayers: LayerGroup(
        layers: [
          layer('face', '/bfs/face/user.png'),
          layer('badge', '/bfs/vip/badge.png'),
          layer('pendant', 'hidden.webp', animated: true, visible: false),
        ],
      ),
    );
    expect(avatar.pendantUrl, isNull);
    avatar.fallbackLayers.layers.add(layer('unknown', '/bfs/garb/item/a.png'));
    expect(avatar.pendantUrl, '/bfs/garb/item/a.png');
    avatar.layers.add(
      LayerGroup(layers: [layer('PENDANT', 'a.webp', animated: true)]),
    );
    expect(avatar.pendantUrl, 'a.webp');
  });

  test('关注列表保留接口中的动态头像框', () {
    final item = FollowItemModel.fromJson({
      'mid': 1,
      'pendant': {'image_enhance': 'frame.webp'},
    });
    expect(item.pendantImage, 'frame.webp');
  });

  test('批量补查合并重复 UID，缓存未佩戴结果，失败不影响后续批次', () async {
    final calls = <List<int>>[];
    final lookup = PendantLookup(
      batchSize: () => 2,
      fetch: (ids) async {
        calls.add(ids);
        if (ids.contains(3)) throw Exception();
        return {1: 'one.webp', 2: null};
      },
    );
    final skipped = lookup.resolve(4, active: () => false);
    final result = await Future.wait([1, 2, 1, 3].map(lookup.resolve));
    expect(await skipped, isNull);
    expect(result, ['one.webp', null, 'one.webp', null]);
    expect(await lookup.resolve(2), isNull);
    expect(await lookup.resolve(1), 'one.webp');
    expect(calls, [
      [1, 2],
      [3],
    ]);
  });
}
