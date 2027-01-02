sealed class LoadingState<T> {
  const LoadingState();

  factory LoadingState.loading() => const Loading._internal();

  LoadingState<R> mapSuccess<R>(R Function(T value) project) => switch (this) {
    Success(:final response) => Success(project(response)),
    final Failure error => error,
    Loading() => LoadingState<R>.loading(),
  };

  bool get isSuccess => this is Success<T>;

  T get data => switch (this) {
    Success(:final response) => response,
    _ => throw this,
  };

  T? get dataOrNull => switch (this) {
    Success(:final response) => response,
    _ => null,
  };
}

final class Loading extends LoadingState<Never> {
  const Loading._internal();

  @override
  String toString() {
    return 'ApiException: loading';
  }
}

final class Success<T> extends LoadingState<T> {
  final T response;
  const Success(this.response);

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    if (other is Success) {
      return response == other.response;
    }
    return false;
  }

  @override
  int get hashCode => response.hashCode;
}

/// Transport failures are classified before they reach a feature. A protocol
/// error keeps its original business code and localized message.
enum FailureKind {
  business,
  malformed,
  network,
  timeout,
  cancelled,
  unavailable,
}

final class Failure extends LoadingState<Never> implements Exception {
  final int? code;
  final String? errMsg;
  final FailureKind kind;
  const Failure(this.errMsg, {this.code, this.kind = FailureKind.business});

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    if (other is Failure) {
      return errMsg == other.errMsg && code == other.code && kind == other.kind;
    }
    return false;
  }

  @override
  int get hashCode => Object.hash(errMsg, code, kind);

  @override
  String toString() {
    return errMsg ?? code?.toString() ?? '';
  }
}
