import 'package:pilinarafuture/domain/keyword_patterns.dart';
import 'package:pilinarafuture/features/people/data/directory.dart';
import 'package:pilinarafuture/features/replies/domain/review_policy.dart';
import 'package:pilinarafuture/features/replies/domain/rules.dart';
import 'package:pilinarafuture/settings/settings.dart';

final reviewPreferences = ReviewPreferences(prefs, people);

/// Feed prefilter and on-screen reviews use the same local rule snapshot.
final class ReviewPreferences {
  const ReviewPreferences(this._settings, this._people);
  final Settings _settings;
  final PeopleDirectory _people;
  ReviewPolicy get policy =>
      ReviewPolicy.read(_settings.stored(K.aiReplyFilter));
  Future<void> write(ReviewPolicy next) =>
      _settings.write(K.aiReplyFilter.to(next.values));

  // A v1 download cannot be used by the v2 detector. Offer the new bundles once.
  bool get modelsPrompted => _settings.stored(K.reviewModelsV2Prompted) == true;
  Future<void> markModelsPrompted() =>
      _settings.write(K.reviewModelsV2Prompted.to(true));

  ReplyRules rules() => ReplyRules(
    blocked: _people.hiddenReplies,
    whitelist: _people.allowed,
    blacklist: _people.blocked,
    names: KeywordPatterns.compile(_settings.read(K.banWordForReplyUpName)),
    keywords: KeywordPatterns.compile(_settings.read(K.banWordForReply)),
    minLevel: _settings.read(K.replyMinLevel),
    keepOwner: _settings.read(K.keepUpOwnerReply),
    keepPinned: _settings.read(K.keepUpTopReply),
    keepLiked: _settings.read(K.keepUpLikeReply),
    keepReplied: _settings.read(K.keepUpReplyReply),
    blockGoods: _settings.read(K.antiGoodsReply),
    blockOnlyMentions: _settings.read(K.blockAtOnlyReply),
    blockIntro: _settings.read(K.filterIntro),
    mentionLimit: _settings.stored(K.blockReplyAtCount),
  );

  void Function() watch({
    required void Function() rulesChanged,
    required void Function() policyChanged,
  }) => _settings.observe({
    K.aiReplyFilter: policyChanged,
    for (final key in const <PreferenceKey<Object?>>[
      K.banWordForReply,
      K.banWordForReplyUpName,
      K.replyMinLevel,
      K.keepUpOwnerReply,
      K.keepUpTopReply,
      K.keepUpLikeReply,
      K.keepUpReplyReply,
      K.antiGoodsReply,
      K.blockAtOnlyReply,
      K.blockReplyAtCount,
      K.filterIntro,
      K.replyBlockedMids,
      K.whitelistMids,
      K.blackMids,
    ])
      key: rulesChanged,
  });
}
