import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/common/widgets/scaffold/simple_scaffold.dart';
import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/design/motion/load_transition.dart';
import 'package:pilinarafuture/design/motion/modal.dart';
import 'package:pilinarafuture/design/motion/size.dart';
import 'package:pilinarafuture/design/motion/tokens.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/segments/application/server_status.dart';
import 'package:pilinarafuture/http/sponsor_block.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models_new/sponsor_block/user_info.dart';
import 'package:pilinarafuture/pages/setting/widgets/switch_item.dart';
import 'package:pilinarafuture/pages/sponsor_block/widgets/segment_editor.dart';
import 'package:pilinarafuture/pages/sponsor_block/widgets/segment_rule.dart';
import 'package:pilinarafuture/pages/sponsor_block/widgets/server_select_dialog.dart';
import 'package:pilinarafuture/settings/projection.dart';
import 'package:pilinarafuture/settings/segments.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/state/signals.dart';
import 'package:pilinarafuture/utils/duration_utils.dart';
import 'package:pilinarafuture/utils/link_opener.dart';
import 'package:pilinarafuture/utils/num_utils.dart';
import 'package:pilinarafuture/utils/sponsor_block_server_store.dart';

class SponsorBlockPage extends StatefulWidget {
  const SponsorBlockPage({
    super.key,
    this.check = SponsorBlock.uptimeStatus,
    this.statistics = SponsorBlock.userInfo,
  });
  final SegmentHealthCheck check;
  final SegmentStatistics statistics;

  @override
  State<SponsorBlockPage> createState() => _SponsorBlockPageState();
}

class _SponsorBlockPageState extends State<SponsorBlockPage> {
  static const _url = 'https://github.com/BilibiliSponsorBlock';
  static const _title = TextStyle(fontSize: 15);
  late final SegmentStatus _status;
  late final Future<List<SponsorBlockServer>> _servers;
  late final _rules = [for (final rule in prefs.segmentRules) signal(rule)];
  late final void Function() _stop;

  @override
  void initState() {
    super.initState();
    _status = SegmentStatus(
      settings: prefs,
      check: widget.check,
      statistics: widget.statistics,
    );
    _servers = SponsorBlockServerStore.load().onError(
      (_, _) => const <SponsorBlockServer>[],
    );
    _stop = prefs.observe({
      K.blockSettings: _updateRules,
      K.blockColor: _updateRules,
    });
  }

  void _updateRules() {
    for (final rule in prefs.segmentRules) {
      _rules[rule.type.index].value = rule;
    }
  }

  @override
  void dispose() {
    _stop();
    _status.dispose();
    super.dispose();
  }

  Future<void> _selectServer(String server) async {
    final result = await showAppDialog<SponsorBlockServerResult>(
      context: context,
      builder: (_) => SponsorBlockServerDialog(currentServer: server),
    );
    if (result == null || !mounted) return;
    final saved = await saveLocalChange(
      () => switch (result) {
        SponsorBlockServerReset() => prefs.remove(K.blockServer),
        SponsorBlockServerSelected(:final url) => prefs.write(
          K.blockServer.to(url),
        ),
      },
    );
    if (saved && mounted && prefs.blockServer == server) {
      _status
        ..refreshHealth()
        ..refreshUser();
    }
  }

  Widget _server(TextStyle secondary) => SettingsProjection<String>.builder(
    keys: const [K.blockServer],
    read: _serverAddress,
    builder: (context, server) => FutureBuilder(
      future: _servers,
      builder: (context, _) {
        final info = SponsorBlockServerStore.findByUrl(server);
        final title = info == null
            ? server
            : tr('segments.server', [info.title, info.metaSummary, server]);
        return ListTile(
          dense: true,
          onTap: () => _selectServer(server),
          title: Text(
            tr('pages.sponsor_block.view.text_d3716cc5'),
            style: _title,
          ),
          subtitle: MotionSize(
            alignment: .centerLeft,
            child: Text(title, style: secondary),
          ),
        );
      },
    ),
  );

  Widget _health(ColorScheme colors) => SignalBuilder(
    builder: (context) {
      final (label, color) = switch (_status.healthy.value) {
        true => (tr('segments.ready'), colors.primary),
        false => (tr('segments.failed'), colors.error),
        null => ('——', null),
      };
      return ListTile(
        dense: true,
        onTap: _status.refreshHealth,
        title: Text(
          tr('pages.sponsor_block.view.text_2e412e23'),
          style: _title,
        ),
        trailing: Semantics(
          liveRegion: true,
          child: AnimatedDefaultTextStyle(
            style: TextStyle(fontSize: 13, color: color ?? colors.outline),
            duration: AppMotion.duration(context, AppMotion.feedback),
            child: Text(label),
          ),
        ),
      );
    },
  );

  Widget _stats(ColorScheme colors, TextStyle secondary) => SignalBuilder(
    builder: (context) {
      final state = _status.user.value;
      return ListTile(
        dense: true,
        onTap: _status.refreshUser,
        title: Text(
          tr('pages.sponsor_block.view.text_95b4a7b6'),
          style: _title,
        ),
        subtitle: MotionSize(
          alignment: .topLeft,
          child: LoadTransition(
            state: state,
            child: switch (state) {
              Loading() => const SizedBox.shrink(),
              Success<UserInfo>(:final response) => Text(
                _statistics(response),
                style: secondary,
              ),
              Failure(:final errMsg) => Text(
                errMsg ?? tr('pages.sponsor_block.view.text_24ad6a3d'),
                style: secondary.copyWith(color: colors.error),
              ),
            },
          ),
        ),
      );
    },
  );

  Widget _minimum(TextStyle secondary) => SettingsProjection<double>.builder(
    keys: const [K.blockLimit],
    read: _minimumSeconds,
    builder: (context, value) => ListTile(
      dense: true,
      title: Text(tr('pages.sponsor_block.view.text_b290f187'), style: _title),
      subtitle: Text(
        tr('pages.sponsor_block.view.text_2a4eb27a'),
        style: secondary,
      ),
      trailing: Text(
        tr('pages.sponsor_block.view.text_c4c041f8', [value]),
        style: const TextStyle(fontSize: 13),
      ),
      onTap: () => editSegmentLimit(context, value),
    ),
  );

  Widget _identity(TextStyle secondary) => SettingsProjection<String>.builder(
    keys: const [K.blockUserID],
    read: _userId,
    builder: (context, id) => ListTile(
      dense: true,
      title: Text(tr('pages.sponsor_block.view.text_2b8eac25'), style: _title),
      subtitle: Text(id, style: secondary),
      onTap: () => editSegmentIdentity(context, id),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final colors = ColorScheme.of(context);
    final secondary = TextStyle(fontSize: 13, color: colors.outline);
    final lineColor = colors.outline.withValues(alpha: .1);
    final line = Divider(height: 1, color: lineColor);
    final gap = SliverToBoxAdapter(
      child: Divider(thickness: 16, color: lineColor),
    );
    SliverList section(List<Widget> children) => SliverList.separated(
      itemCount: children.length,
      itemBuilder: (_, index) => children[index],
      separatorBuilder: (_, _) => line,
    );
    Widget toggle(BoolKey key, String title, [String? subtitle]) =>
        SetSwitchItem(
          dense: true,
          field: key,
          title: title,
          subtitle: subtitle,
          titleStyle: _title,
          subtitleStyle: secondary,
        );
    return SimpleScaffold(
      appBar: AppBar(title: Text(tr('pages.sponsor_block.view.text_2432833d'))),
      body: CustomScrollView(
        slivers: [
          gap,
          SliverToBoxAdapter(child: _health(colors)),
          gap,
          section([
            _minimum(secondary),
            toggle(K.blockToast, tr('pages.sponsor_block.view.text_938710a7')),
            toggle(
              K.blockSkipWhenSeekIntoSegment,
              tr('pages.sponsor_block.view.text_b102217c'),
              tr('pages.sponsor_block.view.text_20090788'),
            ),
            toggle(
              K.blockTrack,
              tr('pages.sponsor_block.view.text_25aaa826'),
              tr('pages.sponsor_block.view.text_83ac7a48'),
            ),
            _stats(colors, secondary),
          ]),
          gap,
          SliverList.separated(
            itemCount: _rules.length,
            itemBuilder: (_, index) => SignalBuilder(
              builder: (context) => SegmentRuleTile(rule: _rules[index].value),
            ),
            separatorBuilder: (_, _) => line,
          ),
          gap,
          section([_identity(secondary), _server(secondary)]),
          gap,
          SliverToBoxAdapter(
            child: ListTile(
              dense: true,
              title: Text(
                tr('pages.sponsor_block.view.text_134eaace'),
                style: _title,
              ),
              subtitle: Text(_url, style: secondary),
              onTap: () => LinkOpener.open(_url),
            ),
          ),
          gap,
          SliverToBoxAdapter(
            child: SizedBox(
              height: 55 + MediaQuery.viewPaddingOf(context).bottom,
            ),
          ),
        ],
      ),
    );
  }
}

String _serverAddress(Settings settings) => settings.blockServer;
String _userId(Settings settings) => settings.stored(K.blockUserID) ?? '';
double _minimumSeconds(Settings settings) => settings.read(K.blockLimit);

String _statistics(UserInfo info) {
  final minutes = info.minutesSaved.round();
  final saved =
      appLocale == chineseLocale &&
          minutes > 0 &&
          minutes <= 9007199254740991 ~/ Duration.microsecondsPerMinute
      ? DurationUtils.formatTimeDuration(Duration(minutes: minutes))
      : tr('segments.minutes', [NumUtils.formatPositiveDecimal(minutes)]);
  return tr('segments.statistics', [
    NumUtils.formatPositiveDecimal(info.segmentCount),
    NumUtils.formatPositiveDecimal(info.viewCount),
    saved,
  ]);
}
