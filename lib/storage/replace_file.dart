import 'dart:io';

/// Stage on the destination volume. Readers keep the previous file until the
/// producer finishes, including its validation and flush. Never delete the
/// destination as an error recovery strategy.
Future<T> replaceFile<T>(
  File destination,
  Future<T> Function(File) produce, {
  bool allowFileOnlyAccess = false,
}) async {
  Directory scratch;
  var fileOnly = false;
  try {
    scratch = await destination.parent.createTemp('.replacement-');
  } on FileSystemException {
    // A native save panel may grant sandbox access to the selected file
    // alone. Complete the producer in private storage before copying it out.
    if (!allowFileOnlyAccess) rethrow;
    scratch = await Directory.systemTemp.createTemp('.export-');
    fileOnly = true;
  }
  try {
    final staged = File('${scratch.path}/part');
    final result = await produce(staged);
    if (fileOnly) {
      await staged.copy(destination.path);
    } else {
      await staged.rename(destination.path);
    }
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
