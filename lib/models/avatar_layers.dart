import 'package:pilinarafuture/grpc/bilibili/dagw/component/avatar/v1.pb.dart';

extension AvatarPendant on AvatarItem {
  String? get pendantUrl {
    String? image;
    for (final group in [...layers, fallbackLayers]) {
      for (final layer in group.layers) {
        if (layer.hasVisible() && !layer.visible) continue;
        final resource = layer.resource;
        final animation = resource.resAnimation.webpSrc.remote.url;
        final still = resource.resImage.imageSrc.remote.url;
        bool isPendant(String url) =>
            url.isNotEmpty &&
            (layer.layerId.toLowerCase().contains('pendant') ||
                url.contains('/bfs/garb/item/') ||
                url.contains('/bfs/pendant/'));
        if (isPendant(animation)) return animation;
        if (isPendant(still)) image ??= still;
      }
    }
    return image;
  }
}
