import 'package:pilinarafuture/features/player/data/cdn_probe.dart';
import 'package:pilinarafuture/i18n/strings.dart';

String describeProbe(ProbeResult result) => switch (result) {
  Throughput(:final megabytesPerSecond) =>
    '${megabytesPerSecond.toStringAsPrecision(3)}MB/s',
  ProbeIssue.timeout => tr('cdn.timeout'),
  ProbeIssue.noSample => tr(
    'pages.setting.widgets.cdn_select_dialog.error_4343c826',
  ),
  ProbeIssue.rejected => tr(
    'pages.setting.widgets.cdn_select_dialog.describeerror_8430aeb1',
  ),
  ProbeIssue.failed || ProbeIssue.cancelled => tr('cdn.failed'),
};
