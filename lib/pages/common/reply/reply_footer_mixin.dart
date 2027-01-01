import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/common/widgets/loading_widget/http_error.dart';
import 'package:pilinarafuture/grpc/bilibili/main/community/reply/v1.pb.dart'
    show FoldCard;
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/pages/common/reply/fold/reply_fold_mixin.dart';

mixin ReplyFooterMixin<T extends StatefulWidget, R> on State<T> {
  late EdgeInsets padding;
  ColorScheme get colorScheme;
  BaseReplyFoldMixin<R> get controller;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    padding = MediaQuery.viewPaddingOf(context);
  }

  Widget buildFooter() => SignalBuilder(
    builder: (_) {
      final fold = controller.foldCard;
      if (fold != null) return _buildFoldItem(fold);
      if (controller.paginationError.value != null) {
        return Padding(
          padding: EdgeInsets.only(bottom: padding.bottom),
          child: SizedBox(
            height: 125,
            child: Center(
              child: TextButton.icon(
                onPressed: controller.onLoadMore,
                icon: const Icon(Icons.refresh),
                label: Text(tr('collection.retry')),
              ),
            ),
          ),
        );
      }
      controller.onLoadMore();
      return buildEndItem();
    },
  );

  Widget _buildFoldItem(FoldCard fold) {
    return Container(
      height: 125,
      alignment: .topCenter,
      margin: .only(bottom: padding.bottom),
      child: Material(
        type: .transparency,
        child: InkWell(
          onTap: controller.loadFoldList,
          child: SizedBox(
            width: .infinity,
            child: Padding(
              padding: const .symmetric(vertical: 12),
              child: Text(
                fold.bottomText,
                textAlign: .center,
                style: TextStyle(fontSize: 12, color: colorScheme.outline),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget buildEndItem() {
    return Container(
      height: 125,
      alignment: .center,
      margin: .only(bottom: padding.bottom),
      child: Text(
        controller.isEnd
            ? tr('pages.common.reply.reply_footer_mixin.text_cbbea4cf')
            : tr('pages.common.reply.reply_footer_mixin.text_9dc0825f'),
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 12, color: colorScheme.outline),
      ),
    );
  }

  Widget emptyWidget() {
    return HttpError(
      errMsg: tr('pages.common.reply.reply_footer_mixin.errmsg_42784f50'),
      onReload: controller.onReload,
    );
  }
}
