import 'dart:io';

/// Stage on the destination volume. Readers keep the previous file until the
/// producer finishes, including its validation and flush. Never delete the
/// destination as an error recovery strategy.
Future<T> replaceFile<T>(
  File destination,
  Future<T> Function(File) produce,
) async {
  final scratch = await destination.parent.createTemp('.replacement-');
  try {
    final staged = File('${scratch.path}/part');
    final result = await produce(staged);
    await staged.rename(destination.path);
    return result;
  } finally {
    await scratch.delete(recursive: true);
  }
}

Future<void> replaceText(File destination, String data) => replaceFile<void>(
  destination,
  (staged) => staged.writeAsString(data, flush: true),
);

Future<void> replaceBytes(File destination, List<int> data) =>
    replaceFile<void>(
      destination,
      (staged) => staged.writeAsBytes(data, flush: true),
    );
