import 'dart:async' show FutureOr;
import 'dart:convert' show base64Encode;
import 'dart:io' show Directory, File;
import 'dart:typed_data' show Uint8List;
import 'dart:ui' as ui;

import 'package:clipboard/clipboard.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:live_photo_maker/live_photo_maker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nativeapi/nativeapi.dart' as nativeapi show Clipboard, Image;
import 'package:path/path.dart' as path;
import 'package:saver_gallery/saver_gallery.dart';
import 'package:share_plus/share_plus.dart';

import 'package:pilinarafuture/common/constants.dart';
import 'package:pilinarafuture/design/png.dart';
import 'package:pilinarafuture/features/sharing/data/images.dart';
import 'package:pilinarafuture/features/sharing/domain/file_names.dart';
import 'package:pilinarafuture/http/client.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/observability/performance.dart';
import 'package:pilinarafuture/platform/environment.dart';
import 'package:pilinarafuture/platform/file_export.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/utils/cache_manager.dart';
import 'package:pilinarafuture/utils/device_utils.dart';
import 'package:pilinarafuture/utils/extension/file_ext.dart';
import 'package:pilinarafuture/utils/extension/string_ext.dart';
import 'package:pilinarafuture/utils/path_utils.dart';
import 'package:pilinarafuture/utils/permission_handler.dart';
import 'package:pilinarafuture/utils/share_utils.dart';

abstract final class ImageUtils {
  static Future<File> _load(String url) =>
      CacheManager.manager.getSingleFile(url.http2https);
  static const _images = ImageExports(_load);
  static bool get _progress => !prefs.read(K.silentDownImg);
  static final _albumPath = PlatformUtils.isAndroid
      ? 'Pictures/${Constants.appName}'
      : Constants.appName;

  // 图片分享
  static Future<void> onShareImg(String url) async {
    try {
      SmartDialog.showLoading<void>();
      final XFile image;
      try {
        final file = await _load(url);
        final name = ExportNames.fromUrl(url);
        image = fileExports.browserDownload
            ? XFile.fromData(
                await file.readAsBytes(),
                name: name,
                mimeType: ImageExports.mime(name),
              )
            : XFile(file.path);
      } finally {
        SmartDialog.dismiss<void>(status: SmartStatus.loading);
      }
      await SharePlus.instance.share(
        ShareParams(
          files: [image],
          sharePositionOrigin: await ShareUtils.sharePositionOrigin,
        ),
      );
    } catch (_) {
      SmartDialog.showToast(tr('images.shareFailed'));
    }
  }

  static bool isPngBytes(Uint8List bytes) =>
      bytes.length >= 8 &&
      bytes[0] == 0x89 &&
      bytes[1] == 0x50 &&
      bytes[2] == 0x4E &&
      bytes[3] == 0x47 &&
      bytes[4] == 0x0D &&
      bytes[5] == 0x0A &&
      bytes[6] == 0x1A &&
      bytes[7] == 0x0A;

  /// B 站图床的 AVIF 链接直接改写为请求 PNG，避免 Linux 引擎无 AVIF 解码器
  @visibleForTesting
  static String resolveClipboardUrl(String url) {
    final normalized = url.http2https;
    final uri = Uri.tryParse(normalized);
    if (uri == null) return normalized;
    final host = uri.host.toLowerCase();
    final isBiliHost =
        host == 'hdslb.com' ||
        host.endsWith('.hdslb.com') ||
        host == 'biliimg.com' ||
        host.endsWith('.biliimg.com');
    final uriPath = uri.path;
    if (!isBiliHost || !uriPath.toLowerCase().endsWith('.avif')) {
      return normalized;
    }
    final atIdx = uriPath.lastIndexOf('@');
    final newPath = atIdx > uriPath.lastIndexOf('/')
        ? '${uriPath.substring(0, uriPath.length - 5)}.png'
        : '$uriPath@.png';
    return uri.replace(path: newPath).toString();
  }

  /// 将图片字节规范化为 PNG；已是 PNG 则直接返回
  @visibleForTesting
  static Future<Uint8List> transcodeToPng(Uint8List bytes) async {
    if (bytes.isEmpty) {
      throw StateError('图片数据为空');
    }
    if (isPngBytes(bytes)) {
      return bytes;
    }
    ui.Codec? codec;
    ui.Image? image;
    try {
      codec = await ui.instantiateImageCodec(bytes);
      final frame = await codec.getNextFrame();
      image = frame.image;
      final png = await encodePng(image);
      if (png == null) throw StateError('图片转码 PNG 失败');
      return png;
    } finally {
      image?.dispose();
      codec?.dispose();
    }
  }

  static void _writeImageLinux(Uint8List pngBytes) {
    if (!nativeapi.Clipboard.instance.isSupported()) {
      throw StateError('当前环境不支持系统剪贴板');
    }
    final nativeImage = nativeapi.Image.fromBase64(base64Encode(pngBytes));
    if (nativeImage == null) {
      throw StateError('无法解析图片数据');
    }
    try {
      if (!nativeapi.Clipboard.instance.writeImage(nativeImage)) {
        throw StateError('写入系统剪贴板失败');
      }
    } finally {
      nativeImage.dispose();
    }
  }

  // 复制图片到剪贴板
  static Future<void> copyImg(String url) async {
    SmartDialog.showLoading<void>(msg: tr('images.copying'));
    try {
      final original = await _load(resolveClipboardUrl(url));
      final png = await transcodeToPng(await original.readAsBytes());
      if (PlatformUtils.isLinux) {
        _writeImageLinux(png);
      } else {
        await FlutterClipboard.copyImage(png);
      }
      SmartDialog.showToast(tr('utils.image_utils.showtoast_8f6f8d97'));
    } catch (_) {
      SmartDialog.showToast(tr('images.copyFailed'));
    } finally {
      SmartDialog.dismiss<void>(status: SmartStatus.loading);
    }
  }

  // 获取存储权限
  static Future<bool> requestPer() async {
    final status = PlatformUtils.isAndroid
        ? await Permission.storage.request()
        : await Permission.photos.request();
    if (status == PermissionStatus.denied ||
        status == PermissionStatus.permanentlyDenied) {
      SmartDialog.show<void>(
        builder: (context) => AlertDialog(
          title: Text(tr('utils.image_utils.text_f56c6c82')),
          content: Text(tr('utils.image_utils.text_b810a84d')),
          actions: [
            TextButton(
              onPressed: () {
                SmartDialog.dismiss<void>();
                openAppSettings();
              },
              child: Text(tr('utils.image_utils.text_254f4dad')),
            ),
          ],
        ),
      );
      return false;
    } else {
      return true;
    }
  }

  static FutureOr<bool> checkPermissionDependOnSdkInt() {
    if (PlatformUtils.isAndroid) {
      if (DeviceUtils.sdkInt < 29) {
        return requestPer();
      } else {
        return true;
      }
    }
    return requestPer();
  }

  static Future<bool> downloadLivePhoto({
    required String url,
    required String liveUrl,
    required int width,
    required int height,
  }) async {
    final progress = _progress;
    Directory? workspace;
    var loading = false;
    try {
      if (PlatformUtils.isMobile && !await checkPermissionDependOnSdkInt()) {
        return false;
      }
      if (progress) {
        SmartDialog.showLoading<void>(msg: tr('images.downloading'));
        loading = true;
      }
      final name =
          'video_${ExportNames.fromUrl(liveUrl, fallback: 'live.mp4')}';
      if (fileExports.browserDownload) {
        final file = await _load(liveUrl);
        return _announce(
          await fileExports.bytes(
            name,
            await file.readAsBytes(),
            mimeType: ImageExports.mime(name),
          ),
        );
      }
      workspace = await Directory(tmpDirPath).createTemp('live-photo-');
      final videoPath = path.join(workspace.path, name);
      final result = await biliHttp.downloadFile(liveUrl.http2https, videoPath);
      if (result.statusCode != 200) throw StateError('Video not available');
      if (progress) SmartDialog.showLoading<void>(msg: tr('images.saving'));
      if (PlatformUtils.isIOS) {
        final imageFile = await _load(url);
        final ok = await LivePhotoMaker.create(
          coverImage: imageFile.path,
          imagePath: null,
          voicePath: videoPath,
          width: width,
          height: height,
        );
        return _announce(ok);
      }
      return await saveFileImg(filePath: videoPath, fileName: name);
    } catch (_) {
      return _announce(false);
    } finally {
      if (loading) SmartDialog.dismiss<void>(status: SmartStatus.loading);
      await workspace?.tryDel(recursive: true);
    }
  }

  static Future<bool> downloadImg(List<String> imgList) async {
    if (imgList.isEmpty) return _announce(false);
    final urls = List<String>.of(imgList, growable: false);
    var loading = false;
    try {
      if (PlatformUtils.isMobile && !await checkPermissionDependOnSdkInt()) {
        return false;
      }
      Directory? destination;
      if (PlatformUtils.isDesktop) {
        final folder = await FilePicker.pickDirectory();
        if (folder == null) return _canceled();
        destination = Directory(folder.toFilePath());
      }
      if (_progress) {
        SmartDialog.showLoading<void>(msg: tr('images.originals'));
        loading = true;
      }
      final result = await appPerformance.measure<ImageReceipt>(
        Operation.imageExport,
        () {
          if (destination != null) return _images.directory(urls, destination);
          if (fileExports.browserDownload) {
            return _images.browser(
              urls,
              (name, bytes, mime) =>
                  fileExports.bytes(name, bytes, mimeType: mime),
            );
          }
          return _images.gallery(urls, (images) async {
            final reply = await SaverGallery.saveFiles([
              for (final item in images)
                SaveFileData(
                  filePath: item.file.path,
                  fileName: item.name,
                  albumPath: _albumPath,
                ),
            ], skipIfExists: false);
            return reply.isSuccess ? images.length : reply.savedUris.length;
          });
        },
        classify: (receipt) => receipt.outcome,
      );
      if (!result.complete && result.delivered > 0) {
        SmartDialog.showToast(
          tr(
            fileExports.browserDownload
                ? 'images.browserPartial'
                : 'images.partial',
            [result.delivered, result.requested],
          ),
        );
        return false;
      }
      return _announce(result.complete);
    } catch (_) {
      return _announce(false);
    } finally {
      if (loading) SmartDialog.dismiss<void>(status: SmartStatus.loading);
    }
  }

  static bool _announce(bool success) {
    SmartDialog.showToast(
      tr(
        !success
            ? 'utils.image_utils.showtoast_6309a3bb'
            : fileExports.browserDownload
            ? 'files.browser'
            : 'utils.image_utils.showtoast_653fc33f',
      ),
    );
    return success;
  }

  static bool _canceled() {
    SmartDialog.showToast(tr('utils.image_utils.showtoast_fa316ddb'));
    return false;
  }

  static Future<bool> saveByteImg({
    required Uint8List bytes,
    required String fileName,
    String ext = 'png',
    bool showLoading = true,
  }) {
    final name = '$fileName.$ext';
    return _save(
      showLoading: showLoading && PlatformUtils.isMobile,
      gallery: () => SaverGallery.saveImage(
        bytes,
        fileName: name,
        albumPath: _albumPath,
        skipIfExists: false,
      ),
      export: () => fileExports.bytes(
        name,
        bytes,
        mimeType: ImageExports.mime(name),
      ),
    );
  }

  static Future<bool> saveFileImg({
    required String filePath,
    required String fileName,
  }) async {
    final file = File(filePath);
    if (!file.existsSync()) {
      SmartDialog.showToast(tr('utils.image_utils.showtoast_3703e478'));
      return false;
    }
    return _save(
      gallery: () => SaverGallery.saveFile(
        filePath: filePath,
        fileName: fileName,
        albumPath: _albumPath,
        skipIfExists: false,
      ),
      export: () => fileExports.copy(fileName, file),
    );
  }

  static Future<bool> _save({
    required Future<SaveResult> Function() gallery,
    required Future<bool> Function() export,
    bool showLoading = false,
  }) async {
    if (showLoading) SmartDialog.showLoading<void>(msg: tr('images.saving'));
    try {
      if (PlatformUtils.isMobile) {
        return _announce((await gallery()).isSuccess);
      }
      if (!await export()) return _canceled();
      return _announce(true);
    } catch (_) {
      return _announce(false);
    } finally {
      if (showLoading) SmartDialog.dismiss<void>(status: SmartStatus.loading);
    }
  }
}
