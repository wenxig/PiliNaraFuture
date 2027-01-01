import 'package:path/path.dart' as path;

import 'package:pilinarafuture/domain/media_files.dart';

class Subtitle implements Comparable<Subtitle> {
  int? id;
  late String lan;
  String? lanDoc;
  String? subtitleUrl;
  int? type;
  bool isAi = false;

  String toPath(String entryDirPath) => path.join(
    entryDirPath,
    MediaFiles.subtitleDir,
    '$id${MediaFiles.subtitleExt}',
  );

  LocalSubtitle toLocal(String entryDirPath) => LocalSubtitle(
    id: id,
    lan: lan,
    lanDoc: lanDoc,
    type: type,
    isAi: isAi,
    entryDirPath: entryDirPath,
  );

  Subtitle({
    required this.id,
    required this.lan,
    this.lanDoc,
    this.subtitleUrl,
    this.type,
    this.isAi = false,
  });

  Subtitle.fromJson(Map<String, dynamic> json) {
    id = json["id"] as int?;
    lan = json["lan"] as String;
    type = json["type"] as int?;
    isAi = type == 1;
    lanDoc = '${json["lan_doc"]}${isAi ? '（AI）' : ''}';
    subtitleUrl = json["subtitle_url"] as String?;
  }

  @override
  int compareTo(Subtitle other) {
    final thisHasZh = lan.contains('zh');
    final otherHasZh = other.lan.contains('zh');
    if (thisHasZh != otherHasZh) return thisHasZh ? -1 : 1;
    if (isAi != other.isAi) return isAi ? 1 : -1;
    return 0;
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'lan': lan,
    'type': ?type,
    'lan_doc': ?lanDoc,
  };
}

class LocalSubtitle extends Subtitle {
  late final String path;

  LocalSubtitle({
    required super.id,
    required super.lan,
    required super.lanDoc,
    required super.type,
    required super.isAi,
    required String entryDirPath,
  }) {
    path = toPath(entryDirPath);
  }

  LocalSubtitle._fromLocal(Map<String, dynamic> json, String entryDirPath)
    : super(id: json["id"] as int?, lan: json["lan"] as String) {
    type = json["type"] as int?;
    isAi = type == 1;
    lanDoc = json["lan_doc"] as String?;
    path = toPath(entryDirPath);
  }

  static List<LocalSubtitle>? fromCache(
    dynamic subtitles,
    String entryDirPath,
  ) {
    if (subtitles == null) return null;
    try {
      return (subtitles as List?)
          ?.map(
            (e) => LocalSubtitle._fromLocal(
              e as Map<String, dynamic>,
              entryDirPath,
            ),
          )
          .toList()
        ?..sort();
    } catch (_) {}
    return null;
  }
}
