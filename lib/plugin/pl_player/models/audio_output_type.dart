import 'package:pilinarafuture/domain/enum_with_label.dart';
import 'package:pilinarafuture/i18n/strings.dart';

enum AudioOutput implements EnumWithLabel {
  opensles('player.audioOutput.opensles'),
  aaudio('player.audioOutput.aaudio'),
  audiotrack('player.audioOutput.audiotrack');

  static final defaultValue = values.map((e) => e.name).join(',');

  @override
  String get label => tr(_labelKey);
  final String _labelKey;
  const AudioOutput(this._labelKey);
}
