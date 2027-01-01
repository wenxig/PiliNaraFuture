import 'dart:ui';

import 'package:pilinarafuture/models/common/sponsor_block/segment_type.dart';
import 'package:pilinarafuture/models/common/sponsor_block/skip_type.dart';
import 'package:pilinarafuture/settings/playback.dart';
import 'package:pilinarafuture/settings/segments.dart';
import 'package:pilinarafuture/settings/settings.dart';

/// Playback settings belong to a session. Neither the engine nor the audio
/// page should inherit a presentation mixin to get the same skip policy.
class SegmentPolicy {
  SegmentPolicy(Settings settings)
    : pgcSkipType = settings.pgcSkipType,
      enableSponsorBlock = settings.read(K.enableSponsorBlock),
      blockLimit = settings.read(K.blockLimit) * 1000,
      blockSkipWhenSeekIntoSegment = settings.read(
        K.blockSkipWhenSeekIntoSegment,
      ),
      _rules = settings.segmentRules;

  final SkipType pgcSkipType;
  bool get enablePgcSkip => pgcSkipType != SkipType.disable;
  final bool enableSponsorBlock;
  bool get enableBlock => enableSponsorBlock || enablePgcSkip;
  final List<SegmentRule> _rules;
  final double blockLimit;
  final bool blockSkipWhenSeekIntoSegment;
  SkipType? skipFor(SegmentType type) {
    final policy = _rules[type.index].skip;
    return policy == SkipType.disable ? null : policy;
  }

  Color colorFor(SegmentType segment) => _rules[segment.index].color;
}
