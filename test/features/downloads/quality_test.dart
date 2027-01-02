import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/features/downloads/presentation/quality.dart';
import 'package:pilinarafuture/models/common/video/base_quality.dart';
import 'package:pilinarafuture/state/signals.dart';

void main() {
  testWidgets(
    'audio and video choices stay independent and wrap on a narrow phone',
    (tester) async {
      final video = signal(VideoQuality.high1080);
      final audio = signal(AudioQuality.k192);
      final cache = signal(true);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MediaQuery(
              data: const MediaQueryData(textScaler: TextScaler.linear(1.6)),
              child: SizedBox(
                width: 300,
                child: DownloadQualityBar(
                  video: video,
                  audio: audio,
                  cachePlayback: () => cache.value,
                  toggleCache: cache.invert,
                  trailing: const Icon(Icons.wifi),
                ),
              ),
            ),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
      await tester.tap(find.byIcon(Icons.subtitles_outlined));
      await tester.pump();
      expect(cache.peek(), isFalse);
      expect(find.byIcon(Icons.subtitles_off_outlined), findsOneWidget);
      await tester.tap(find.text(video.peek().desc));
      await tester.pumpAndSettle();
      await tester.tap(find.text(VideoQuality.high720.desc));
      await tester.pumpAndSettle();
      expect(video.peek(), VideoQuality.high720);
      expect(audio.peek(), AudioQuality.k192);
      expect(cache.peek(), isFalse);
      expect(tester.takeException(), isNull);
    },
  );
}
