// Portable test inputs. Engine, tool and tests all use this exact allow-list.
import 'dart:io';

import 'package:path/path.dart' as path;

const corpusAssets = 'assets/profile-video/';
const corpusVideo = 'video.mp4';
final _segment = RegExp(r'^segment-\d+\.pb$');

bool isVideoInput(String name) =>
    name == corpusVideo || _segment.hasMatch(name);

List<File> videoInputs(Directory source) {
  final files =
      source
          .listSync(followLinks: false)
          .whereType<File>()
          .where((f) => isVideoInput(path.basename(f.path)))
          .toList()
        ..sort((a, b) => a.path.compareTo(b.path));
  if (files.length < 2 ||
      !files.any((f) => path.basename(f.path) == corpusVideo) ||
      files.any((f) => f.lengthSync() == 0)) {
    throw StateError('Expected video.mp4 and nonempty segment-*.pb');
  }
  return files;
}
