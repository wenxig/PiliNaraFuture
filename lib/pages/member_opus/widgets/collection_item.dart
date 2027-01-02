import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/widgets/image/network_img_layer.dart';
import 'package:pilinarafuture/design/motion/disclosure.dart';
import 'package:pilinarafuture/design/press_target.dart';
import 'package:pilinarafuture/design/style.dart';
import 'package:pilinarafuture/grpc/bilibili/app/dynamic/v2.pb.dart'
    show SectionOpusCollection, OpusCollectionWithCover;
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/pages/member_opus/widgets/opus_grid.dart';
import 'package:pilinarafuture/router/navigation.dart';

const double _kOpusChildRatio = 0.85;
const _kGridDelegate = OpusGridDelegate(
  maxCrossAxisExtent: 144,
  mainAxisSpacing: Style.safeSpace,
  crossAxisSpacing: Style.safeSpace,
  childAspectRatio: _kOpusChildRatio,
  mainAxisExtent: 48,
);

class CollectionSection extends StatefulWidget {
  const CollectionSection({
    super.key,
    required this.onCollapse,
    required this.collection,
  });

  final VoidCallback onCollapse;
  final SectionOpusCollection collection;

  @override
  State<CollectionSection> createState() => _CollectionSectionState();
}

class _CollectionSectionState extends State<CollectionSection> {
  late bool _expanded = widget.collection.expand;

  @override
  void didUpdateWidget(CollectionSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(widget.collection, oldWidget.collection)) {
      _expanded = widget.collection.expand;
    }
  }

  @override
  Widget build(BuildContext context) {
    final collection = widget.collection;
    final allCollections = collection.allCollections;
    final outline = ColorScheme.of(context).outline;
    final length = allCollections.length;
    return LayoutBuilder(
      builder: (_, constraints) {
        final opusGridInfo = _kGridDelegate.calcCrossAxisCount(constraints);
        final count = opusGridInfo.crossAxisCount;
        final Widget footer;
        if (count < length) {
          footer = Padding(
            padding: const .only(bottom: 12),
            child: DecoratedBox(
              decoration: BoxDecoration(
                border: Border(
                  bottom: BorderSide(color: outline.withValues(alpha: 0.1)),
                ),
              ),
              child: PressTarget(
                behavior: .translucent,
                onTap: () {
                  setState(() => _expanded = !_expanded);
                  if (!_expanded) widget.onCollapse();
                },
                child: Padding(
                  padding: const .symmetric(vertical: 12),
                  child: Center(
                    child: Text(
                      tr(
                        'pages.member_opus.widgets.collection_item.text_39f05fb1',
                        [
                          _expanded
                              ? tr(
                                  'pages.member_opus.widgets.collection_item.argument_afd4b783',
                                )
                              : tr(
                                  'pages.member_opus.widgets.collection_item.argument_00bd3960',
                                ),
                        ],
                      ),
                      style: TextStyle(fontSize: 13, color: outline),
                    ),
                  ),
                ),
              ),
            ),
          );
        } else {
          footer = Divider(
            height: 24,
            thickness: 1,
            color: outline.withValues(alpha: 0.1),
          );
        }
        Widget grid(Iterable<OpusCollectionWithCover> items) => OpusGridBuilder(
          gridDelegate: _kGridDelegate,
          builder: (_, _) => items.map(OpusCollectionItem.new).toList(),
        );
        return Column(
          children: [
            grid(allCollections.take(count)),
            if (length > count)
              ListMorph(
                open: _expanded,
                child: Padding(
                  padding: const EdgeInsets.only(top: Style.safeSpace),
                  child: grid(allCollections.skip(count)),
                ),
              ),
            footer,
          ],
        );
      },
    );
  }
}

class OpusCollectionItem extends StatelessWidget {
  const OpusCollectionItem(this.item, {super.key});

  final OpusCollectionWithCover item;

  @override
  Widget build(BuildContext context) {
    return Card(
      shape: const RoundedRectangleBorder(borderRadius: Style.borderRadius6),
      child: InkWell(
        borderRadius: Style.borderRadius6,
        onTap: () => nav.open<void>(
          RouteId.articleList,
          parameters: {'id': item.collectionInfo.collectionId.toString()},
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AspectRatio(
              aspectRatio: _kOpusChildRatio,
              child: LayoutBuilder(
                builder: (context, boxConstraints) {
                  return Stack(
                    clipBehavior: .none,
                    children: [
                      NetworkImgLayer(
                        src: item.coverPic,
                        width: boxConstraints.maxWidth,
                        height: boxConstraints.maxHeight,
                        borderRadius: const .vertical(top: .circular(6)),
                      ),
                      Positioned(
                        left: 0,
                        bottom: 0,
                        right: 0,
                        child: Container(
                          padding: const .only(left: 8, top: 8, bottom: 4),
                          decoration: const BoxDecoration(
                            gradient: LinearGradient(
                              begin: .bottomCenter,
                              end: .topCenter,
                              colors: [Colors.black54, Colors.transparent],
                            ),
                          ),
                          child: Text(
                            item.coverBottomText.text,
                            style: const TextStyle(
                              fontSize: 12,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
            Expanded(
              child: Padding(
                padding: const .fromLTRB(4, 5, 0, 0),
                child: Text(
                  item.collectionInfo.title.texts.map((e) => e.text).join(),
                  maxLines: 1,
                  overflow: .ellipsis,
                  style: const TextStyle(fontSize: 13),
                ),
              ),
            ),
            Padding(
              padding: const .fromLTRB(4, 0, 4, 4),
              child: Text(
                item.subTitleText,
                maxLines: 1,
                overflow: .ellipsis,
                style: TextStyle(
                  letterSpacing: 0.3,
                  fontSize: 12,
                  color: ColorScheme.of(context).outline,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
