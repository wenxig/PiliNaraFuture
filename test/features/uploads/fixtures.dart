import 'dart:typed_data';

import 'package:pilinarafuture/features/uploads/domain/submission.dart';

VideoSubmission sample({
  String name = 'private video.mp4',
  int size = 5,
  Stream<Uint8List> Function()? open,
}) => VideoSubmission(
  file: (
    name: name,
    length: () async => size,
    open:
        open ??
        () => Stream.fromIterable([
          Uint8List.fromList([1, 2]),
          Uint8List.fromList([3, 4, 5]),
        ]),
  ),
  title: 'private title',
  tid: 21,
  desc: 'private description',
  tag: 'private tag',
  copyright: 1,
);
