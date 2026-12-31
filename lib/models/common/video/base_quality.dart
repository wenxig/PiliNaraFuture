import 'package:pilinarafuture/i18n/strings.dart';

import 'package:pilinarafuture/models/video/play/format.dart';

part 'audio_quality.dart';
part 'live_quality.dart';
part 'video_quality.dart';

sealed class BaseQuality {
  final int code;
  final String _description;
  final bool _localized;

  String get desc => _localized ? tr(_description) : _description;

  const BaseQuality(this.code, this._description) : _localized = false;
  const BaseQuality.localized(this.code, this._description) : _localized = true;

  BaseQuality.fromId(this.code)
    : _description = code.toString(),
      _localized = false;

  @override
  String toString() => 'code: $code, desc: $desc';

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    if (other is BaseQuality && other.runtimeType == runtimeType) {
      return code == other.code;
    }
    return false;
  }

  @override
  int get hashCode => code.hashCode;
}
