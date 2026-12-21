// ignore_for_file: constant_identifier_names

import 'package:pilinarafuture/i18n/strings.dart';

import 'dart:ui';

import 'package:pilinarafuture/models/common/sponsor_block/action_type.dart';

enum SegmentType {
  sponsor(
    'models.segmentType.sponsor.title',
    'models.segmentType.sponsor.shortTitle',
    'models.segmentType.sponsor.description',
    Color(0xFF00d400),
    [ActionType.skip, ActionType.mute, ActionType.full],
  ),
  selfpromo(
    'models.segmentType.selfpromo.title',
    'models.segmentType.selfpromo.shortTitle',
    'models.segmentType.selfpromo.description',
    Color(0xFFffff00),
    [ActionType.skip, ActionType.mute, ActionType.full],
  ),
  exclusive_access(
    'models.segmentType.exclusive_access.title',
    'models.segmentType.exclusive_access.shortTitle',
    'models.segmentType.exclusive_access.description',
    Color(0xFF008a5c),
    [ActionType.full],
  ),
  interaction(
    'models.segmentType.interaction.title',
    'models.segmentType.interaction.shortTitle',
    'models.segmentType.interaction.description',
    Color(0xFFcc00ff),
    [ActionType.skip, ActionType.mute],
  ),
  poi_highlight(
    'models.segmentType.poi_highlight.title',
    'models.segmentType.poi_highlight.shortTitle',
    'models.segmentType.poi_highlight.description',
    Color(0xFFff1684),
    [ActionType.poi],
  ),
  intro(
    'models.segmentType.intro.title',
    'models.segmentType.intro.shortTitle',
    'models.segmentType.intro.description',
    Color(0xFF00ffff),
    [ActionType.skip, ActionType.mute],
  ),
  outro(
    'models.segmentType.outro.title',
    'models.segmentType.outro.shortTitle',
    'models.segmentType.outro.description',
    Color(0xFF0202ed),
    [ActionType.skip, ActionType.mute],
  ),
  preview(
    'models.segmentType.preview.title',
    'models.segmentType.preview.shortTitle',
    'models.segmentType.preview.description',
    Color(0xFF008fd6),
    [ActionType.skip, ActionType.mute],
  ),
  padding(
    'models.segmentType.padding.title',
    'models.segmentType.padding.shortTitle',
    'models.segmentType.padding.description',
    Color(0xFF222222),
    [ActionType.skip],
  ),
  filler(
    'models.segmentType.filler.title',
    'models.segmentType.filler.shortTitle',
    'models.segmentType.filler.description',
    Color(0xFF7300FF),
    [ActionType.skip, ActionType.mute],
  ),
  music_offtopic(
    'models.segmentType.music_offtopic.title',
    'models.segmentType.music_offtopic.shortTitle',
    'models.segmentType.music_offtopic.description',
    Color(0xFFff9900),
    [ActionType.skip],
  ),
  jumpscare(
    'models.segmentType.jumpscare.title',
    'models.segmentType.jumpscare.shortTitle',
    'models.segmentType.jumpscare.description',
    Color(0xFFe53935),
    [ActionType.mute],
  );

  /// from https://github.com/hanydd/BilibiliSponsorBlock/blob/master/public/_locales/zh_CN/messages.json
  String get title => tr(_titleKey);
  final String _titleKey;
  String get shortTitle => tr(_shortTitleKey);
  final String _shortTitleKey;
  String get description => tr(_descriptionKey);
  final String _descriptionKey;
  final Color color;
  final List<ActionType> toActionType;

  const SegmentType(
    this._titleKey,
    this._shortTitleKey,
    this._descriptionKey,
    this.color,
    this.toActionType,
  );
}

// List<SegmentType> _actionType2SegmentType(ActionType actionType) {
//   return switch (actionType) {
//     ActionType.skip => [
//         SegmentType.sponsor,
//         SegmentType.selfpromo,
//         SegmentType.interaction,
//         SegmentType.intro,
//         SegmentType.outro,
//         SegmentType.preview,
//         SegmentType.filler,
//       ],
//     ActionType.mute => [
//         SegmentType.sponsor,
//         SegmentType.selfpromo,
//         SegmentType.interaction,
//         SegmentType.intro,
//         SegmentType.outro,
//         SegmentType.preview,
//         SegmentType.music_offtopic,
//         SegmentType.filler,
//       ],
//     ActionType.full => [
//         SegmentType.sponsor,
//         SegmentType.selfpromo,
//         SegmentType.exclusive_access,
//       ],
//     ActionType.poi => [
//         SegmentType.poi_highlight,
//       ],
//   };
// }
