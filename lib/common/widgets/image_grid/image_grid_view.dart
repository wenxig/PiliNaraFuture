import 'package:pilinarafuture/settings/settings.dart';
/*
 * This file is part of PiliPlus
 *
 * PiliPlus is free software: you can redistribute it and/or modify
 * it under the terms of the GNU General Public License as published by
 * the Free Software Foundation, either version 3 of the License, or
 * (at your option) any later version.
 *
 * PiliPlus is distributed in the hope that it will be useful,
 * but WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
 * GNU General Public License for more details.
 *
 * You should have received a copy of the GNU General Public License
 * along with PiliPlus.  If not, see <https://www.gnu.org/licenses/>.
 */

import 'package:flutter/services.dart' show HapticFeedback;
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/widgets/badge.dart';
import 'package:pilinarafuture/common/widgets/image/network_img_layer.dart';
import 'package:pilinarafuture/common/widgets/image_grid/image_grid_builder.dart';
import 'package:pilinarafuture/common/widgets/image_viewer/gallery_viewer.dart';
import 'package:pilinarafuture/common/widgets/scaffold/mini_scaffold.dart';
import 'package:pilinarafuture/design/menu/popup.dart';
import 'package:pilinarafuture/design/menu/transition.dart';
import 'package:pilinarafuture/design/menu_position.dart';
import 'package:pilinarafuture/design/style.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/common/image_preview_type.dart';
import 'package:pilinarafuture/platform/environment.dart';
import 'package:pilinarafuture/router/route_id.dart';
import 'package:pilinarafuture/utils/image_utils.dart';
import 'package:pilinarafuture/utils/link_opener.dart';

final class ImageModel {
  ImageModel({
    required num? width,
    required num? height,
    required this.url,
    this.liveUrl,
  }) : width = _dimension(width),
       height = _dimension(height);

  static num _dimension(num? value) =>
      value != null && value.isFinite && value > 0 ? value : 1;
  final num width;
  final num height;
  final String url;
  final String? liveUrl;
  bool get isLongPic => width > 100 && height / width > Style.imgMaxRatio;
  bool get isLivePhoto =>
      liveUrl?.isNotEmpty == true && prefs.read(K.enableLivePhoto);
}

class ImageGridView extends StatefulWidget {
  const ImageGridView({
    super.key,
    required this.picArr,
    this.onViewImage,
    this.fullScreen = false,
  });

  final List<ImageModel> picArr;
  final VoidCallback? onViewImage;
  final bool fullScreen;

  @override
  State<ImageGridView> createState() => _ImageGridState();
}

class _ImageGridState extends State<ImageGridView> {
  final _group = Object();
  List<ImageModel> get picArr => widget.picArr;
  static final _inlinePreview = {
    RouteId.videoV.legacy,
    RouteId.dynamicDetail.legacy,
    RouteId.articlePage.legacy,
  };

  void _onTap(int index, List<Object> tags) {
    final imgList = picArr.map((item) {
      bool isLive = item.isLivePhoto;
      return SourceModel(
        sourceType: isLive ? .livePhoto : .networkImage,
        url: item.url,
        liveUrl: isLive ? item.liveUrl : null,
        width: isLive ? item.width.toInt() : null,
        height: isLive ? item.height.toInt() : null,
        isLongPic: item.isLongPic,
      );
    }).toList();
    if (prefs.read(K.horizontalPreview) &&
        !widget.fullScreen &&
        MediaQuery.orientationOf(context) == Orientation.landscape &&
        _inlinePreview.contains(ModalRoute.settingsOf(context)?.name)) {
      final scaffoldState = MiniScaffold.maybeOf(context);
      if (scaffoldState != null) {
        widget.onViewImage?.call();
        scaffoldState.showBottomSheet(
          constraints: const BoxConstraints(),
          (context) => GalleryViewer(
            sources: imgList,
            initIndex: index,
            quality: prefs.read(K.defaultPicQa),
          ),
          enableDrag: false,
        );
        return;
      }
    }
    showGallery(
      initialPage: index,
      imgList: imgList,
      imageTags: tags,
    );
  }

  BorderRadius _borderRadius(
    int col,
    int length,
    int index, {
    Radius r = Style.imgRadius,
  }) {
    if (length == 1) return Style.mdRadius;

    final bool hasUp = index - col >= 0;
    final bool hasDown = index + col < length;

    final bool isRowStart = index % col == 0;
    final bool isRowEnd = index % col == col - 1 || index == length - 1;

    return BorderRadiusDirectional.only(
      topStart: !hasUp && isRowStart ? r : Radius.zero,
      topEnd: !hasUp && isRowEnd ? r : Radius.zero,
      bottomStart: !hasDown && isRowStart ? r : Radius.zero,
      bottomEnd: !hasDown && isRowEnd ? r : Radius.zero,
    ).resolve(Directionality.of(context));
  }

  void _showMenu(BuildContext context, int index, Offset offset) {
    HapticFeedback.mediumImpact();
    final item = picArr[index];
    showMorphMenu(
      context: context,
      position: menuPosition(offset),
      clipBehavior: Clip.antiAlias,
      items: [
        if (PlatformUtils.isMobile)
          CustomPopupMenuItem<void>(
            height: 42,
            onTap: () => ImageUtils.onShareImg(item.url),
            child: Text(
              tr('common.widgets.image_grid.image_grid_view.text_7e564575'),
              style: const TextStyle(fontSize: 14),
            ),
          ),
        CustomPopupMenuItem<void>(
          height: 42,
          onTap: () => ImageUtils.copyImg(item.url),
          child: Text(
            tr('common.widgets.image_grid.image_grid_view.text_4c2b82e6'),
            style: const TextStyle(fontSize: 14),
          ),
        ),
        CustomPopupMenuItem<void>(
          height: 42,
          onTap: () => ImageUtils.downloadImg([item.url]),
          child: Text(
            tr('common.widgets.image_grid.image_grid_view.text_850de13a'),
            style: const TextStyle(fontSize: 14),
          ),
        ),
        if (PlatformUtils.isDesktop)
          CustomPopupMenuItem<void>(
            height: 42,
            onTap: () => LinkOpener.open(item.url),
            child: Text(
              tr('common.widgets.image_grid.image_grid_view.text_46302248'),
              style: const TextStyle(fontSize: 14),
            ),
          ),
        if (picArr.length > 1)
          CustomPopupMenuItem<void>(
            onTap: () =>
                ImageUtils.downloadImg(picArr.map((item) => item.url).toList()),
            child: Text(
              tr('common.widgets.image_grid.image_grid_view.text_10f83016'),
              style: const TextStyle(fontSize: 14),
            ),
          ),
        if (item.isLivePhoto)
          CustomPopupMenuItem<void>(
            height: 42,
            onTap: () => ImageUtils.downloadLivePhoto(
              url: item.url,
              liveUrl: item.liveUrl!,
              width: item.width.toInt(),
              height: item.height.toInt(),
            ),
            child: Text(
              tr('common.widgets.image_grid.image_grid_view.text_d747ef4c', [
                PlatformUtils.isIOS
                    ? tr(
                        'common.widgets.image_grid.image_grid_view.argument_50349a59',
                      )
                    : tr(
                        'common.widgets.image_grid.image_grid_view.argument_c20f7618',
                      ),
              ]),
              style: const TextStyle(fontSize: 14),
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (picArr.isEmpty) return const SizedBox.shrink();
    final enableImgMenu = prefs.read(K.enableImgMenu);
    final occurrences = <String, int>{};
    final tags = [
      for (final image in picArr)
        (
          _group,
          image.url,
          occurrences.update(image.url, (n) => n + 1, ifAbsent: () => 0),
        ),
    ];
    final source = picArr.first;
    return Padding(
      padding: const .only(top: 6),
      child: ImageGridBuilder(
        itemCount: picArr.length,
        itemKey: (index) => ValueKey(tags[index]),
        singleImage: picArr.length == 1
            ? Size(source.width.toDouble(), source.height.toDouble())
            : null,
        onTap: (index) => _onTap(index, tags),
        label: (index) => tr(
          'common.widgets.image_grid.image_grid_view.label_a5df85d0',
          [index + 1, picArr.length],
        ),
        onSecondaryTapUp: enableImgMenu && PlatformUtils.isDesktop
            ? (index, offset) => _showMenu(context, index, offset)
            : null,
        onLongPressStart: enableImgMenu && PlatformUtils.isMobile
            ? (index, offset) => _showMenu(context, index, offset)
            : null,
        itemBuilder: (context, info, index) {
          final width = info.size.width;
          final height = info.size.height;
          final item = picArr[index];
          final borderRadius = _borderRadius(
            info.column,
            picArr.length,
            index,
          );
          final child = Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              NetworkImgLayer(
                src: item.url,
                width: width,
                height: height,
                borderRadius: borderRadius,
                alignment: item.isLongPic ? .topCenter : .center,
                cacheWidth: item.width <= item.height,
              ),
              if (item.isLivePhoto)
                const PBadge(text: 'Live', right: 8, bottom: 8, type: .gray)
              else if (item.isLongPic)
                PBadge(
                  text: tr(
                    'common.widgets.image_grid.image_grid_view.text_d8ba70e2',
                  ),
                  right: 8,
                  bottom: 8,
                ),
            ],
          );
          return item.isLongPic ? child : Hero(tag: tags[index], child: child);
        },
      ),
    );
  }
}
