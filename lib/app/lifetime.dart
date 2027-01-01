import 'package:flutter/widgets.dart';

import 'package:pilinarafuture/app/platform_links.dart';
import 'package:pilinarafuture/app/playback.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/features/diagnostics/data/logs.dart';
import 'package:pilinarafuture/features/replies/application/filter.dart';
import 'package:pilinarafuture/features/uploads/application/session.dart';
import 'package:pilinarafuture/features/uploads/data/creative_upload.dart';
import 'package:pilinarafuture/http/client.dart';
import 'package:pilinarafuture/http/network_proxy.dart';
import 'package:pilinarafuture/observability/performance.dart';
import 'package:pilinarafuture/platform/desktop/window_controller.dart';
import 'package:pilinarafuture/platform/environment.dart';
import 'package:pilinarafuture/playback/media_system.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/runtime/app_host.dart';
import 'package:pilinarafuture/runtime/feature_scope.dart';
import 'package:pilinarafuture/runtime/lifetime.dart';
import 'package:pilinarafuture/services/danmaku/session.dart';
import 'package:pilinarafuture/services/logger.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/storage/local_storage.dart';
import 'package:pilinarafuture/utils/desktop/tray_controller.dart';
import 'package:pilinarafuture/utils/device_utils.dart';
import 'package:pilinarafuture/utils/write_buffer.dart';

AppHost hostApplication({
  required Widget child,
  required KeyEventResult Function(KeyEvent) keyHandler,
  required LifecycleTask stopDownloads,
}) {
  final log = prefs.read(K.enableLog);
  final desktop = PlatformUtils.isDesktop;
  final links = PlatformLinks(nav.links);
  final uploads = VideoUploads(const CreativeUpload().upload, activeAccounts);
  final lifetime = AppLifetime(
    flush: () async {
      await CoalescingWriter.flushAll();
      await appStorage.flushPreferences();
    },
    resume: () async {
      if (NetworkProxy.current.mode == .system) {
        await networkSession.refreshProxy();
      }
    },
    release: {
      'keys': () =>
          FocusManager.instance.removeEarlyKeyEventHandler(keyHandler),
      'timer': playbackTimer.close,
      if (PlatformUtils.isMobile) 'pictureInPicture': disconnectMobilePlayer,
      if (mediaSystem case final media?) 'media': media.close,
      'links': links.close,
      if (desktop) ...{
        'tray': TrayController.instance.dispose,
        'window': WindowController.instance.dispose,
      },
      'uploads': uploads.close,
      'downloads': stopDownloads,
      'archive': archiveSession.close,
      'replies': ReplyFilter.shutdown,
      'network': networkSession.close,
      'proxy': NetworkProxy.close,
      'recording': appPerformance.stop,
      'writes': CoalescingWriter.flushAll,
      if (desktop) 'compact': appStorage.compact,
      'storage': appStorage.close,
      'logs': diagnosticLog.flush,
    },
    exit: DeviceUtils.exitApp,
    onFailure: (step, type) => LoggerUtils.recordDiagnostic('应用生命周期操作失败', {
      'step': step,
      'errorType': type.toString(),
    }, enabled: log),
  );
  return AppHost(
    key: ObjectKey(lifetime),
    lifetime: lifetime,
    onLifecycle: PlatformUtils.isMobile ? mobilePlaybackLifecycle : null,
    onAttach: () {
      // Include ESC from hardware keyboards on phones and tablets.
      FocusManager.instance.addEarlyKeyEventHandler(keyHandler);
      connectPlaybackTimer(lifetime.quit);
      if (desktop) {
        final window = WindowController.instance;
        final tray = TrayController.instance;
        connectDesktopPlayer(
          window,
          quit: lifetime.quit,
          hasTray: tray.showTrayIcon,
        );
        tray.init(
          onQuit: lifetime.quit,
          onShow: window.show,
          onToggle: window.toggleVisibility,
        );
      }
      if (!PlatformUtils.isMacOS) links.start();
    },
    child: FeatureScope(value: uploads, child: child),
  );
}
