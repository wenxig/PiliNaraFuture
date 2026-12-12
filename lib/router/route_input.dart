import 'package:pilinarafuture/router/route_id.dart';

class RouteInput {
  const RouteInput(
    this.id, {
    this.params = const {},
    this.arguments,
    this.visitId,
  });
  final int? visitId;
  RouteInput forVisit(int number) =>
      RouteInput(id, params: params, arguments: arguments, visitId: number);
  final RouteId id;
  final Map<String, String> params;
  final Object? arguments;

  int positive(String name) {
    final value = int.tryParse(params[name] ?? '');
    if (value == null || value <= 0) throw FormatException('无效参数 $name');
    return value;
  }

  int get roomId {
    final data = arguments;
    return data is Map ? (data['roomId'] ?? data['id']) as int : data as int;
  }

  int get tab {
    final args = arguments;
    return args is Map && args['initIndex'] is int
        ? args['initIndex'] as int
        : 0;
  }
}
