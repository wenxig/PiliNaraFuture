enum PlayerLayoutRegion { header, actions, bottom, left, right }

enum PlayerLayoutControl {
  pin('player.fullscreenControl.pin', PlayerLayoutRegion.header),
  sponsorSubmit(
    'player.fullscreenControl.sponsorSubmit',
    PlayerLayoutRegion.header,
  ),
  sponsorInfo(
    'player.fullscreenControl.sponsorInfo',
    PlayerLayoutRegion.header,
  ),
  pip('player.fullscreenControl.pip', PlayerLayoutRegion.header),
  like('player.fullscreenControl.like', PlayerLayoutRegion.actions),
  coin('player.fullscreenControl.coin', PlayerLayoutRegion.actions),
  favorite('player.fullscreenControl.favorite', PlayerLayoutRegion.actions),
  download('player.fullscreenControl.download', PlayerLayoutRegion.actions),
  share('player.fullscreenControl.share', PlayerLayoutRegion.actions),
  viewPoints('player.fullscreenControl.viewPoints', PlayerLayoutRegion.bottom),
  dmChart('player.fullscreenControl.dmChart', PlayerLayoutRegion.bottom),
  superResolution(
    'player.fullscreenControl.superResolution',
    PlayerLayoutRegion.bottom,
  ),
  episode('player.fullscreenControl.episode', PlayerLayoutRegion.bottom),
  fit('player.fullscreenControl.fit', PlayerLayoutRegion.bottom),
  aiTranslate(
    'player.fullscreenControl.aiTranslate',
    PlayerLayoutRegion.bottom,
  ),
  subtitle('player.fullscreenControl.subtitle', PlayerLayoutRegion.bottom),
  speed('player.fullscreenControl.speed', PlayerLayoutRegion.bottom),
  qa('player.fullscreenControl.qa', PlayerLayoutRegion.bottom),
  lock('player.fullscreenControl.lock', PlayerLayoutRegion.left),
  screenshot('player.fullscreenControl.screenshot', PlayerLayoutRegion.right),
  clock('player.fullscreenControl.clock', null),
  battery('player.fullscreenControl.battery', null),
  online('player.fullscreenControl.online', null),
  dmCount('player.fullscreenControl.dmCount', null);

  const PlayerLayoutControl(this.labelKey, this.region);
  final String labelKey;
  final PlayerLayoutRegion? region;

  bool get isSide => this == lock || this == screenshot;

  bool accepts(PlayerLayoutRegion target) =>
      isSide ? target == .left || target == .right : region == target;

  static PlayerLayoutControl? fromName(Object? name) {
    for (final item in values) {
      if (item.name == name) return item;
    }
    return null;
  }
}

/// Physical fractions of the movable area, independent of pixel density,
/// orientation and text direction.
typedef ControlPosition = ({double x, double y});

/// Free positions supplement the ordinary slots. Returning to the original
/// layout never has to reconstruct the user's chosen order.
final class ControlPlacement {
  const ControlPlacement() : enabled = false, snap = true, positions = const {};

  ControlPlacement._(
    this.enabled,
    this.snap,
    Map<PlayerLayoutControl, ControlPosition> values,
  ) : positions = Map.unmodifiable(values);

  final bool enabled;
  final bool snap;
  final Map<PlayerLayoutControl, ControlPosition> positions;

  factory ControlPlacement.read(Object? json) {
    if (json is! Map) return const ControlPlacement();
    final positions = <PlayerLayoutControl, ControlPosition>{};
    if (json['positions'] case final Map<Object?, Object?> values) {
      for (final entry in values.entries) {
        final item = PlayerLayoutControl.fromName(entry.key);
        if (item == null || item.region == null) continue;
        if (entry.value case [final num x, final num y]
            when x.isFinite && y.isFinite) {
          positions[item] = (
            x: x.toDouble().clamp(0, 1),
            y: y.toDouble().clamp(0, 1),
          );
        }
      }
    }
    return ControlPlacement._(
      json['enabled'] == true,
      json['snap'] != false,
      positions,
    );
  }

  bool get isDefault => !enabled && snap && positions.isEmpty;
  bool floating(PlayerLayoutControl item) =>
      enabled && positions.containsKey(item);

  ControlPlacement configure({bool? enabled, bool? snap}) => ControlPlacement._(
    enabled ?? this.enabled,
    snap ?? this.snap,
    positions,
  );

  ControlPlacement place(PlayerLayoutControl item, ControlPosition? value) {
    if (item.region == null) return this;
    final updated = {...positions};
    if (value == null) {
      updated.remove(item);
    } else {
      if (!value.x.isFinite || !value.y.isFinite) return this;
      updated[item] = (x: value.x.clamp(0, 1), y: value.y.clamp(0, 1));
    }
    return ControlPlacement._(enabled, snap, updated);
  }

  ControlPlacement reset() => ControlPlacement._(enabled, snap, {});

  Map<String, Object> toJson() => {
    'enabled': enabled,
    'snap': snap,
    'positions': {
      for (final MapEntry(:key, :value) in positions.entries)
        key.name: [value.x, value.y],
    },
  };
}

/// Capability checks belong to the current source and platform, not the
/// saved layout. A temporarily unavailable control keeps its slot.

class FullscreenLayout {
  FullscreenLayout._(
    Map<PlayerLayoutRegion, List<PlayerLayoutControl>> regions,
    Set<PlayerLayoutControl> hidden, [
    this.placement = const ControlPlacement(),
  ]) : regions = Map.unmodifiable({
         for (final entry in regions.entries)
           entry.key: List<PlayerLayoutControl>.unmodifiable(entry.value),
       }),
       hidden = Set.unmodifiable(hidden);

  final Map<PlayerLayoutRegion, List<PlayerLayoutControl>> regions;
  final Set<PlayerLayoutControl> hidden;
  final ControlPlacement placement;

  FullscreenLayout withPlacement(ControlPlacement placement) =>
      FullscreenLayout._(regions, hidden, placement);

  bool docked(PlayerLayoutControl item) => !placement.floating(item);
  bool showInBar(PlayerLayoutControl item) => shows(item) && docked(item);

  factory FullscreenLayout.defaults({required bool isMobile}) =>
      FullscreenLayout.legacy(isMobile: isMobile);

  factory FullscreenLayout.legacy({
    required bool isMobile,
    bool showActions = true,
    bool showLock = true,
    bool showScreenshot = true,
    bool lockOnRight = false,
    bool? showBattery,
    bool showOnline = false,
    bool showDmCount = false,
  }) {
    final regions = {
      for (final region in PlayerLayoutRegion.values)
        region: PlayerLayoutControl.values
            .where((item) => item.region == region)
            .toList(),
    };
    if (lockOnRight) {
      regions[PlayerLayoutRegion.left]!.clear();
      regions[PlayerLayoutRegion.right]!.add(PlayerLayoutControl.lock);
    }
    return FullscreenLayout._(regions, {
      if (!showActions) ...regions[PlayerLayoutRegion.actions]!,
      if (!showLock) PlayerLayoutControl.lock,
      if (!showScreenshot) PlayerLayoutControl.screenshot,
      if (!(showBattery ?? isMobile)) PlayerLayoutControl.battery,
      if (!showOnline) PlayerLayoutControl.online,
      if (!showDmCount) PlayerLayoutControl.dmCount,
    });
  }

  factory FullscreenLayout.fromJson(
    Object? data, {
    required FullscreenLayout fallback,
  }) {
    if (data is! Map || data['version'] != 1) return fallback;
    final rawRegions = data['regions'];
    final regions = <PlayerLayoutRegion, List<PlayerLayoutControl>>{};
    final seen = <PlayerLayoutControl>{};
    for (final region in PlayerLayoutRegion.values) {
      final raw = rawRegions is Map ? rawRegions[region.name] : null;
      regions[region] = [
        if (raw is List)
          for (final name in raw)
            if (PlayerLayoutControl.fromName(name) case final item?)
              if (item.accepts(region) && seen.add(item)) item,
      ];
    }
    for (final region in PlayerLayoutRegion.values) {
      for (final item in fallback.items(region)) {
        if (seen.add(item)) regions[region]!.add(item);
      }
    }
    final rawHidden = data['hidden'];
    return FullscreenLayout._(regions, {
      if (rawHidden is List)
        for (final name in rawHidden) ?PlayerLayoutControl.fromName(name),
      if (rawHidden is! List) ...fallback.hidden,
    }, ControlPlacement.read(data['placement']));
  }

  List<PlayerLayoutControl> items(PlayerLayoutRegion region) =>
      regions[region]!;
  bool shows(PlayerLayoutControl item) => !hidden.contains(item);

  FullscreenLayout toggle(PlayerLayoutControl item) {
    final updated = {...hidden};
    if (!updated.remove(item)) updated.add(item);
    return FullscreenLayout._(regions, updated, placement);
  }

  /// index 是移除源项目之前的插入位置，越区拖放不改变草稿。
  FullscreenLayout move(
    PlayerLayoutControl item,
    PlayerLayoutRegion target,
    int index,
  ) {
    if (!item.accepts(target)) return this;
    final updated = {
      for (final entry in regions.entries) entry.key: [...entry.value],
    };
    final oldIndex = updated[target]!.indexOf(item);
    if (oldIndex >= 0 && oldIndex < index) index--;
    for (final list in updated.values) {
      list.remove(item);
    }
    final list = updated[target]!;
    list.insert(index.clamp(0, list.length), item);
    return FullscreenLayout._(updated, hidden, placement);
  }

  Map<String, Object> toJson() => {
    'version': 1,
    if (!placement.isDefault) 'placement': placement.toJson(),
    'regions': {
      for (final entry in regions.entries)
        entry.key.name: entry.value.map((item) => item.name).toList(),
    },
    'hidden': hidden.map((item) => item.name).toList(),
  };
}
