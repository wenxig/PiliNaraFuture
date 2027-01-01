part of 'base_quality.dart';

class LiveQuality extends BaseQuality {
  const LiveQuality(super.code, super.desc);
  const LiveQuality._localized(super.code, super.descKey) : super.localized();

  static const LiveQuality dolby = ._localized(
    30000,
    'models.liveQuality.dolby.description',
  );
  static const LiveQuality origin4K = ._localized(
    25000,
    'models.liveQuality.origin4K.description',
  );
  static const LiveQuality super4K = ._localized(
    20000,
    'models.liveQuality.super4K.description',
  );
  static const LiveQuality super2K = ._localized(
    15000,
    'models.liveQuality.super2K.description',
  );
  static const LiveQuality origin = ._localized(
    10000,
    'models.liveQuality.origin.description',
  );
  static const LiveQuality bluRay = ._localized(
    400,
    'models.liveQuality.bluRay.description',
  );
  static const LiveQuality superHD = ._localized(
    250,
    'models.liveQuality.superHD.description',
  );
  static const LiveQuality smooth = ._localized(
    150,
    'models.liveQuality.smooth.description',
  );
  static const LiveQuality flunt = ._localized(
    80,
    'models.liveQuality.flunt.description',
  );

  static const List<LiveQuality> values = [
    dolby,
    origin4K,
    super4K,
    super2K,
    origin,
    bluRay,
    superHD,
    smooth,
    flunt,
  ];

  static final _codeMap = {for (final i in values) i.code: i};

  LiveQuality.fromId(super.code) : super.fromId();

  factory LiveQuality.fromCode(int code) => _codeMap[code] ?? .fromId(code);

  LiveQuality.fromJson(Map<String, dynamic> json)
    : super(
        json['qn'] as int? ?? -1,
        json['desc'] as String? ?? json['qn'].toString(),
      );

  factory LiveQuality.fromFormat(int code, List<LiveQuality>? liveQn) {
    if (liveQn != null && liveQn.isNotEmpty) {
      for (final qn in liveQn) {
        if (qn.code == code) {
          return qn;
        }
      }
    }

    return .fromCode(code);
  }
}
