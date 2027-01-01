import 'package:material_ui/material_ui.dart' hide ListTile;

import 'package:pilinarafuture/common/widgets/flutter/list_tile.dart';
import 'package:pilinarafuture/common/widgets/flutter/refresh_indicator.dart';
import 'package:pilinarafuture/common/widgets/loading_widget/http_error.dart';
import 'package:pilinarafuture/common/widgets/scaffold/simple_scaffold.dart';
import 'package:pilinarafuture/common/widgets/view_sliver_safe_area.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models_new/login_devices/device.dart';
import 'package:pilinarafuture/pages/login_devices/controller.dart';
import 'package:pilinarafuture/presentation/load_view.dart';
import 'package:pilinarafuture/runtime/view_model.dart';
import 'package:pilinarafuture/utils/extension/widget_ext.dart';

class LoginDevicesPage extends StatefulWidget {
  const LoginDevicesPage({super.key});

  @override
  State<LoginDevicesPage> createState() => LoginDevicesPageState();
}

class LoginDevicesPageState extends State<LoginDevicesPage> with ModelOwner {
  late final _controller = own(LoginDevicesController());

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return SimpleScaffold(
      appBar: AppBar(title: Text(tr('pages.login_devices.view.text_cd438f5d'))),
      body: refreshIndicator(
        onRefresh: _controller.onRefresh,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            ViewSliverSafeArea(
              sliver: LoadView.sliver(
                source: _controller.loadingState,
                builder: (_, state) => _buildBody(colorScheme, state),
              ),
            ),
          ],
        ),
      ).constraintWidth(),
    );
  }

  Widget _buildBody(
    ColorScheme colorScheme,
    LoadingState<List<LoginDevice>?> loadingState,
  ) {
    switch (loadingState) {
      case Loading():
        return const SliverToBoxAdapter();
      case Success<List<LoginDevice>?>(:final response):
        if (response != null && response.isNotEmpty) {
          final divider = Divider(
            height: 1,
            color: colorScheme.outline.withValues(alpha: 0.1),
          );
          return SliverList.separated(
            itemBuilder: (context, index) {
              return _buildItem(colorScheme, response[index]);
            },
            itemCount: response.length,
            separatorBuilder: (_, _) => divider,
          );
        }
        return HttpError(onReload: _controller.onReload);
      case Failure(:final errMsg):
        return HttpError(errMsg: errMsg, onReload: _controller.onReload);
    }
  }

  Widget _buildItem(ColorScheme colorScheme, LoginDevice item) {
    final style = TextStyle(fontSize: 13, color: colorScheme.outline);
    return ListTile(
      dense: true,
      title: Text(item.deviceName ?? '', style: const TextStyle(fontSize: 14)),
      subtitle: Text('${item.latestLoginAt} ${item.source}', style: style),
      trailing: item.isCurrentDevice == true
          ? Text(tr('pages.login_devices.view.text_346450d5'), style: style)
          : null,
    );
  }
}
