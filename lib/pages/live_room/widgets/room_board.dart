import 'package:material_ui/material_ui.dart';
import 'package:pilinarafuture/common/widgets/pendant_avatar.dart';
import 'package:pilinarafuture/http/live.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models_new/live/room_board.dart';
import 'package:pilinarafuture/models_new/live/live_room_info_h5/room_info.dart';
import 'package:pilinarafuture/utils/color_utils.dart';
import 'package:pilinarafuture/utils/num_utils.dart';

class RoomBoardPanel extends StatefulWidget {
  const RoomBoardPanel({
    super.key,
    required this.board,
    required this.room,
    required this.roomId,
    required this.views,
  });
  final RoomBoard board;
  final RoomInfo room;
  final int roomId;
  final List<RoomEntry> views;

  @override
  State<RoomBoardPanel> createState() => _RoomBoardPanelState();
}

class _RoomBoardPanelState extends State<RoomBoardPanel> {
  late RoomBoard board = widget.board;
  bool local = false;
  late Future<RoomBoardData> data = load();

  Future<RoomBoardData> load() => board == RoomBoard.views
      ? Future.value(RoomBoardData(widget.views, const []))
      : LiveHttp.roomBoard(board, widget.roomId, widget.room.uid!);

  void reload() => setState(() => data = load());

  @override
  Widget build(BuildContext context) => Column(
    children: [
      if (board != RoomBoard.views)
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            spacing: 10,
            children: [
              if (board == RoomBoard.popular) ...[
                ChoiceChip(
                  label: Text(tr('models.rankType.all')),
                  selected: !local,
                  onSelected: (_) => setState(() => local = false),
                ),
                if (widget.room.parentAreaName case final area?
                    when area.isNotEmpty)
                  ChoiceChip(
                    label: Text(area),
                    selected: local,
                    onSelected: (_) => setState(() => local = true),
                  ),
              ] else
                for (final option in [RoomBoard.hot, RoomBoard.newcomers])
                  ChoiceChip(
                    label: Text(
                      tr(
                        option == RoomBoard.hot
                            ? 'live.top50'
                            : 'live.newcomers',
                      ),
                    ),
                    selected: board == option,
                    onSelected: (_) {
                      if (board == option) return;
                      board = option;
                      reload();
                    },
                  ),
            ],
          ),
        ),
      Expanded(
        child: FutureBuilder(
          future: data,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator());
            }
            if (!snapshot.hasData) {
              return Center(
                child: TextButton.icon(
                  onPressed: reload,
                  icon: const Icon(Icons.refresh),
                  label: Text(
                    tr('pages.live_room.fans_medal.view.text_b8784c8d'),
                  ),
                ),
              );
            }
            final result = snapshot.requireData;
            final rows = local
                ? result.entries
                      .where((e) => e.parentAreaId == widget.room.parentAreaId)
                      .toList()
                : result.entries;
            final previous = local ? const <RoomEntry>[] : result.previous;
            final offset = previous.isEmpty ? 0 : 1;
            if (rows.isEmpty) {
              return Center(
                child: Text(tr(local ? 'live.noArea' : 'live.empty')),
              );
            }
            return ListView.builder(
              key: ValueKey((board, local)),
              padding: const EdgeInsets.symmetric(vertical: 8),
              itemCount: rows.length + offset,
              itemBuilder: (context, index) {
                if (index < offset) return _previous(previous);
                final item = rows[index - offset];
                return ListTile(
                  onTap: item.roomId > 0
                      ? () => Navigator.pop(context, item)
                      : null,
                  leading: Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: 10,
                    children: [
                      if (item.rank case final rank?)
                        SizedBox(
                          width: 30,
                          child: Text(
                            '$rank',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 17,
                              color: ColourUtils.index2Color(
                                rank - 1,
                                ColorScheme.of(context).outline,
                              ),
                            ),
                          ),
                        ),
                      PendantAvatar(item.face, mid: item.uid, size: 42),
                    ],
                  ),
                  title: Text(
                    item.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: item.area == null ? null : Text(item.area!),
                  trailing: item.score == null
                      ? const Icon(Icons.chevron_right)
                      : Text(NumUtils.numFormat(item.score!)),
                );
              },
            );
          },
        ),
      ),
    ],
  );

  Widget _previous(List<RoomEntry> previous) => Container(
    margin: const EdgeInsets.fromLTRB(14, 0, 14, 10),
    padding: const EdgeInsets.symmetric(vertical: 10),
    decoration: BoxDecoration(
      color: ColorScheme.of(context).secondaryContainer.withValues(alpha: .45),
      borderRadius: BorderRadius.circular(18),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Text(
            tr('live.previous'),
            style: Theme.of(context).textTheme.labelLarge,
          ),
        ),
        SizedBox(
          height: 76,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: previous.length,
            itemExtent: 100,
            itemBuilder: (context, index) {
              final item = previous[index];
              return InkWell(
                onTap: item.roomId > 0
                    ? () => Navigator.pop(context, item)
                    : null,
                child: Column(
                  spacing: 6,
                  children: [
                    PendantAvatar(item.face, mid: item.uid, size: 38),
                    Text(
                      item.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    ),
  );
}
