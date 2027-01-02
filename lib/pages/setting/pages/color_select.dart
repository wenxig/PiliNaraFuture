import 'package:flex_seed_scheme/flex_seed_scheme.dart';
import 'package:flutter/foundation.dart' show kReleaseMode;
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/common/skeleton/video_card_h.dart';
import 'package:pilinarafuture/common/skeleton/video_card_v.dart';
import 'package:pilinarafuture/common/widgets/color_palette.dart';
import 'package:pilinarafuture/common/widgets/scaffold/simple_scaffold.dart';
import 'package:pilinarafuture/design/color_picker.dart';
import 'package:pilinarafuture/design/motion/disclosure.dart';
import 'package:pilinarafuture/design/motion/modal.dart';
import 'package:pilinarafuture/design/motion/tabs.dart';
import 'package:pilinarafuture/design/press_target.dart';
import 'package:pilinarafuture/design/style.dart';
import 'package:pilinarafuture/design/theme/context.dart';
import 'package:pilinarafuture/design/theme/seeds.dart';
import 'package:pilinarafuture/features/shell/presentation/destination_icons.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/common/home_tab_type.dart';
import 'package:pilinarafuture/models/common/nav_bar_config.dart';
import 'package:pilinarafuture/models/common/theme/theme_type.dart';
import 'package:pilinarafuture/pages/setting/widgets/popup_item.dart';
import 'package:pilinarafuture/pages/setting/widgets/select_dialog.dart';
import 'package:pilinarafuture/platform/environment.dart';
import 'package:pilinarafuture/settings/appearance.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/settings/visuals.dart';
import 'package:pilinarafuture/state/signals.dart';

class ColorSelectPage extends StatefulWidget {
  const ColorSelectPage({super.key});

  @override
  State<ColorSelectPage> createState() => _ColorSelectPageState();
}

class _ColorSelectPageState extends State<ColorSelectPage> {
  final _dynamic = signal(prefs.dynamicColor);
  final _color = signal(prefs.read(K.customColor));
  int _request = 0;
  bool? _pending;
  FlexSchemeVariant _dynamicSchemeVariant = prefs.schemeVariant;

  Future<void> _onChanged([bool? val]) async {
    final target = val ?? !(_pending ?? _dynamic.peek());
    final request = ++_request;
    _pending = target;
    final available = !target || await appTheme.prepareSystemPalette();
    if (!mounted || request != _request) return;
    _pending = null;
    if (!available) {
      SmartDialog.showToast(
        tr('pages.setting.pages.color_select.showtoast_2dabd824'),
      );
      if (kReleaseMode) {
        return;
      }
    }
    if (target == _dynamic.peek()) return;
    _dynamic.value = target;
    await prefs.write(K.dynamicColor.to(target));
    appTheme.refresh();
  }

  void _selectColor(int value) {
    if (!mounted || _color.peek() == value) return;
    _color.value = value;
    prefs.write(K.customColor.to(value)).whenComplete(appTheme.refresh);
  }

  late ThemeData theme;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    theme = Theme.of(context);
  }

  @override
  Widget build(BuildContext context) {
    final titleStyle = theme.textTheme.titleMedium!;
    final subTitleStyle = theme.textTheme.labelMedium!.copyWith(
      color: theme.colorScheme.outline,
    );
    final padding = MediaQuery.viewPaddingOf(context)
        .copyWith(top: 0, bottom: 0);
    return SimpleScaffold(
      appBar: AppBar(
        title: Text(tr('pages.setting.pages.color_select.text_3af095a5')),
      ),
      body: ListView(
        padding: .only(bottom: MediaQuery.viewPaddingOf(context).bottom + 100),
        children: [
          ListTile(
            onTap: () async {
              final result = await showAppDialog<ThemeType>(
                context: context,
                builder: (context) => SelectDialog<ThemeType>(
                  title: tr('pages.setting.pages.color_select.title_44fb814b'),
                  value: activeTheme,
                  values: ThemeType.values.map((e) => (e, e.label)).toList(),
                ),
              );
              if (result != null) selectTheme(result);
            },
            leading: const Icon(Icons.flashlight_on_outlined),
            title: Text(
              tr('pages.setting.pages.color_select.text_44fb814b'),
              style: titleStyle,
            ),
            subtitle: ListenableBuilder(
              listenable: appTheme,
              builder: (_, _) => Text(
                tr('pages.setting.pages.color_select.text_304f1135', [
                  activeTheme.label,
                ]),
                style: subTitleStyle,
              ),
            ),
          ),
          SignalBuilder(
            builder: (_) => PopupListTile<FlexSchemeVariant>(
              enabled: !_dynamic.value,
              leading: const Icon(Icons.palette_outlined),
              title: Text(tr('pages.setting.pages.color_select.text_33806efd')),
              value: () =>
                  (_dynamicSchemeVariant, _dynamicSchemeVariant.variantName),
              itemBuilder: (_) => FlexSchemeVariant.values
                  .map(
                    (e) => PopupMenuItem(value: e, child: Text(e.variantName)),
                  )
                  .toList(),
              onSelected: (value, setState) {
                _dynamicSchemeVariant = value;
                prefs
                    .write(K.schemeVariant.select(value))
                    .whenComplete(appTheme.refresh);
              },
            ),
          ),
          if (!PlatformUtils.isIOS)
            SignalBuilder(
              builder: (_) => ListTile(
                title: Text(
                  tr('pages.setting.pages.color_select.text_f4fc70f4'),
                ),
                leading: ExcludeFocus(
                  child: Checkbox(
                    value: _dynamic.value,
                    onChanged: _onChanged,
                    materialTapTargetSize: .shrinkWrap,
                    visualDensity: const .new(horizontal: -4, vertical: -4),
                  ),
                ),
                onTap: _onChanged,
              ),
            ),
          Padding(
            padding: padding + const .all(12),
            child: SignalBuilder(builder: (_) => _buildColorPanel()),
          ),
          Padding(padding: padding, child: const _Preview()),
        ],
      ),
    );
  }

  Widget _buildColorPanel() {
    final seed = ThemeSeed(_color.value);
    return ListMorph(
      open: !_dynamic.value,
      origin: Alignment.topLeft,
      child: Wrap(
        spacing: 22,
        runSpacing: 18,
        alignment: .center,
        children: [
          Builder(
            builder: (context) {
              final isCurr = seed.custom;
              final color = seed.color;
              return PressTarget(
                behavior: .opaque,
                onTap: () {
                  showAppDialog<void>(
                    context: context,
                    builder: (context) => AlertDialog(
                      clipBehavior: .hardEdge,
                      contentPadding: const .symmetric(vertical: 16),
                      title: Text(
                        tr('pages.setting.pages.color_select.text_ba42602c'),
                      ),
                      content: SlideColorPicker(
                        color: color,
                        onChanged: (Color? color) {
                          if (color != null) _selectColor(color.toARGB32());
                        },
                      ),
                    ),
                  );
                },
                child: Column(
                  spacing: 3,
                  children: [
                    ColorPalette(
                      colorScheme: color.asColorSchemeSeed(
                        _dynamicSchemeVariant,
                        theme.brightness,
                      ),
                      selected: isCurr,
                    ),
                    Text(
                      tr('pages.setting.pages.color_select.text_4eafa9e9'),
                      style: TextStyle(
                        fontSize: 12,
                        color: isCurr
                            ? null
                            : theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          ...SeedPreset.values.map((e) {
            final color = e.color;
            final isCurr = seed.stored == e.index;
            return PressTarget(
              behavior: .opaque,
              onTap: () => _selectColor(e.index),
              child: Column(
                spacing: 3,
                children: [
                  ColorPalette(
                    colorScheme: color.asColorSchemeSeed(
                      _dynamicSchemeVariant,
                      theme.brightness,
                    ),
                    selected: isCurr,
                  ),
                  Text(
                    e.label,
                    style: TextStyle(
                      fontSize: 12,
                      color: isCurr ? null : theme.colorScheme.outline,
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}

class _Preview extends StatelessWidget {
  const _Preview();

  @override
  Widget build(BuildContext context) {
    final colorScheme = ColorScheme.of(context);
    const cardH = SizedBox(
      height: 110,
      child: VideoCardHSkeleton(skeleton: false),
    );
    const cardV = Expanded(
      child: SizedBox(
        height: 200,
        child: Card(child: VideoCardVSkeleton(skeleton: false)),
      ),
    );
    final child = Column(
      crossAxisAlignment: .start,
      children: [
        Padding(
          padding: const .fromLTRB(14, 8, 14, 0),
          child: Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 44,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: const .all(.circular(25)),
                      color: colorScheme.onSecondaryContainer.withValues(
                        alpha: 0.05,
                      ),
                    ),
                    child: Row(
                      children: [
                        const SizedBox(width: 14),
                        Icon(
                          Icons.search_outlined,
                          color: colorScheme.onSecondaryContainer,
                        ),
                        const SizedBox(width: 10),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 4),
              IconButton(
                onPressed: () {},
                icon: const Icon(Icons.notifications_none),
              ),
              const SizedBox(width: 8),
              IconButton(
                style: IconButton.styleFrom(
                  padding: .zero,
                  backgroundColor: colorScheme.onInverseSurface,
                ),
                onPressed: () {},
                icon: Icon(
                  Icons.person_rounded,
                  size: 22,
                  color: colorScheme.primary,
                ),
              ),
            ],
          ),
        ),
        AppTabs(
          initialIndex: 1,
          length: HomeTabType.values.length,
          child: SizedBox(
            height: 42,
            child: TabBar(
              dividerHeight: 0,
              tabs: HomeTabType.values.map((e) => Tab(text: e.label)).toList(),
            ),
          ),
        ),
        const Padding(
          padding: .symmetric(horizontal: Style.safeSpace, vertical: 5),
          child: Row(spacing: 8, children: [cardV, cardV]),
        ),
        cardH,
        cardH,
        const SizedBox(height: 5),
        NavigationBar(
          destinations: NavigationBarType.values
              .map(
                (item) =>
                    NavigationDestination(icon: item.icon, label: item.label),
              )
              .toList(),
        ),
      ],
    );

    return ExcludeFocus(
      child: IgnorePointer(
        child: Center(
          child: ConstrainedBox(
            constraints: const .new(maxWidth: 380),
            child: child,
          ),
        ),
      ),
    );
  }
}
