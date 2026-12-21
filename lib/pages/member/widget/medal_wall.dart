import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/common/assets.dart';
import 'package:pilinarafuture/common/widgets/image/network_img_layer.dart';
import 'package:pilinarafuture/common/widgets/pendant_avatar.dart';
import 'package:pilinarafuture/models_new/live/live_medal_wall/data.dart';
import 'package:pilinarafuture/pages/member/widget/medal_widget.dart';
import 'package:pilinarafuture/utils/app_scheme.dart';
import 'package:pilinarafuture/utils/extension/num_ext.dart';
import 'package:pilinarafuture/utils/extension/theme_ext.dart';
import 'package:material_ui/material_ui.dart';

class MedalWall extends StatelessWidget {
  const MedalWall({super.key, required this.response});

  final MedalWallData response;

  @override
  Widget build(BuildContext context) {
    final colorScheme = ColorScheme.of(context);
    return AlertDialog(
      clipBehavior: .hardEdge,
      title: Text(tr('pages.member.widget.medal_wall.text_db308ee3')),
      contentPadding: const .symmetric(vertical: 16),
      constraints: const BoxConstraints.tightFor(width: 380),
      content: CustomScrollView(
        shrinkWrap: true,
        slivers: [
          SliverToBoxAdapter(
            child: Center(
              child: NetworkImgLayer(
                src: response.icon,
                width: 50,
                height: 50,
                type: .avatar,
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const .only(top: 5),
              child: Center(child: Text(response.name!)),
            ),
          ),
          SliverToBoxAdapter(
            child: Center(
              child: Padding(
                padding: const .only(top: 5, bottom: 8),
                child: Text.rich(
                  style: TextStyle(fontSize: 12, color: colorScheme.outline),
                  TextSpan(
                    children: [
                      TextSpan(
                        text: tr(
                          'pages.member.widget.medal_wall.text_eb5b126b',
                        ),
                      ),
                      TextSpan(
                        text: response.count.toString(),
                        style: TextStyle(
                          fontSize: 13,
                          color: colorScheme.primary,
                        ),
                      ),
                      TextSpan(
                        text: tr(
                          'pages.member.widget.medal_wall.text_614bbf98',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          SliverList.builder(
            itemCount: response.list!.length,
            itemBuilder: (context, index) {
              final item = response.list![index];
              final uinfoMedal = item.uinfoMedal!;
              final isLiving = item.liveStatus == 1;
              return ListTile(
                onTap: () {
                  if (isLiving) {
                    PiliScheme.routePushFromUrl(item.link!);
                  } else {
                    nav.space(uinfoMedal.ruid, preventDuplicates: false);
                  }
                },
                visualDensity: .comfortable,
                leading: PendantAvatar(
                  item.targetIcon,
                  size: 38,
                  officialType: switch (item.official) {
                    1 => 0,
                    2 => 1,
                    _ => null,
                  },
                  onTap: isLiving
                      ? () =>
                            nav.space(uinfoMedal.ruid, preventDuplicates: false)
                      : null,
                ),
                title: Row(
                  children: [
                    Flexible(
                      child: Text(
                        item.targetName!,
                        maxLines: 1,
                        overflow: .ellipsis,
                        style: const TextStyle(height: 1, fontSize: 14),
                      ),
                    ),
                    if (isLiving)
                      Padding(
                        padding: const .only(left: 4),
                        child: Image.asset(
                          Assets.livingChart,
                          height: 16,
                          cacheHeight: 16.cacheSize(context),
                          color: colorScheme.primary,
                        ),
                      ),
                    Padding(
                      padding: const .only(left: 8),
                      child: MedalWidget.fromMedalInfo(medal: uinfoMedal),
                    ),
                  ],
                ),
                trailing: item.medalInfo!.wearingStatus == 1
                    ? Container(
                        padding: const .symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          borderRadius: const .all(.circular(3)),
                          color: colorScheme.btnColor,
                        ),
                        child: Text(
                          tr('pages.member.widget.medal_wall.text_c8f7ce4b'),
                          style: TextStyle(
                            height: 1,
                            fontSize: 10,
                            color: Colors.white,
                          ),
                          strutStyle: StrutStyle(
                            height: 1,
                            leading: 0,
                            fontSize: 10,
                          ),
                        ),
                      )
                    : null,
              );
            },
          ),
        ],
      ),
    );
  }
}
