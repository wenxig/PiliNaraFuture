import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/motion/tokens.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/model_hot_video_item.dart';
import 'package:pilinarafuture/plugin/pl_player/widgets/related_picker.dart';

class EndScreenLayout extends StatelessWidget {
  const EndScreenLayout({
    super.key,
    required this.onExit,
    required this.onDismiss,
    required this.author,
    required this.actions,
    required this.items,
    required this.onSelect,
  });
  final VoidCallback onExit;
  final VoidCallback onDismiss;
  final Widget author;
  final Widget actions;
  final List<HotVideoItemModel> items;
  final ValueChanged<HotVideoItemModel> onSelect;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, size) {
      final wide = size.maxWidth >= 600;
      final height = (size.maxHeight * .25).clamp(82.0, 144.0);
      final buttons = FittedBox(fit: BoxFit.scaleDown, child: actions);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          IconButton(
            onPressed: onExit,
            tooltip: MaterialLocalizations.of(context).backButtonTooltip,
            icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white),
          ),
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: wide
                        ? Row(
                            children: [
                              Expanded(flex: 2, child: author),
                              Expanded(flex: 3, child: buttons),
                            ],
                          )
                        : Column(spacing: 14, children: [author, buttons]),
                  ),
                  if (items.isNotEmpty) ...[
                    Padding(
                      padding: EdgeInsets.fromLTRB(
                        20,
                        (size.maxHeight * .08).clamp(12, 48),
                        20,
                        10,
                      ),
                      child: Text(
                        tr('video.tab.related'),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 17,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    TweenAnimationBuilder<double>(
                      tween: Tween(
                        begin: MediaQuery.disableAnimationsOf(context)
                            ? 0.0
                            : 1.0,
                        end: 0,
                      ),
                      duration: AppMotion.duration(
                        context,
                        const Duration(milliseconds: 320),
                      ),
                      curve: Curves.easeOutQuart,
                      builder: (_, offset, child) => FractionalTranslation(
                        translation: Offset(offset, 0),
                        child: child,
                      ),
                      child: RelatedStrip(
                        items: items,
                        height: height,
                        detailed: true,
                        onSelect: onSelect,
                        onDismiss: onDismiss,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      );
    },
  );
}
