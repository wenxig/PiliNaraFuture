import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';

import 'package:pilinarafuture/features/accounts/application/balance.dart';
import 'package:pilinarafuture/features/accounts/application/profile.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/features/shell/presentation/layout.dart';
import 'package:pilinarafuture/features/shell/presentation/session.dart';
import 'package:pilinarafuture/models/common/nav_bar_config.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/storage/boxes.dart';

AccountProfile guestProfile() => AccountProfile(
  accounts: activeAccounts,
  balances: coinBalances,
  read: () => null,
  write: (_) async {},
  fetch: (_) => throw StateError('guest'),
  expire: (_) async {},
  onFailure: (_) {},
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('compact landscape, tablet, wide desktop and overrides follow the same policy', () {
    ShellLayout layout({
      bool adaptive = false,
      bool bottom = false,
      bool side = false,
    }) => ShellLayout(
      sideOnly: side,
      bottomOnly: bottom,
      adaptive: adaptive,
      threshold: 800,
      floating: false,
      materialYou: false,
      style: .iconOnly,
    );
    expect(layout().bottomAt(const Size(599, 320)), isTrue);
    expect(layout().bottomAt(const Size(600, 320)), isFalse);
    expect(layout().bottomAt(const Size(720, 720)), isTrue);
    expect(layout(adaptive: true).bottomAt(const Size(799, 360)), isTrue);
    expect(layout(adaptive: true).bottomAt(const Size(800, 1024)), isFalse);
    expect(layout(bottom: true).bottomAt(const Size(1200, 600)), isTrue);
    expect(
      layout(bottom: true, side: true).bottomAt(const Size(390, 720)),
      isFalse,
    );
  });
  test('invalid and duplicate positions cannot create duplicate pages or empty tab bars', () {
    const values = NavigationBarType.values;
    const fallback = NavigationBarType.defaultOrder;
    expect(orderedTabs(values, [-1, 4, 300], fallback), fallback);
    expect(orderedTabs(values, [2, 0, 2, 1, -1, 0, 3], fallback), [
      NavigationBarType.mine,
      NavigationBarType.home,
      NavigationBarType.dynamics,
      NavigationBarType.shorts,
    ]);
  });
  test('restored selection, bar visibility and persisted settings outlive only their shell', () async {
    localBoxes.setting = await Hive.openBox('shell', bytes: Uint8List(0));
    addTearDown(Hive.close);
    await prefs.write(K.navBarSort.to([2, 0]));
    await prefs.write(K.hideBottomBar.to(true));
    await prefs.write(K.barHideType.to(1));
    final shell = ShellSession(guestProfile())
      ..start()
      ..selectInitial('home');
    expect(shell.selectedIndex.value, 1);
    expect(shell.active, NavigationBarType.home);
    shell.barOffset!.value = 35;
    shell.revealBars();
    expect(shell.barOffset!.value, 0);
    await prefs.write(K.floatingNavBar.to(true));
    await Future<void>.delayed(Duration.zero);
    expect(shell.layout.floating, isTrue);
    shell.dispose();
    await prefs.write(K.floatingNavBar.to(false));
    await Future<void>.delayed(Duration.zero);
    expect(shell.layout.floating, isTrue);
  });
}
