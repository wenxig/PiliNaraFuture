import 'dart:math' show max, min;

import 'package:flutter/foundation.dart' show kDebugMode;

import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models/common/video/base_quality.dart';
import 'package:pilinarafuture/models/video/play/format.dart';
import 'package:pilinarafuture/models_new/sponsor_block/segment_item.dart';
import 'package:pilinarafuture/utils/extension/iterable_ext.dart';

export 'package:pilinarafuture/models/video/play/format.dart';

class PlayUrlModel {
  PlayUrlModel({
    this.from,
    this.result,
    this.message,
    this.quality,
    this.format,
    this.timeLength,
    this.acceptFormat,
    this.acceptDesc,
    this.acceptQuality,
    this.videoCodecid,
    this.seekParam,
    this.seekType,
    this.dash,
    this.supportFormats,
    this._lastPlayTime = 0,
    this.lastPlayCid,
  });

  String? from;
  String? result;
  String? message;
  int? quality;
  String? format;
  int? timeLength;
  String? acceptFormat;
  List<dynamic>? acceptDesc;
  List<int>? acceptQuality;
  int? videoCodecid;
  String? seekParam;
  String? seekType;
  Dash? dash;
  List<Durl>? durl;
  List<FormatItem>? supportFormats;
  Volume? volume;

  late int _lastPlayTime;
  int get lastPlayTime => _lastPlayTime;
  set lastPlayTime(int? value) {
    if (value != null && value > 0) {
      _lastPlayTime = value;
    } else {
      _lastPlayTime = 0;
    }
  }

  int? lastPlayCid;
  String? curLanguage;
  Language? language;
  List<SegmentItemModel>? clipInfoList;

  /// 在 [acceptQuality] 候选集中挑选不超过 [preferredQuality] 的最高画质码。
  ///
  /// [blockedQualities] 命中的画质会先从候选集中剔除；剔除后没有候选时
  /// 退回未剔除的结果，保证播放不中断。
  /// 候选中没有不超过首选的档位时，沿用 `findClosestTarget` 的既有兜底
  /// （取候选集最大值）。
  int _selectFromCandidates(
    List<int> candidates,
    int preferredQuality,
    Set<int> blockedQualities,
  ) {
    if (blockedQualities.isNotEmpty) {
      final allowed = candidates
          .where((e) => !blockedQualities.contains(e))
          .toList();
      if (allowed.isNotEmpty) {
        return allowed.findClosestTarget((e) => e <= preferredQuality, max);
      }
    }
    return candidates.findClosestTarget((e) => e <= preferredQuality, max);
  }

  /// 返回实际上应播放的画质码。
  ///
  /// 首选画质不超过视频最高可用档时，从 [acceptQuality] 中取不超过首选的最高档；
  /// 首选高于最高可用档时取最高可用档，被 [blockedQualities] 屏蔽则退到不超过它的
  /// 最高未屏蔽档。两种情况都先剔除被屏蔽的档位；剔除后无候选时退回本方法原来的结果。
  int findAvailableVideoQuality(
    int preferredQuality, {
    Set<int> blockedQualities = const {},
  }) {
    final curHighestVideoQa = dash!.video!.first.quality.code;
    final qualitys = acceptQuality;
    if (qualitys != null &&
        qualitys.isNotEmpty &&
        preferredQuality <= curHighestVideoQa) {
      return _selectFromCandidates(
        qualitys,
        preferredQuality,
        blockedQualities,
      );
    }
    if (qualitys != null &&
        blockedQualities.isNotEmpty &&
        blockedQualities.contains(curHighestVideoQa)) {
      final allowed = qualitys
          .where((e) => !blockedQualities.contains(e) && e <= curHighestVideoQa)
          .toList();
      if (allowed.isNotEmpty) return allowed.reduce(max);
    }
    return curHighestVideoQa;
  }

  /// 目标画质没有对应视频流时的兜底视频流：第一个未被 [blockedQualities] 屏蔽的
  /// 可用流；全部被屏蔽时退回首个流，与旧版一致，保证有流可播。
  VideoItem fallbackVideo({Set<int> blockedQualities = const {}}) {
    final videos = dash!.video!;
    if (blockedQualities.isNotEmpty) {
      for (final video in videos) {
        if (!blockedQualities.contains(video.id)) return video;
      }
    }
    return videos.first;
  }

  @pragma('vm:notify-debugger-on-exception')
  int get missingVideoQualityBelowHighest {
    int best = -1;
    try {
      final video = dash!.video!;
      final available = video.availableVideoQualities;
      final highest = video.first.id;

      for (final item in supportFormats!) {
        final quality = item.quality;
        if (quality != null &&
            best < quality &&
            quality < highest &&
            !available.contains(quality)) {
          best = quality;
        }
      }
    } catch (_) {}
    return best;
  }

  PlayUrlModel.fromJson(Map<String, dynamic> json) {
    from = json['from'] as String?;
    result = json['result'] as String?;
    message = json['message'] as String?;
    quality = json['quality'] as int?;
    format = json['format'] as String?;
    timeLength = json['timelength'] as int?;
    acceptFormat = json['accept_format'] as String?;
    acceptDesc = json['accept_description'] as List<dynamic>?;
    acceptQuality = (json['accept_quality'] as List?)
        ?.map<int>((e) => e as int)
        .toList();
    videoCodecid = json['video_codecid'] as int?;
    seekParam = json['seek_param'] as String?;
    seekType = json['seek_type'] as String?;
    supportFormats = json.objects('support_formats', FormatItem.fromJson);
    dash = json['dash'] != null
        ? Dash.fromJson(json['dash'] as Map<String, dynamic>, supportFormats)
        : null;
    durl = json.objects('durl', Durl.fromJson);
    volume = json.object('volume', Volume.fromJson);
    lastPlayTime = json['last_play_time'] as int?;
    lastPlayCid = json['last_play_cid'] as int?;
    curLanguage = json['cur_language'] as String?;
    language = json.object('language', Language.fromJson);
    // debug
    // final clipInfoList = [
    //   {
    //     "start": 0,
    //     "end": 150,
    //     "clipType": "CLIP_TYPE_OP",
    //   },
    //   {
    //     "start": timeLength! ~/ 1000 - 150,
    //     "end": timeLength! ~/ 1000,
    //     "clipType": "CLIP_TYPE_ED",
    //   },
    // ];
    try {
      final List<dynamic>? clipInfoList =
          json['clip_info_list'] as List<dynamic>?;
      if (clipInfoList != null && clipInfoList.isNotEmpty) {
        this.clipInfoList = clipInfoList
            .map(
              (e) => SegmentItemModel.fromPgcJson(
                e as Map<String, dynamic>,
                timeLength,
              ),
            )
            .toList();
      }
    } catch (_) {
      if (kDebugMode) rethrow;
    }
  }
}

class Language {
  Language({
    this.support,
    this.items,
  });

  bool? support;
  List<LanguageItem>? items;

  Language.fromJson(Map<String, dynamic> json) {
    support = json['support'] as bool?;
    items = json.objects('items', LanguageItem.fromJson)?..sort(_sort);
  }
}

int _sort(LanguageItem a, LanguageItem b) {
  final aHasZh = a.lang?.contains('zh') ?? false;
  final bHasZh = b.lang?.contains('zh') ?? false;
  if (aHasZh != bHasZh) return aHasZh ? -1 : 1;
  if (a.isAi != b.isAi) return a.isAi ? 1 : -1;
  return 0;
}

class LanguageItem {
  LanguageItem({
    this.lang,
    this.title,
    this.subtitleLang,
  });

  String? lang;
  String? title;
  String? subtitleLang;
  bool isAi = false;

  LanguageItem.fromJson(Map<String, dynamic> json) {
    lang = json['lang'] as String?;
    isAi = json['production_type'] == 2;
    title = '${json['title']}${isAi ? '（AI）' : ''}';
    subtitleLang = json['subtitle_lang'] as String?;
  }
}

class Dash {
  Dash({
    this.duration,
    this.minBufferTime,
    this.video,
    this.audio,
  });

  int? duration;
  double? minBufferTime;
  List<VideoItem>? video;
  List<AudioItem>? audio;

  Dash.fromJson(Map<String, dynamic> json, List<FormatItem>? supportFormats) {
    duration = json['duration'] as int?;
    minBufferTime = json['minBufferTime'] as double?;
    video = (json['video'] as List?)
        ?.map<VideoItem>(
          (e) => VideoItem.fromJson(e as Map<String, dynamic>, supportFormats),
        )
        .toList();
    final audio = [
      if (json['flac']?['audio'] case Map<String, dynamic> flac)
        AudioItem.fromJson(flac),
      if (json['dolby']?['audio'] case List<dynamic> list)
        ...list.map((e) => AudioItem.fromJson(e as Map<String, dynamic>)),
      if (json['audio'] case List<dynamic> list)
        ...list.map((e) => AudioItem.fromJson(e as Map<String, dynamic>)),
    ];
    this.audio = audio.isEmpty ? null : audio;
  }
}

class Durl {
  int? order;
  int? length;
  int? size;
  String? ahead;
  String? vhead;
  String? url;
  List<String>? backupUrl;

  Durl({
    this.order,
    this.length,
    this.size,
    this.ahead,
    this.vhead,
    this.url,
    this.backupUrl,
  });

  factory Durl.fromJson(Map<String, dynamic> json) {
    return Durl(
      order: json['order'] as int?,
      length: json['length'] as int?,
      size: json['size'] as int?,
      ahead: json['ahead'] as String?,
      vhead: json['vhead'] as String?,
      url: json['url'] as String?,
      backupUrl: (json['backup_url'] as List?)?.fromCast<String>(),
    );
  }

  Iterable<String> get playUrls sync* {
    if (url?.isNotEmpty == true) yield url!;
    if (backupUrl?.isNotEmpty == true) yield* backupUrl!;
  }
}

abstract class BaseItem {
  late int id;
  String? baseUrl;
  List<String>? backupUrl;
  int? bandWidth;
  String? mimeType;
  String? codecs;
  int? width;
  int? height;
  String? frameRate;
  String? sar;
  int? startWithSap;
  Map<String, dynamic>? segmentBase;
  int? codecid;

  BaseItem({
    required this.id,
    this.baseUrl,
    this.backupUrl,
    this.bandWidth,
    this.mimeType,
    this.codecs,
    this.width,
    this.height,
    this.frameRate,
    this.sar,
    this.startWithSap,
    this.segmentBase,
    this.codecid,
  });

  BaseItem.fromJson(Map<String, dynamic> json) {
    id = json['id'] as int;
    baseUrl = (json['baseUrl'] ?? json['base_url']) as String?;
    backupUrl = ((json['backupUrl'] ?? json['backup_url']) as List?)
        ?.fromCast<String>();
    bandWidth = (json['bandWidth'] ?? json['bandwidth']) as int?;
    mimeType = json['mime_type'] as String?;
    codecs = json['codecs'] as String?;
    width = json['width'] as int?;
    height = json['height'] as int?;
    frameRate = (json['frameRate'] ?? json['frame_rate']) as String?;
    sar = json['sar'] as String?;
    startWithSap = (json['startWithSap'] ?? json['start_with_sap']) as int?;
    segmentBase =
        (json['segmentBase'] ?? json['segment_base']) as Map<String, dynamic>?;
    codecid = json['codecid'] as int?;
  }

  Iterable<String> get playUrls sync* {
    if (baseUrl?.isNotEmpty == true) yield baseUrl!;
    if (backupUrl?.isNotEmpty == true) yield* backupUrl!;
  }
}

class VideoItem extends BaseItem {
  late VideoQuality quality;

  VideoItem({
    required super.id,
    super.baseUrl,
    super.backupUrl,
    super.bandWidth,
    super.mimeType,
    super.codecs,
    super.width,
    super.height,
    super.frameRate,
    super.sar,
    super.startWithSap,
    super.segmentBase,
    super.codecid,
    required this.quality,
  });

  VideoItem.fromJson(Map<String, dynamic> json, List<FormatItem>? formats)
    : super.fromJson(json) {
    quality = VideoQuality.fromFormat(json['id'] as int, formats);
  }
}

class AudioItem extends BaseItem {
  late String quality;

  AudioItem.fromJson(Map<String, dynamic> json) : super.fromJson(json) {
    quality = AudioQuality.fromCode(json['id'] as int).desc;
  }
}

extension BaseItemExt<T extends BaseItem> on List<T> {
  void merge(List<T>? other) {
    if (other == null) return;
    final keys = {for (final item in this) (item.id, item.codecid)};
    for (final item in other) {
      if (keys.add((item.id, item.codecid))) {
        add(item);
      }
    }
    sort((a, b) => b.id.compareTo(a.id));
  }

  Set<int> get availableVideoQualities => map((i) => i.id).toSet();
}

class Volume {
  Volume({
    required this.measuredI,
    required this.measuredLra,
    required this.measuredTp,
    required this.measuredThreshold,
    required this.targetOffset,
    required this.targetI,
    required this.targetTp,
    // required this.multiSceneArgs,
  });

  final num measuredI;
  final num measuredLra;
  final num measuredTp;
  final num measuredThreshold;
  final num targetOffset;
  final num targetI;
  final num targetTp;

  // final MultiSceneArgs? multiSceneArgs;

  // FFmpeg loudnorm 滤镜的标准有效范围（https://ffmpeg.org/ffmpeg-filters.html#loudnorm）
  static const double minTpValue = -9.0;
  static const double maxTpValue = 0.0;

  factory Volume.fromJson(Map<String, dynamic> json) {
    return Volume(
      measuredI: json["measured_i"] as num? ?? 0,
      measuredLra: json["measured_lra"] as num? ?? 0,
      measuredTp: json["measured_tp"] as num? ?? 0,
      measuredThreshold: json["measured_threshold"] as num? ?? 0,
      targetOffset: json["target_offset"] as num? ?? 0,
      targetI: json["target_i"] as num? ?? 0,
      targetTp: json["target_tp"] as num? ?? 0,
      // multiSceneArgs: json["multi_scene_args"] == null ? null : MultiSceneArgs.fromJson(json["multi_scene_args"]),
    );
  }

  Map<String, dynamic> toJson() => {
    'measured_i': measuredI,
    'measured_lra': measuredLra,
    'measured_tp': measuredTp,
    'measured_threshold': measuredThreshold,
    'target_offset': targetOffset,
    'target_i': targetI,
    'target_tp': targetTp,
  };

  static Volume? fromCache(dynamic json) {
    if (json == null) return null;
    try {
      return .fromJson(json as Map<String, dynamic>);
    } catch (_) {}
    return null;
  }

  String format(Map<String, num> config) {
    final lra = max(config['lra'] ?? 11, measuredLra);
    num i = config['i'] ?? targetI;
    final tp = min(
      config['tp'] ?? targetTp,
      measuredTp,
    ).clamp(minTpValue, maxTpValue);
    final offset = config['offset'] ?? targetOffset;
    num measuredI = this.measuredI;
    if (measuredI > 0) {
      i -= measuredI;
      measuredI = 0;
    }
    num measuredThreshold = this.measuredThreshold;
    if (measuredThreshold > 0) {
      measuredThreshold = 0;
    }

    return 'LRA=$lra:I=$i:TP=$tp:offset=$offset:linear=true:measured_I=$measuredI:measured_LRA=$measuredLra:measured_TP=$measuredTp:measured_thresh=$measuredThreshold';
  }

  bool get isNotEmpty =>
      measuredI != 0 ||
      measuredLra != 0 ||
      measuredTp != 0 ||
      measuredThreshold != 0;
}
