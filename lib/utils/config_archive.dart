import 'dart:async';
import 'dart:convert';
import 'dart:io' show Directory, File;
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:path/path.dart' as path;

import 'package:pilinarafuture/build_config.dart';
import 'package:pilinarafuture/common/constants.dart';
import 'package:pilinarafuture/features/accounts/application/actions.dart';
import 'package:pilinarafuture/features/accounts/data/records.dart';
import 'package:pilinarafuture/features/people/data/directory.dart';
import 'package:pilinarafuture/features/replies/data/archive.dart';
import 'package:pilinarafuture/features/search/data/history.dart';
import 'package:pilinarafuture/platform/file_export.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/storage/local_storage.dart';
import 'package:pilinarafuture/utils/device_utils.dart';
import 'package:pilinarafuture/utils/font_utils.dart';
import 'package:pilinarafuture/utils/parse_int.dart';

class ImportResult {
  const ImportResult({required this.applied, this.message});

  /// 是否已执行（false 表示取消）
  final bool applied;

  /// 附加提示，无则为 null
  final String? message;
}

abstract final class ConfigArchive {
  static const String metaFileName = 'meta.json';
  static const String settingFileName = 'setting.json';
  static const String accountFileName = 'account.json';
  static const String blacklistFileName = 'blacklist.json';
  static const String replyFileName = 'reply.json';
  static const String searchFileName = 'search.json';

  /// 归档内的字体文件名：沿用导入池里的原始文件名
  static const String fontFileName = 'customFont';

  static const String _type = 'data_archive';

  /// 归档格式版本
  static const int _majorVersion = 0x0001;
  static const int _minorVersion = 0x0000;

  /// 解压后总大小上限
  static const int _maxTotalBytes = 64 * 1024 * 1024;

  static Future<bool> save(String name) => fileExports.generate(
    name,
    mimeType: 'application/zip',
    write: (file) async {
      final out = OutputFileStream(file.path);
      try {
        export(out);
      } finally {
        await out.close();
      }
    },
    encode: () async {
      final out = OutputMemoryStream();
      try {
        export(out);
        return out.getBytes();
      } finally {
        out.closeSync();
      }
    },
  );

  static void export(OutputStream stream) {
    final zip = ZipEncoder()
      ..startEncode(stream)
      ..add(ArchiveFile.string(settingFileName, appStorage.exportAllSettings()))
      ..add(ArchiveFile.string(accountFileName, _exportAccount()))
      ..add(ArchiveFile.string(blacklistFileName, _exportBlacklist()));

    final reply = _exportReply();
    if (reply != null) {
      zip.add(ArchiveFile.string(replyFileName, reply));
    }

    if (FontUtils.activeFontFile case final fontFile?) {
      zip.add(
        ArchiveFile.stream(
          '$fontFileName${path.extension(fontFile.path)}',
          InputFileStream(fontFile.path),
        ),
      );
    }

    zip
      ..add(ArchiveFile.string(searchFileName, searchHistory.exportList()))
      ..add(ArchiveFile.string(metaFileName, _buildMeta()))
      ..endEncode();
    return;
  }

  static Future<String?> import(
    Uint8List bytes, {
    required Future<bool> Function(String warning) onWarning,
    Future<void> Function(Map<String, dynamic>)? onSettings,
  }) async {
    if (bytes.length > _maxTotalBytes) {
      throw UnsupportedError('数据包过大');
    }

    final archive = ZipDecoder().decodeBytes(bytes);

    // 校验 meta
    final metaFile = archive.find(metaFileName);
    if (metaFile == null) {
      throw UnsupportedError('不是有效的数据包（缺少 $metaFileName）');
    }
    final meta = jsonDecode(utf8.decode(metaFile.content));
    if (meta is! Map || meta['type'] != _type) {
      throw UnsupportedError('不是有效的数据包');
    }

    // 校验 formatVersion
    final format = _parseFormat(meta['formatVersion']);
    if (format == null) {
      throw UnsupportedError('不是有效的数据包（缺少合法的 formatVersion）');
    }
    if (format.major > _majorVersion) {
      throw UnsupportedError('数据包格式过新（${format.toVersionString()}），请升级应用后再导入');
    }

    final warning = _warningOf(meta);
    if (warning != null && !await onWarning(warning)) {
      return null;
    }

    final sb = StringBuffer();
    var totalBytes = 0;

    Future<void> apply<T>(
      String name,
      FutureOr<void> Function(T) action,
    ) async {
      if (archive.find(name) case final file?) {
        totalBytes += file.size;
        if (totalBytes > _maxTotalBytes) throw UnsupportedError('数据包过大');

        try {
          await action(jsonDecode(utf8.decode(file.content)) as T);
        } catch (e) {
          if (name == settingFileName && onSettings != null) rethrow;
          sb.writeln('$name：$e');
        } finally {
          file.closeSync();
        }
      }
    }

    await apply(settingFileName, onSettings ?? _importSettings);
    await apply(accountFileName, accountActions.importJsonAccount);
    await apply(blacklistFileName, people.restoreBlocked);
    await apply(replyFileName, savedReplies.restore);
    await apply(searchFileName, searchHistory.restore);

    // 字体文件按扩展名存放，先在归档里找带字体后缀的那一项
    final fontEntry = archive.files.cast<ArchiveFile?>().firstWhere(
      (f) =>
          f != null &&
          path.basenameWithoutExtension(f.name) == fontFileName &&
          FontUtils.isSupportedFontFile(f.name),
      orElse: () => null,
    );
    if (fontEntry != null) {
      totalBytes += fontEntry.size;
      if (totalBytes > _maxTotalBytes) throw UnsupportedError('数据包过大');
      try {
        final tmpFile = File(
          path.join(
            Directory.systemTemp.path,
            'pilinarafuture_font_import${path.extension(fontEntry.name)}',
          ),
        );
        await tmpFile.writeAsBytes(fontEntry.content);
        final family = await FontUtils.adoptFontFile(tmpFile.path);
        await tmpFile.delete().catchError((_) => tmpFile);
        if (family != null) {
          await prefs.write(K.appFont.to(family));
        } else {
          sb.writeln('$fontFileName：字体导入失败');
        }
      } catch (e) {
        sb.writeln('$fontFileName：$e');
      } finally {
        fontEntry.closeSync();
      }
    }

    return sb.toString();
  }

  /// 生成合并警告
  static String? _warningOf(Map<Object?, Object?> meta) {
    final warnings = StringBuffer();

    final format = _parseFormat(meta['formatVersion']);
    if (format != null &&
        format.major == _majorVersion &&
        format.minor > _minorVersion) {
      warnings.writeln('此数据包使用更新的归档格式（${format.toVersionString()}），部分数据可能无法识别');
    }

    final sourceApp = meta['appName'];
    if (sourceApp != Constants.appName) {
      warnings.writeln('此数据包来自「$sourceApp」，与当前应用不同，可能不完全兼容');
    }

    final packageCode = safeToInt(meta['versionCode']);
    if (packageCode != null && packageCode > BuildConfig.versionCode) {
      final versionName = meta['versionName'];
      warnings.writeln(
        '此数据包来自更新版本（v$versionName，构建号 $packageCode），'
        '当前应用较旧（v${BuildConfig.versionName}，构建号 ${BuildConfig.versionCode}），'
        '部分数据可能无法正确还原',
      );
    }
    return warnings.isEmpty ? null : warnings.toString();
  }

  /// 解析 [主, 次] 格式版本
  static VersionCode? _parseFormat(Object? value) {
    if (value is int) {
      return VersionCode(value);
    }
    return null;
  }

  static String _exportAccount() => jsonEncode(accountRecords.snapshot());

  static String _exportBlacklist() => jsonEncode(people.blocked.toList());

  static String? _exportReply() => savedReplies.enabled
      ? jsonEncode(savedReplies.read().map((e) => e.toProto3Json()).toList())
      : null;

  static String _buildMeta() => jsonEncode({
    'type': _type,
    'formatVersion': const VersionCode.fromMajorMinor(
      _majorVersion,
      _minorVersion,
    ),
    'appName': Constants.appName,
    'versionCode': BuildConfig.versionCode,
    'versionName': BuildConfig.versionName,
    'commitHash': BuildConfig.commitHash,
    'buildTime': BuildConfig.buildTime,
    'platform': DeviceUtils.platformName,
    'exportTime': DateTime.now().toIso8601String(),
    'files': [
      settingFileName,
      accountFileName,
      blacklistFileName,
      if (savedReplies.enabled) replyFileName,
      searchFileName,
      if (FontUtils.activeFontFile case final fontFile?)
        '$fontFileName${path.extension(fontFile.path)}',
    ],
  });

  static Future<void> _importSettings(Map<String, dynamic> data) =>
      appStorage.importAllJsonSettings(data);
}

extension type VersionCode(int _version) {
  int get major => _version >>> 16;
  int get minor => _version & 0xFFFF;

  const VersionCode.fromMajorMinor(int major, int minor)
    : _version = (major << 16) | minor;

  String toVersionString() => '$major.$minor';
}
