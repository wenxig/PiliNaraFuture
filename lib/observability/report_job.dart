import 'dart:async';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:pilinarafuture/observability/report.dart';

/// Small captures can be read directly. Large captures would otherwise sort
/// thousands of samples while the settings page is building.
bool _large(PerformanceReport report) =>
    report.frames.length + report.spans.length >= 12288;

FutureOr<PerformanceReport> prepareReport(PerformanceReport report) {
  if (!_native || !_large(report)) return report;
  return runReportJob(report, _prepare);
}

PerformanceReport _prepare(PerformanceReport report) => report..summarize();

const _native = bool.fromEnvironment('dart.library.io');

/// Operations must be top-level or static functions. Pass the compact payload
/// to a separate entry point so the isolate never captures the source report.
Future<T> runReportJob<T>(
  PerformanceReport report,
  T Function(PerformanceReport) operation,
) {
  if (!_native) return Future.sync(() => operation(report));
  if (!_large(report)) return _direct(report, operation);
  return _dispatch(_Packet(report), operation);
}

Future<T> _direct<T>(
  PerformanceReport report,
  T Function(PerformanceReport) operation,
) => Isolate.run(() => operation(report), debugName: 'performance-report');

Future<T> _dispatch<T>(
  _Packet packet,
  T Function(PerformanceReport) operation,
) => Isolate.run(
  () => operation(packet.read()),
  debugName: 'performance-report',
);

/// A one-use, in-process transfer, never an export or a storage format.
/// Frame and span objects dominate the cost of copying a large report.
/// The envelope carries only the small, bounded metadata collections.
final class _Packet {
  _Packet(PerformanceReport report)
    : _header = report.withSamples(frames: const [], spans: const []),
      _frameCount = report.frames.length,
      _spanCount = report.spans.length,
      _buffer = _pack(report);

  static const _frameFields = 8, _spanFields = 8;
  final PerformanceReport _header;
  final int _frameCount, _spanCount;
  final TransferableTypedData _buffer;

  static TransferableTypedData _pack(PerformanceReport report) {
    final values = Int64List(
      report.frames.length * _frameFields + report.spans.length * _spanFields,
    );
    final rates = values.buffer.asFloat64List();
    var i = 0;
    for (final frame in report.frames) {
      values[i++] = frame.number;
      values[i++] = frame.scene.index;
      values[i++] = frame.atUs;
      values[i++] = frame.buildUs;
      values[i++] = frame.rasterUs;
      values[i++] = frame.totalUs;
      rates[i++] = frame.hz;
      values[i++] = frame.intervalUs ?? 0;
    }
    for (final span in report.spans) {
      values[i++] = span.id;
      values[i++] = span.parent == null ? 0 : 1;
      values[i++] = span.parent ?? 0;
      values[i++] = span.operation.index;
      values[i++] = span.scene.index;
      values[i++] = span.startUs;
      values[i++] = span.durationUs;
      values[i++] = span.outcome.index;
    }
    assert(i == values.length);
    return TransferableTypedData.fromList([values]);
  }

  PerformanceReport read() {
    final data = _buffer.materialize();
    final values = data.asInt64List();
    final rates = data.asFloat64List();
    final frames = List.generate(_frameCount, (index) {
      final i = index * _frameFields;
      return FrameSample(
        number: values[i],
        scene: Scene.values[values[i + 1]],
        atUs: values[i + 2],
        buildUs: values[i + 3],
        rasterUs: values[i + 4],
        totalUs: values[i + 5],
        hz: rates[i + 6],
        intervalUs: values[i + 7] == 0 ? null : values[i + 7],
      );
    }, growable: false);
    final spans = List.generate(_spanCount, (index) {
      final i = _frameCount * _frameFields + index * _spanFields;
      return (
        id: values[i],
        parent: values[i + 1] == 0 ? null : values[i + 2],
        operation: Operation.values[values[i + 3]],
        scene: Scene.values[values[i + 4]],
        startUs: values[i + 5],
        durationUs: values[i + 6],
        outcome: Outcome.values[values[i + 7]],
      );
    }, growable: false);
    return _header.withSamples(frames: frames, spans: spans);
  }
}
