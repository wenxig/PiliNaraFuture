import 'dart:math';

import 'package:flutter/physics.dart';

import 'package:pilinarafuture/settings/settings.dart';

/// Persist the original three coefficients. Duration in the editor is in
/// seconds and may include fractions of a millisecond. Keep mass and precision
/// when changing units, including for non-unit mass in existing backups.
abstract final class TabSpring {
  static final standard = SpringDescription.withDurationAndBounce(
    duration: const Duration(milliseconds: 300),
  );

  static SpringDescription? physical(num mass, num stiffness, num damping) {
    if (!mass.isFinite ||
        mass <= 0 ||
        !stiffness.isFinite ||
        stiffness <= 0 ||
        !damping.isFinite ||
        damping <= 0) {
      return null;
    }
    final spring = SpringDescription(
      mass: mass.toDouble(),
      stiffness: stiffness.toDouble(),
      damping: damping.toDouble(),
    );
    final duration = seconds(spring);
    final rebound = spring.bounce;
    if (!duration.isFinite ||
        duration <= 0 ||
        !rebound.isFinite ||
        rebound.abs() >= 1) {
      return null;
    }
    return spring;
  }

  static double seconds(SpringDescription spring) =>
      2 * pi * sqrt(spring.mass / spring.stiffness);

  static SpringDescription? timing(
    double seconds,
    double bounce, {
    double mass = 1,
  }) {
    if (!seconds.isFinite ||
        seconds <= 0 ||
        !mass.isFinite ||
        mass <= 0 ||
        !bounce.isFinite ||
        bounce.abs() >= 1) {
      return null;
    }
    final ratio = bounce >= 0 ? 1 - bounce : 1 / (1 + bounce);
    final frequency = 2 * pi / seconds;
    final stiffness = frequency * frequency * mass;
    if (!stiffness.isFinite || stiffness <= 0) return null;
    final spring = SpringDescription.withDampingRatio(
      mass: mass,
      stiffness: stiffness,
      ratio: ratio,
    );
    return physical(mass, stiffness, spring.damping);
  }

  static List<double> encode(SpringDescription spring) => [
    spring.mass,
    spring.stiffness,
    spring.damping,
  ];

  static SpringDescription decode(List<num>? values) => switch (values) {
    [final mass, final stiffness, final damping] =>
      physical(mass, stiffness, damping) ?? standard,
    _ => standard,
  };
}

extension TabSpringSettings on Settings {
  SpringDescription get tabSpring =>
      TabSpring.decode(stored(K.springDescription));
}
