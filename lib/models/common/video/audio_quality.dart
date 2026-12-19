part of 'base_quality.dart';

class AudioQuality extends BaseQuality {
  /// 音质优先级，数值越大音质越高。未知音质为 0。
  final int rank;

  const AudioQuality(int code, String desc, {this.rank = 0})
    : super(code, desc);
  const AudioQuality._localized(int code, String descKey, {this.rank = 0})
    : super.localized(code, descKey);

  static const AudioQuality hiRes = ._localized(
    30251,
    'models.audioQuality.hiRes.description',
    rank: 60,
  );
  static const AudioQuality dolby_30255 = ._localized(
    30255,
    'models.audioQuality.dolby_30255.description',
    rank: 50,
  );
  static const AudioQuality dolby_30250 = ._localized(
    30250,
    'models.audioQuality.dolby_30250.description',
    rank: 50,
  );
  static const AudioQuality k192 = ._localized(
    30280,
    'models.audioQuality.k192.description',
    rank: 40,
  );
  static const AudioQuality k132 = ._localized(
    30232,
    'models.audioQuality.k132.description',
    rank: 30,
  );
  static const AudioQuality k64 = ._localized(
    30216,
    'models.audioQuality.k64.description',
    rank: 20,
  );

  static const List<AudioQuality> values = [
    hiRes,
    dolby_30255,
    dolby_30250,
    k192,
    k132,
    k64,
  ];

  static final _codeMap = {for (final i in values) i.code: i};

  AudioQuality.fromId(super.code) : rank = 0, super.fromId();

  factory AudioQuality.fromCode(int code) => _codeMap[code] ?? .fromId(code);
}
