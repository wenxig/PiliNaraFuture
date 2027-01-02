import 'package:pilinarafuture/features/accounts/application/profile.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/features/shell/application/badge_counter.dart';
import 'package:pilinarafuture/features/shell/data/badges.dart';
import 'package:pilinarafuture/grpc/dyn.dart';
import 'package:pilinarafuture/models/common/dynamic/dynamic_badge_mode.dart';
import 'package:pilinarafuture/models/common/msg/msg_unread_type.dart';
import 'package:pilinarafuture/settings/navigation.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/state/signals.dart';

final class ShellBadges {
  ShellBadges({
    required this.hasHome,
    required this.hasFeed,
    required this.profile,
  });
  final bool hasHome;
  final bool hasFeed;
  final AccountProfile profile;
  Object? get _owner => profile.isLogin.peek() ? activeAccounts.main : null;

  final _messageMode = signal(prefs.msgBadgeMode);
  final _feedMode = signal(prefs.dynamicBadgeMode);
  DynamicBadgeMode get messageMode => _messageMode.value;
  DynamicBadgeMode get feedMode => _feedMode.value;
  Set<MsgUnReadType> get _types => {
    for (final type in prefs.msgUnReadTypeV2)
      if (type != MsgUnReadType.like || !prefs.read(K.disableLikeMsg)) type,
  };

  late final messages = BadgeCounter(
    owner: () =>
        hasHome &&
            _messageMode.peek() != DynamicBadgeMode.hidden &&
            _types.isNotEmpty
        ? _owner
        : null,
    read: () => unreadMessages(_types),
    interval: () => const Duration(minutes: 5),
  );
  late final feed = BadgeCounter(
    owner: () =>
        hasFeed && _feedMode.peek() != DynamicBadgeMode.hidden ? _owner : null,
    read: DynGrpc.dynRed,
    interval: () => Duration(minutes: prefs.read(K.dynamicPeriod)),
  );

  String? get label => switch (messages.count.value) {
    0 => null,
    > 99 => '99+',
    final n => n.toString(),
  };
  late final EffectCleanup _profile;
  late final void Function() _settings;

  void start({required bool onFeed}) {
    _profile = profile.isLogin.listenChanges((_) {
      messages.clear();
      feed.clear();
      messages.refresh();
      feed.refresh();
    });
    void reloadMessages() {
      _messageMode.value = prefs.msgBadgeMode;
      messages.refresh(force: true);
    }

    _settings = prefs.observe({
      K.msgBadgeMode: reloadMessages,
      K.msgUnReadTypeV2: reloadMessages,
      K.disableLikeMsg: reloadMessages,
      K.dynamicBadgeMode: () {
        _feedMode.value = prefs.dynamicBadgeMode;
        feed.refresh(force: true);
      },
    });
    if (!onFeed) feed.refresh();
    messages.refresh();
  }

  void dispose() {
    _settings();
    _profile();
    feed.close();
    messages.close();
  }
}
