import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/common/widgets/appbar/appbar.dart';
import 'package:pilinarafuture/common/widgets/flutter/pop_scope.dart';
import 'package:pilinarafuture/common/widgets/loading_widget/http_error.dart';
import 'package:pilinarafuture/common/widgets/scaffold/simple_scaffold.dart';
import 'package:pilinarafuture/common/widgets/view_insets_safe_area.dart';
import 'package:pilinarafuture/common/widgets/view_sliver_safe_area.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/search/presentation/input.dart';
import 'package:pilinarafuture/features/search/presentation/results.dart';
import 'package:pilinarafuture/pages/common/multi_select/base.dart';
import 'package:pilinarafuture/runtime/view_model.dart';

abstract class CommonSearchPageState<S extends StatefulWidget, R, T>
    extends State<S>
    with ModelOwner<S>, SearchInput<S> {
  SearchResults<R, T> get controller;

  @override
  void submit(String text) {
    if (text.isEmpty) return;
    if (controller case final MultiSelectBase selection) {
      selection.handleSelect();
    }
    controller.search(text);
  }

  @override
  void clearSearch() {
    if (controller case final MultiSelectBase selection) {
      selection.handleSelect();
    }
    controller.clearQuery();
  }

  List<Widget>? get extraActions => null;

  List<Widget>? get multiSelectActions => null;

  @override
  Widget build(BuildContext context) {
    if (controller case final MultiSelectBase multiCtr) {
      return SignalBuilder(
        builder: (_) {
          final enableMultiSelect = multiCtr.enableMultiSelect.value;
          return popScope(
            canPop: !enableMultiSelect,
            onPopInvokedWithResult: (didPop, result) {
              if (enableMultiSelect) {
                multiCtr.handleSelect();
              }
            },
            child: _build(true),
          );
        },
      );
    }
    return _build(false);
  }

  Widget _build(bool multiSelect) {
    return SimpleScaffold(
      appBar: _buildBar(multiSelect),
      body: ViewInsetsSafeArea(
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          controller: controller.scrollController,
          slivers: [
            ViewSliverSafeArea(
              sliver: SignalBuilder(
                builder: (_) => _buildBody(controller.loadingState.value),
              ),
            ),
          ],
        ),
      ),
    );
  }

  PreferredSizeWidget _buildBar(bool multiSelect) {
    final bar = searchAppBar(
      actions: extraActions,
      icon: Icons.search_outlined,
    );
    if (multiSelect) {
      return MultiSelectAppBarWidget(
        ctr: controller as RemovableSelection,
        actions: multiSelectActions,
        child: bar,
      );
    }
    return bar;
  }

  Widget _buildBody(LoadingState<List<T>?> loadingState) {
    return switch (loadingState) {
      Loading() => const HttpError(),
      Success(:final response) =>
        response != null && response.isNotEmpty
            ? buildList(response)
            : HttpError(onReload: controller.onReload),
      Failure(:final errMsg) => HttpError(
        errMsg: errMsg,
        onReload: controller.onReload,
      ),
    };
  }

  Widget buildList(List<T> list);
}
