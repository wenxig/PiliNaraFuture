part of 'base_quality.dart';

final class VideoQuality extends BaseQuality {
  final String _shortDescription;

  String get shortDesc =>
      _localized ? tr(_shortDescription) : _shortDescription;

  const VideoQuality(int code, String desc, this._shortDescription)
    : super(code, desc);
  const VideoQuality._localized(
    int code,
    String descKey,
    this._shortDescription,
  ) : super.localized(code, descKey);

  @override
  String toString() => '${super.toString()}, shortDesc: $shortDesc';

  static const VideoQuality hdrVivid = ._localized(
    129,
    'models.videoQuality.hdrVivid.description',
    'models.videoQuality.hdrVivid.short',
  );
  static const VideoQuality super8k = ._localized(
    127,
    'models.videoQuality.super8k.description',
    'models.videoQuality.super8k.short',
  );
  static const VideoQuality dolbyVision = ._localized(
    126,
    'models.videoQuality.dolbyVision.description',
    'models.videoQuality.dolbyVision.short',
  );
  static const VideoQuality hdr = ._localized(
    125,
    'models.videoQuality.hdr.description',
    'models.videoQuality.hdr.short',
  );
  static const VideoQuality super4K = ._localized(
    120,
    'models.videoQuality.super4K.description',
    'models.videoQuality.super4K.short',
  );
  static const VideoQuality high108060 = ._localized(
    116,
    'models.videoQuality.high108060.description',
    'models.videoQuality.high108060.short',
  );
  static const VideoQuality high1080plus = ._localized(
    112,
    'models.videoQuality.high1080plus.description',
    'models.videoQuality.high1080plus.short',
  );
  static const VideoQuality superResolution = ._localized(
    100,
    'models.videoQuality.superResolution.description',
    'models.videoQuality.superResolution.short',
  );
  static const VideoQuality high1080 = ._localized(
    80,
    'models.videoQuality.high1080.description',
    'models.videoQuality.high1080.short',
  );
  static const VideoQuality high72060 = ._localized(
    74,
    'models.videoQuality.high72060.description',
    'models.videoQuality.high72060.short',
  );
  static const VideoQuality high720 = ._localized(
    64,
    'models.videoQuality.high720.description',
    'models.videoQuality.high720.short',
  );
  static const VideoQuality clear480 = ._localized(
    32,
    'models.videoQuality.clear480.description',
    'models.videoQuality.clear480.short',
  );
  static const VideoQuality fluent360 = ._localized(
    16,
    'models.videoQuality.fluent360.description',
    'models.videoQuality.fluent360.short',
  );
  static const VideoQuality speed240 = ._localized(
    6,
    'models.videoQuality.speed240.description',
    'models.videoQuality.speed240.short',
  );

  static const List<VideoQuality> values = [
    hdrVivid,
    super8k,
    dolbyVision,
    hdr,
    super4K,
    high108060,
    high1080plus,
    superResolution,
    high1080,
    high72060,
    high720,
    clear480,
    fluent360,
    speed240,
  ];

  static final _codeMap = {for (final i in values) i.code: i};

  VideoQuality.fromId(int id, String idStr)
    : _shortDescription = idStr,
      super(id, idStr);

  factory VideoQuality.fromCode(int code) =>
      _codeMap[code] ?? .fromId(code, code.toString());

  static VideoQuality? safeFromCode(int code) => _codeMap[code];

  factory VideoQuality.fromFormat(int code, List<FormatItem>? formats) {
    if (formats != null && formats.isNotEmpty) {
      for (final format in formats) {
        if (format.quality == code) {
          return VideoQuality(
            code,
            format.newDesc ?? format.displayDesc ?? code.toString(),
            format.displayDesc ?? format.newDesc ?? code.toString(),
          );
        }
      }
    }

    return .fromCode(code);
  }
}
