import 'package:pilinarafuture/router/route_contract.dart';
import 'package:pilinarafuture/router/route_id.dart';
import 'package:pilinarafuture/router/route_input.dart';

/// Describes an in-memory destination. Private data travels in the page entry,
/// never as a deep link, query parameter or restoration address.
final class SessionRoute<A extends Object, R> {
  const SessionRoute(this.id);
  final RouteId id;

  RouteTarget<R> call(A value) {
    if (!id.sessionOnly) throw ArgumentError.value(id);
    return RouteTarget<R>(RouteInput(id, arguments: value));
  }

  A read(RouteInput input) {
    final value = input.arguments;
    if (input.id != id || !id.sessionOnly || value is! A) {
      // Do not include raw user-provided arguments in diagnostics.
      throw FormatException('Invalid session input for ${id.name}');
    }
    return value;
  }
}
