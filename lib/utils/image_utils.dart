import 'package:pilinarafuture/i18n/strings.dart';

import 'dart:async' show FutureOr;
import 'dart:io' show File;
import 'dart:convert' show base64Encode;
import 'dart:math' as math;
import 'dart:typed_data' show Uint8List;
import 'dart:ui' as ui;

import 'package:pilinarafuture/common/constants.dart';
import 'package:pilinarafuture/http/client.dart';
import 'package:pilinarafuture/utils/cache_manager.dart';
import 'package:pilinarafuture/utils/device_utils.dart';
import 'package:pilinarafuture/utils/extension/file_ext.dart';
import 'package:pilinarafuture/utils/extension/string_ext.dart';
import 'package:pilinarafuture/utils/global_data.dart';
import 'package:pilinarafuture/utils/path_utils.dart';
import 'package:pilinarafuture/utils/permission_handler.dart';
import 'package:pilinarafuture/utils/platform_utils.dart';
import 'package:pilinarafuture/utils/share_utils.dart';
import 'package:pilinarafuture/utils/storage_pref.dart';
import 'package:pilinarafuture/utils/utils.dart';
import 'package:clipboard/clipboard.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:live_photo_maker/live_photo_maker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nativeapi/nativeapi.dart' as nativeapi show Clipboard, Image;
import 'package:path/path.dart' as path;
import 'package:saver_gallery/saver_gallery.dart';
import 'package:share_plus/share_plus.dart';

abstract final class ImageUtils {
  static bool silentDownImg = Pref.silentDownImg;
  static final _albumPath = PlatformUtils.isAndroid
      ? 'Pictures/${Constants.appName}'
      : Constants.appName;

  // 图片分享
  static Future<void> onShareImg(String url) async {
    try {
      SmartDialog.showLoading();
      final res = await CacheManager.manager.getSingleFile(url.http2https);
      SmartDialog.dismiss();
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(res.path)],
          sharePositionOrigin: await ShareUtils.sharePositionOrigin,
        ),
      );
    } catch (e) {
      SmartDialog.showToast(e.toString());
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
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) {
        throw StateError('图片转码 PNG 失败');
      }
      return byteData.buffer.asUint8List(
        byteData.offsetInBytes,
        byteData.lengthInBytes,
      );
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
    File? tempFile;
    try {
      SmartDialog.showLoading(msg: '正在复制');
      final downloadUrl = resolveClipboardUrl(url);
      final cachedFile = (await CacheManager.manager.getFileFromCache(
        downloadUrl,
      ))?.file;
      final Uint8List rawBytes;
      if (cachedFile != null) {
        rawBytes = await cachedFile.readAsBytes();
      } else {
        final name = Utils.getFileName(downloadUrl);
        final filePath = '$tmpDirPath/$name';
        tempFile = File(filePath);
        final res = await biliHttp.downloadFile(downloadUrl, filePath);
        if (res.statusCode != 200) throw '${res.statusCode}';
        rawBytes = await tempFile.readAsBytes();
      }
      final pngBytes = await transcodeToPng(rawBytes);
      if (PlatformUtils.isLinux) {
        _writeImageLinux(pngBytes);
      } else {
        await FlutterClipboard.copyImage(pngBytes);
      }
      SmartDialog.dismiss(status: SmartStatus.loading);
      SmartDialog.showToast(tr('utils.image_utils.showtoast_8f6f8d97'));
    } catch (e) {
      SmartDialog.dismiss(status: SmartStatus.loading);
      SmartDialog.showToast(tr('utils.image_utils.showtoast_9878a9c6', [e]));
    } finally {
      tempFile?.tryDel();
    }
  }

  // 获取存储权限
  static Future<bool> requestPer() async {
    final status = PlatformUtils.isAndroid
        ? await Permission.storage.request()
        : await Permission.photos.request();
    if (status == PermissionStatus.denied ||
        status == PermissionStatus.permanentlyDenied) {
      SmartDialog.show(
        builder: (context) => AlertDialog(
          title: Text(tr('utils.image_utils.text_f56c6c82')),
          content: Text(tr('utils.image_utils.text_b810a84d')),
          actions: [
            TextButton(
              onPressed: () {
                SmartDialog.dismiss();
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
    try {
      if (PlatformUtils.isMobile && !await checkPermissionDependOnSdkInt()) {
        return false;
      }
      if (!silentDownImg) SmartDialog.showLoading(msg: '正在下载');

      String videoName = "video_${Utils.getFileName(liveUrl)}";
      String videoPath = '$tmpDirPath/$videoName';

      final res = await biliHttp.downloadFile(liveUrl.http2https, videoPath);
      if (res.statusCode != 200) throw '${res.statusCode}';

      if (PlatformUtils.isIOS) {
        final imageFile = await CacheManager.manager.getSingleFile(
          url.http2https,
        );
        if (!silentDownImg) SmartDialog.showLoading(msg: '正在保存');
        bool success = await LivePhotoMaker.create(
          coverImage: imageFile.path,
          imagePath: null,
          voicePath: videoPath,
          width: width,
          height: height,
        ).whenComplete(File(videoPath).tryDel);
        if (success) {
          SmartDialog.showToast(tr('utils.image_utils.showtoast_653fc33f'));
        } else {
          SmartDialog.showToast(tr('utils.image_utils.showtoast_6309a3bb'));
          return false;
        }
      } else {
        if (!silentDownImg) SmartDialog.showLoading(msg: '正在保存');
        await saveFileImg(
          filePath: videoPath,
          fileName: videoName,
          needToast: true,
        );
      }
      return true;
    } catch (err) {
      SmartDialog.showToast(err.toString());
      return false;
    } finally {
      if (!silentDownImg) SmartDialog.dismiss(status: SmartStatus.loading);
    }
  }

  static Future<bool> downloadImg(List<String> imgList) async {
    if (PlatformUtils.isMobile && !await checkPermissionDependOnSdkInt()) {
      return false;
    }
    if (!silentDownImg) {
      SmartDialog.showLoading(msg: '正在下载原图');
    }
    final futures = imgList.map((url) async {
      final name = Utils.getFileName(url);
      final file = await CacheManager.manager.getSingleFile(url.http2https);
      return (file, name);
    });
    final List<(File, String)> result;
    try {
      try {
        result = await Future.wait(
          futures,
          eagerError: true,
          cleanUp: (successValue) => successValue.$1.tryDel(),
        );
      } catch (e) {
        SmartDialog.showToast(tr('utils.image_utils.showtoast_6309a3bb'));
        return false;
      }
      if (PlatformUtils.isMobile) {
        final saveList = <SaveFileData>[];
        for (final i in result) {
          saveList.add(
            SaveFileData(
              filePath: i.$1.path,
              fileName: i.$2,
              albumPath: _albumPath,
            ),
          );
        }
        await SaverGallery.saveFiles(saveList, skipIfExists: false);
      } else {
        final dst = (await FilePicker.pickDirectory())?.toFilePath();
        if (dst == null) {
          SmartDialog.showToast(tr('utils.image_utils.showtoast_fa316ddb'));
          return false;
        }
        await Future.wait([
          for (final (src, name) in result)
            src.moveOrCopy(path.join(dst, name)),
        ]);
      }
      SmartDialog.showToast(tr('utils.image_utils.showtoast_653fc33f'));
      return true;
    } finally {
      if (!silentDownImg) SmartDialog.dismiss(status: .loading);
    }
  }

  static final _suffixRegex = RegExp(
    r'\.(jpg|jpeg|png|webp|gif|avif)$',
    caseSensitive: false,
  );
  static String safeThumbnailUrl(String? src) {
    if (src != null && _suffixRegex.hasMatch(src)) {
      return thumbnailUrl(src);
    }
    return src.http2https;
  }

  static final _thumbRegex = RegExp(
    r'(@(\d+[a-z]_?)*)(\..*)?$',
    caseSensitive: false,
  );
  static String thumbnailUrl(String? src, [int maxQuality = 1]) {
    if (src != null && maxQuality != 100) {
      maxQuality = math.max(maxQuality, GlobalData().imgQuality);
      bool hasMatch = false;
      src = src.splitMapJoin(
        _thumbRegex,
        onMatch: (match) {
          hasMatch = true;
          String suffix = match.group(3) ?? '.webp';
          return '${match.group(1)}_${maxQuality}q$suffix';
        },
        onNonMatch: (String str) {
          return str;
        },
      );
      if (!hasMatch) {
        src += '@${maxQuality}q.webp';
      }
    }
    return src.http2https;
  }

  static Future<Uint8List?> uiImageToPngBytes(
    ui.Image? image, {
    bool dispose = false,
  }) async {
    if (image == null) {
      return null;
    }
    try {
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      return byteData?.buffer.asUint8List();
    } finally {
      if (dispose) {
        image.dispose();
      }
    }
  }

  static Future<SaveResult?> saveByteImg({
    required Uint8List bytes,
    required String fileName,
    String ext = 'png',
    bool showLoading = true,
  }) async {
    SaveResult? res;
    fileName += '.$ext';
    if (PlatformUtils.isMobile) {
      if (showLoading) SmartDialog.showLoading(msg: '正在保存');
      res = await SaverGallery.saveImage(
        bytes,
        fileName: fileName,
        albumPath: _albumPath,
        skipIfExists: false,
      );
      SmartDialog.dismiss();
      if (res.isSuccess) {
        SmartDialog.showToast(tr('utils.image_utils.showtoast_653fc33f'));
      } else {
        SmartDialog.showToast(
          tr('utils.image_utils.showtoast_720be8b8', [res.errorMessage]),
        );
      }
    } else {
      SmartDialog.dismiss();
      final savePath = await FilePicker.saveFile(
        fileName: fileName,
        bytes: Uint8List(0),
      );
      if (savePath == null) {
        SmartDialog.showToast(tr('utils.image_utils.showtoast_fa316ddb'));
        return null;
      }
      await File.fromUri(savePath).writeAsBytes(bytes);
      SmartDialog.showToast(tr('utils.image_utils.showtoast_653fc33f'));
      res = SaveResult(true, null);
    }
    return res;
  }

  static Future<void> saveFileImg({
    required String filePath,
    required String fileName,
    bool needToast = false,
  }) async {
    final file = File(filePath);
    if (!file.existsSync()) {
      SmartDialog.showToast(tr('utils.image_utils.showtoast_3703e478'));
      return;
    }
    SaveResult? res;
    if (PlatformUtils.isMobile) {
      res = await SaverGallery.saveFile(
        filePath: filePath,
        fileName: fileName,
        albumPath: _albumPath,
        skipIfExists: false,
      );
    } else {
      final savePath = await FilePicker.saveFile(
        fileName: fileName,
        bytes: Uint8List(0),
      );
      if (savePath == null) {
        SmartDialog.showToast(tr('utils.image_utils.showtoast_fa316ddb'));
        return;
      }
      await file.copy(savePath.toFilePath());
      res = SaveResult(true, null);
    }
    if (needToast) {
      if (res.isSuccess) {
        SmartDialog.showToast(tr('utils.image_utils.showtoast_653fc33f'));
      } else {
        SmartDialog.showToast(
          tr('utils.image_utils.showtoast_720be8b8', [res.errorMessage]),
        );
      }
    }
  }
}
