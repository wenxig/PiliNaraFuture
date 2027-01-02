import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/features/chat/application/message.dart';
import 'package:pilinarafuture/features/chat/application/playback.dart';
import 'package:pilinarafuture/models_new/video/video_detail/data.dart';
import 'package:pilinarafuture/models_new/video/video_detail/page.dart';
import 'package:pilinarafuture/pages/ai_chat/controller.dart';
import 'package:pilinarafuture/state/signals.dart';

class _Video implements ChatPlayback {
  final info = signal(VideoDetailData());
  final moves = <(int, int)>[];
  @override
  VideoDetailData get details => info.value;
  @override
  final int aid = 3;
  @override
  final String bvid = 'video';
  @override
  bool active = true;
  @override
  int cid = 55;
  @override
  int durationSeconds = 20;
  @override
  String? subtitleUrl;
  @override
  Future<void> seek(Duration time) async {
    moves.add((cid, time.inSeconds));
  }

  @override
  Future<bool> switchPart(Part part, Duration time) async {
    moves.add((part.cid!, time.inSeconds));
    return true;
  }
}

void main() {
  test(
    'chapter lookup uses explicit numbers, otherwise the original position',
    () {
      final parts = [
        Part(cid: 12, page: 8),
        Part(cid: 13),
        Part(cid: 14, page: 1),
      ];
      final index = ChatParts(parts);
      expect(index.find(1), same(parts.last));
      expect(index.find(2), same(parts[1]));
      expect(index.find(8), same(parts.first));
      expect(index.find(-1), isNull);
      expect(index.find(0), isNull);
      expect(index.find(9), isNull);
      expect(index.maxPage, 8);
      expect(index.current(13), same(parts[1]));
      expect(index.current(101), same(parts.first));
      expect(index.pageOf(parts[1]), 2);
      expect(partDuration(null), isEmpty);
      expect(partDuration(7234), '02:00:34');
      expect(partTitle(parts[1], 2), '第2分P');
      expect(partTitle(parts[1], 2, fallback: 'Part 2'), 'Part 2');
      expect(ChatParts(null).current(3), isNull);
      expect(ChatParts(null).maxPage, 1);
    },
  );

  test('a wrong part, stale playback or out-of-range timestamp cannot move the player', () async {
    final video = _Video();
    final index = ChatParts([
      Part(cid: 55),
      Part(cid: 60, duration: 31),
      Part(page: 3),
    ]);
    expect(await index.jump(video, 15), ChatJump.moved);
    expect(await index.jump(video, 21, page: 1), ChatJump.outsideVideo);
    expect(await index.jump(video, 32, page: 2), ChatJump.outsidePart);
    expect(await index.jump(video, 31, page: 2), ChatJump.changedPart);
    expect(await index.jump(video, 0, page: 3), ChatJump.missingPart);
    expect(await index.jump(video, 0, page: 4), ChatJump.missingPart);
    expect(await index.jump(video, -1), ChatJump.outsideVideo);
    video.active = false;
    expect(await index.jump(video, 10), ChatJump.unavailable);
    expect(video.moves, [(55, 15), (60, 31)]);
  });

  test('catalog replacement, source changes and clearing invalidate only the matching caches', () async {
    final video = _Video();
    final chat = AiChatController(video)..start();
    expect(chat.isMultiPart, isFalse);
    video.info.value = VideoDetailData(pages: [Part(cid: 55), Part(cid: 65)]);
    final first = chat.videoParts;
    expect(chat.videoParts, same(first));
    expect(chat.isMultiPart, isTrue);
    expect(chat.currentPartPage, 1);
    video.cid = 65;
    expect(chat.currentPartPage, 2);
    expect(chat.isCurrentPartLoaded, isFalse);
    chat.loadedParts.add(
      const LoadedPartContext(
        cid: 65,
        page: 2,
        title: 'P2',
        hasSubtitle: true,
        charCount: 34,
      ),
    );
    expect(chat.isCurrentPartLoaded, isTrue);
    expect(chat.totalLoadedChars, 34);
    chat.clearMessages();
    expect(chat.isCurrentPartLoaded, isFalse);
    expect(chat.videoParts, same(first));
    video.info.value = VideoDetailData(
      cid: 55,
      pages: [Part(cid: 55), Part(cid: 65)],
    );
    final initial = chat.videoParts;
    video.info.value = VideoDetailData(
      cid: 55,
      pages: [Part(cid: 55), Part(cid: 77)],
    );
    expect(chat.videoParts, isNot(same(initial)));
    expect(chat.videoParts.last.cid, 77);
    video.info.value.pages = [Part(cid: 66)];
    video.info.notifyMutation();
    expect(chat.isMultiPart, isFalse);
    chat.dispose();
    expect(await chat.jump(5), ChatJump.unavailable);
    expect(video.moves, isEmpty);
  });
}
