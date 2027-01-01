import 'package:collection/collection.dart';
import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/common/widgets/avatars.dart';
import 'package:pilinarafuture/common/widgets/badge.dart';
import 'package:pilinarafuture/common/widgets/image/network_img_layer.dart';
import 'package:pilinarafuture/common/widgets/image_viewer/gallery_viewer.dart';
import 'package:pilinarafuture/common/widgets/pendant_avatar.dart';
import 'package:pilinarafuture/design/caption_grid.dart';
import 'package:pilinarafuture/design/check_label.dart';
import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/design/motion/modal.dart';
import 'package:pilinarafuture/design/motion/tokens.dart';
import 'package:pilinarafuture/design/press_target.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/features/dynamics/application/ballot.dart';
import 'package:pilinarafuture/http/dynamics.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/common/badge_type.dart';
import 'package:pilinarafuture/models/common/image_preview_type.dart';
import 'package:pilinarafuture/models/dynamics/vote_model.dart';
import 'package:pilinarafuture/models_new/followee_votes/vote.dart';
import 'package:pilinarafuture/platform/environment.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/state/signals.dart';
import 'package:pilinarafuture/utils/date_utils.dart';
import 'package:pilinarafuture/utils/num_utils.dart';

class VotePanel extends StatefulWidget {
  final VoteInfo voteInfo;
  final SubmitVote onVote;

  const VotePanel({super.key, required this.voteInfo, required this.onVote});

  @override
  State<VotePanel> createState() => _VotePanelState();
}

class _VotePanelState extends State<VotePanel> {
  bool anonymous = false;
  late Ballot _ballot;
  late bool _showPercentage;
  late MainSession _owner;
  bool get isLogin => _owner.account.isLogin;
  bool get _enabled => _ballot.enabled;
  Set<int> get groupValue => _ballot.selected;
  VoteInfo get _voteInfo => _ballot.info;
  List<double> get _percentage => _ballot.fractions;

  final followeeVote = Signal<List<FolloweeVote>?>(null);

  @override
  void initState() {
    super.initState();
    _bind();
  }

  @override
  void didUpdateWidget(VotePanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(widget.voteInfo, oldWidget.voteInfo)) _bind();
  }

  void _bind() {
    final owner = _owner = activeAccounts.captureMain();
    bool current() => mounted && identical(owner, _owner) && owner.current;
    _ballot = Ballot(
      widget.voteInfo,
      submit: (votes, private) => widget.onVote(votes, private),
      current: current,
    );
    anonymous = false;
    _showPercentage = !_enabled;
    followeeVote.value = null;
    if (isLogin && _voteInfo.voteId != null) {
      DynamicsHttp.followeeVotes(voteId: _voteInfo.voteId).then((res) {
        if (current()) followeeVote.value = res.dataOrNull;
      });
    }
  }

  Future<void> _submit() async {
    final ballot = _ballot;
    if (!ballot.enabled) {
      setState(() => _showPercentage = true);
      return;
    }
    if (ballot.busy) return;
    final error = await ballot.send(anonymous: anonymous);
    if (!ballot.current()) return;
    if (error != null) error.toast();
    setState(() {
      if (!ballot.enabled) _showPercentage = true;
    });
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<int>(
    valueListenable: activeAccounts.mainRevision,
    builder: (_, _, _) => _owner.current
        ? SignalBuilder(builder: _content)
        : Text(tr('account.viewExpired')),
  );

  Widget _content(BuildContext context) {
    final busy = _ballot.busy;
    final theme = Theme.of(context);
    final size = MediaQuery.sizeOf(context);
    final usePortrait = size.width < 600 || size.shortestSide >= 600;
    final heading = Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          child: Text(
            _enabled
                ? tr('pages.dynamics.widgets.vote.text_f4150bb2')
                : groupValue.isEmpty
                ? tr('pages.dynamics.widgets.vote.text_d79b1d0e')
                : tr('pages.dynamics.widgets.vote.text_f28461bb'),
          ),
        ),
        if (_enabled)
          SignalBuilder(
            builder: (_) => Text('${groupValue.length} / ${_ballot.limit}'),
          ),
      ],
    );
    final options = SliverPadding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      sliver: _voteInfo.type == 1
          ? SliverGrid.builder(
              itemCount: _voteInfo.options.length,
              gridDelegate: CaptionGridDelegate(
                maxCrossAxisExtent: 100,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                captionExtent: MediaQuery.textScalerOf(context).scale(50),
              ),
              itemBuilder: (context, index) =>
                  _buildPicOptions(index, theme.colorScheme),
            )
          : SliverList.separated(
              itemCount: _voteInfo.options.length,
              itemBuilder: (context, index) => _buildOptions(index),
              separatorBuilder: (context, index) => const SizedBox(height: 8),
            ),
    );
    final footer = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _checkBoxes,
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: SignalBuilder(
            builder: (_) => OutlinedButton(
              onPressed: !busy && groupValue.isNotEmpty ? _submit : null,
              child: Center(
                child: Text(
                  tr(
                    busy
                        ? 'pagination.loading'
                        : 'pages.dynamics.widgets.vote.text_3c5a0fdb',
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
    Widget title = Text(
      _voteInfo.title ?? '',
      style: theme.textTheme.titleMedium,
    );
    if (isLogin) {
      title = Row(
        spacing: 3,
        crossAxisAlignment: .start,
        children: [
          Expanded(child: title),
          SignalBuilder(
            builder: (_) {
              final list = followeeVote.value;
              if (list != null && list.isNotEmpty) {
                return PressTarget(
                  behavior: .opaque,
                  onTap: () {
                    showAppDialog<void>(
                      context: context,
                      builder: (context) {
                        final colorScheme = ColorScheme.of(context);
                        return SimpleDialog(
                          clipBehavior: .hardEdge,
                          title: Text(
                            tr('pages.dynamics.widgets.vote.text_6e8ca6e7'),
                          ),
                          contentPadding: const .only(bottom: 12),
                          titlePadding: const .fromLTRB(20, 20, 20, 10),
                          children: list
                              .map(
                                (e) => ListTile(
                                  dense: true,
                                  onTap: () => nav.space(e.mid),
                                  leading: PendantAvatar(
                                    e.face,
                                    size: 40,
                                    mid: e.mid,
                                  ),
                                  title: Text.rich(
                                    style: const TextStyle(fontSize: 13),
                                    TextSpan(
                                      children: [
                                        TextSpan(text: e.name),
                                        TextSpan(
                                          text: tr(
                                            'pages.dynamics.widgets.vote.text_768b39ed',
                                          ),
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: colorScheme.outline,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  subtitle: Text(
                                    style: const TextStyle(fontSize: 13),
                                    e.votes
                                        .map(
                                          (vote) => _voteInfo.options
                                              .firstWhereOrNull(
                                                (e) => e.optIdx == vote,
                                              )
                                              ?.optDesc,
                                        )
                                        .join('、'),
                                  ),
                                ),
                              )
                              .toList(),
                        );
                      },
                    );
                  },
                  child: Row(
                    mainAxisSize: .min,
                    children: [
                      avatars(
                        colorScheme: theme.colorScheme,
                        users: list.take(3),
                      ),
                      Icon(
                        size: 18,
                        color: theme.colorScheme.outline.withValues(alpha: .7),
                        Icons.keyboard_arrow_right,
                      ),
                    ],
                  ),
                );
              }
              return const SizedBox.shrink();
            },
          ),
        ],
      );
    }
    final summary = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        title,
        if (_voteInfo.desc != null)
          Text(
            _voteInfo.desc!,
            style: theme.textTheme.titleSmall!.copyWith(
              color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.8),
            ),
          ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Wrap(
            spacing: 10,
            runSpacing: 5,
            children: [
              if (_voteInfo.endTime != null)
                Text(
                  tr('pages.dynamics.widgets.vote.text_3ad398d6', [
                    DateFormatUtils.format(
                      _voteInfo.endTime,
                      format: DateFormatUtils.longFormatDs,
                    ),
                  ]),
                ),
              Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: NumUtils.numFormat(_voteInfo.joinNum),
                      style: TextStyle(color: theme.colorScheme.primary),
                    ),
                    TextSpan(
                      text: tr('pages.dynamics.widgets.vote.text_c182c04c'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
    // Keep every option and submit action reachable, even when the title
    // alone exceeds the available height at an accessibility text scale.
    final choices = CustomScrollView(
      primary: false,
      shrinkWrap: true,
      slivers: [
        if (usePortrait) SliverToBoxAdapter(child: summary),
        SliverToBoxAdapter(child: heading),
        options,
        if (_enabled) SliverToBoxAdapter(child: footer),
      ],
    );
    if (usePortrait) return choices;
    return Row(
      spacing: 12,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: SingleChildScrollView(primary: false, child: summary)),
        Expanded(child: choices),
      ],
    );
  }

  Widget get _checkBoxes => Wrap(
    spacing: 12,
    children: [
      CheckLabel(
        text: tr('pages.dynamics.widgets.vote.text_0dc88c18'),
        selected: _showPercentage,
        onChanged: (value) => setState(() => _showPercentage = value),
      ),
      CheckLabel(
        text: tr('pages.dynamics.widgets.vote.text_34a917cd'),
        selected: anonymous,
        onChanged: _ballot.busy
            ? null
            : (value) => setState(() => anonymous = value),
      ),
    ],
  );

  VoidCallback? _toggle(Option option) {
    final id = option.optIdx;
    if (!_enabled || _ballot.busy || id == null) return null;
    return () => _ballot.toggle(id);
  }

  Widget _buildPicOptions(int index, ColorScheme colorScheme) {
    void onLongPress() => showGallery(
      initialPage: index,
      imgList: _voteInfo.options
          .map((e) => SourceModel(url: e.imgUrl ?? ''))
          .toList(),
    );
    return Card(
      shape: const RoundedRectangleBorder(borderRadius: .all(.circular(6))),
      child: SignalBuilder(
        builder: (context) {
          final opt = _voteInfo.options[index];
          final selected = groupValue.contains(opt.optIdx);
          return InkWell(
            onTap: _toggle(opt),
            onLongPress: PlatformUtils.isMobile ? onLongPress : null,
            onSecondaryTap: PlatformUtils.isDesktop ? onLongPress : null,
            borderRadius: const .all(.circular(6)),
            child: Column(
              spacing: 5,
              crossAxisAlignment: .stretch,
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    AspectRatio(
                      aspectRatio: 1,
                      child: LayoutBuilder(
                        builder: (context, constraints) => NetworkImgLayer(
                          src: opt.imgUrl,
                          width: constraints.maxWidth,
                          height: constraints.maxHeight,
                          borderRadius: const .vertical(top: .circular(6)),
                        ),
                      ),
                    ),
                    if (_enabled || selected)
                      Positioned(
                        right: 4,
                        top: 4,
                        width: 20,
                        height: 20,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: selected
                                ? colorScheme.primaryContainer
                                : null,
                            border: selected
                                ? null
                                : Border.all(
                                    color: colorScheme.primaryContainer,
                                  ),
                          ),
                          child: selected
                              ? Icon(
                                  size: 15,
                                  Icons.check_rounded,
                                  color: colorScheme.onPrimaryContainer,
                                )
                              : null,
                        ),
                      ),
                    if (_showPercentage) ...[
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: -1,
                        child: LinearProgressIndicator(
                          value: _percentage[index],
                        ),
                      ),
                      PBadge(
                        right: 6,
                        bottom: 8,
                        type: PBadgeType.primary,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 3,
                          vertical: 1,
                        ),
                        text:
                            '${(_percentage[index] * 100).toStringAsFixed(0)}%',
                      ),
                    ],
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 5),
                  child: Text(
                    opt.optDesc ?? '',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 13),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildOptions(int index) {
    return SignalBuilder(
      builder: (context) {
        final opt = _voteInfo.options[index];
        final selected = groupValue.contains(opt.optIdx);
        return PercentageChip(
          label: opt.optDesc ?? '',
          percentage: _showPercentage ? _percentage[index] : null,
          selected: selected,
          onSelected: _toggle(opt),
        );
      },
    );
  }
}

class PercentageChip extends StatelessWidget {
  final String label;
  final double? percentage;
  final bool selected;
  final VoidCallback? onSelected;

  const PercentageChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onSelected,
    this.percentage,
  });

  static final EdgeInsets _padding = PlatformUtils.isMobile
      ? const .symmetric(horizontal: 12, vertical: 10)
      : const .symmetric(horizontal: 12, vertical: 8);

  @override
  Widget build(BuildContext context) {
    final colorScheme = ColorScheme.of(context);
    final fill = percentage ?? 0.0;
    const corners = BorderRadius.all(Radius.circular(8));
    return Semantics(
      selected: selected,
      child: Tooltip(
        message: label,
        child: Material(
          shape: RoundedRectangleBorder(
            borderRadius: corners,
            side: BorderSide(color: colorScheme.outlineVariant),
          ),
          color: selected ? colorScheme.secondaryContainer : null,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onSelected,
            borderRadius: corners,
            child: Stack(
              children: [
                Positioned.fill(
                  child: AnimatedFractionallySizedBox(
                    widthFactor: fill,
                    alignment: AlignmentDirectional.centerStart,
                    duration: AppMotion.duration(context),
                    curve: AppMotion.out,
                    child: ColoredBox(
                      color: selected
                          ? colorScheme.inversePrimary
                          : colorScheme.outlineVariant,
                    ),
                  ),
                ),
                Padding(
                  padding: _padding,
                  child: Row(
                    spacing: 8,
                    children: [
                      Expanded(
                        child: Row(
                          spacing: 4,
                          mainAxisSize: .min,
                          children: [
                            Flexible(
                              child: Text(
                                label,
                                maxLines: 1,
                                overflow: .ellipsis,
                              ),
                            ),
                            if (selected)
                              Icon(
                                Icons.check_circle,
                                size: 12,
                                color: colorScheme.onPrimaryContainer,
                              ),
                          ],
                        ),
                      ),
                      if (percentage != null)
                        Text('${(percentage! * 100).toStringAsFixed(0)}%'),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

Future<void> showVoteDialog(
  BuildContext context,
  int voteId, {
  int? dynamicId,
}) async {
  final owner = activeAccounts.captureMain();
  final voteInfo = await DynamicsHttp.voteInfo(voteId);
  if (context.mounted &&
      owner.current &&
      ModalRoute.isCurrentOf(context) != false) {
    if (voteInfo case Success(:final response)) {
      showAppDialog<void>(
        context: context,
        builder: (context) => Dialog(
          constraints: const BoxConstraints(minWidth: 280, maxWidth: 625),
          child: Padding(
            padding: const .all(24),
            child: VotePanel(
              voteInfo: response,
              onVote: (votes, anonymous) => DynamicsHttp.doVote(
                voteId: voteId,
                votes: votes.toList(),
                anonymous: anonymous,
                dynamicId: dynamicId,
              ),
            ),
          ),
        ),
      );
    } else {
      voteInfo.toast();
    }
  }
}
