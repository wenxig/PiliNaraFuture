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

import 'package:pilinarafuture/common/widgets/flutter/morph_menu.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/common/assets.dart';
import 'package:pilinarafuture/common/style.dart';
import 'package:pilinarafuture/common/widgets/badge.dart';
import 'package:pilinarafuture/common/widgets/flutter/popup_menu.dart';
import 'package:pilinarafuture/common/widgets/image/network_img_layer.dart';
import 'package:pilinarafuture/common/widgets/image_grid/image_grid_builder.dart';
import 'package:pilinarafuture/common/widgets/image_viewer/gallery_viewer.dart';
import 'package:pilinarafuture/common/widgets/scaffold/mini_scaffold.dart';
import 'package:pilinarafuture/models/common/image_preview_type.dart';
import 'package:pilinarafuture/utils/extension/num_ext.dart';
import 'package:pilinarafuture/utils/global_data.dart';
import 'package:pilinarafuture/utils/image_utils.dart';
import 'package:pilinarafuture/utils/page_utils.dart';
import 'package:pilinarafuture/utils/platform_utils.dart';
import 'package:pilinarafuture/utils/storage_pref.dart';
import 'package:flutter/services.dart' show HapticFeedback;
import 'package:get/get_core/src/get_main.dart';
import 'package:get/get_navigation/src/extension_navigation.dart';
import 'package:material_ui/material_ui.dart';

class ImageModel {
  ImageModel({
    required num? width,
    required num? height,
    required this.url,
    this.liveUrl,
  }) {
    this.width = width == null || width == 0 ? 1 : width;
    this.height = height == null || height == 0 ? 1 : height;
  }

  late num width;
  late num height;
  String url;
  String? liveUrl;
  bool? _isLongPic;
  bool? _isLivePhoto;

  bool get isLongPic =>
      _isLongPic ??= (height / width) > Style.imgMaxRatio && width > 100;
  bool get isLivePhoto =>
      _isLivePhoto ??= enableLivePhoto && liveUrl?.isNotEmpty == true;

  static bool enableLivePhoto = Pref.enableLivePhoto;
}

class ImageGridView extends StatelessWidget {
  const ImageGridView({
    super.key,
    required this.picArr,
    this.onViewImage,
    this.fullScreen = false,
  });

  final List<ImageModel> picArr;
  final VoidCallback? onViewImage;
  final bool fullScreen;

  static bool horizontalPreview = Pref.horizontalPreview;
  static final _regex = RegExp(r'/videoV|/dynamicDetail$|/articlePage');

  void _onTap(BuildContext context, int index) {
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
    if (horizontalPreview &&
        !fullScreen &&
        Get.currentRoute.startsWith(_regex) &&
        !(MediaQuery.orientationOf(context) == Orientation.portrait)) {
      final scaffoldState = MiniScaffold.maybeOf(context);
      if (scaffoldState != null) {
        onViewImage?.call();
        scaffoldState.showBottomSheet(
          constraints: const BoxConstraints(),
          (context) => GalleryViewer(
            sources: imgList,
            initIndex: index,
            quality: GlobalData().imgQuality,
          ),
          enableDrag: false,
        );
        return;
      }
    }
    PageUtils.imageView(
      initialPage: index,
      imgList: imgList,
      tag: hashCode.toString(),
    );
  }

  static BorderRadius _borderRadius(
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

    return BorderRadius.only(
      topLeft: !hasUp && isRowStart ? r : Radius.zero,
      topRight: !hasUp && isRowEnd ? r : Radius.zero,
      bottomLeft: !hasDown && isRowStart ? r : Radius.zero,
      bottomRight: !hasDown && isRowEnd ? r : Radius.zero,
    );
  }

  static bool enableImgMenu = Pref.enableImgMenu;

  void _showMenu(BuildContext context, int index, Offset offset) {
    HapticFeedback.mediumImpact();
    final item = picArr[index];
    showMorphMenu(
      context: context,
      position: PageUtils.menuPosition(offset),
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
            onTap: () => PageUtils.launchURL(item.url),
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
    return Padding(
      padding: const .only(top: 6),
      child: ImageGridBuilder(
        picArr: picArr,
        onTap: (index) => _onTap(context, index),
        onSecondaryTapUp: enableImgMenu && PlatformUtils.isDesktop
            ? (index, offset) => _showMenu(context, index, offset)
            : null,
        onLongPressStart: enableImgMenu && PlatformUtils.isMobile
            ? (index, offset) => _showMenu(context, index, offset)
            : null,
        builder: (BuildContext context, ImageGridInfo info) {
          final width = info.size.width;
          final height = info.size.height;
          late final placeHolder = Container(
            width: width,
            height: height,
            decoration: BoxDecoration(
              color: ColorScheme.of(context).onInverseSurface
                  .withValues(alpha: 0.4),
            ),
            child: Image.asset(
              Assets.loading,
              width: width,
              height: height,
              cacheWidth: width.cacheSize(context),
            ),
          );
          return List.generate(picArr.length, (index) {
            void onTap() => _onTap(context, index);
            final item = picArr[index];
            final borderRadius = _borderRadius(
              info.column,
              picArr.length,
              index,
            );
            Widget child = Stack(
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
                  getPlaceHolder: () => placeHolder,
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
            if (!item.isLongPic) {
              child = Hero(tag: '${item.url}$hashCode', child: child);
            }
            child = Semantics(
              label: tr(
                'common.widgets.image_grid.image_grid_view.label_a5df85d0',
                [index + 1, picArr.length],
              ),
              button: true,
              onTap: onTap,
              child: child,
            );
            return LayoutId(id: index, child: child);
          });
        },
      ),
    );
  }
}
