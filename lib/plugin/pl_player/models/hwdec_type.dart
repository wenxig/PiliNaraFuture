// mpv --hwdec=help
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/utils/platform_utils.dart';

import 'package:flutter/foundation.dart' show kDebugMode;

enum HwDecType {
  no('no', 'player.decoder.no'),
  auto('auto', 'player.decoder.auto'),
  autoSafe('auto-safe', 'player.decoder.autoSafe'),
  autoCopy('auto-copy', 'player.decoder.autoCopy'),
  d3d12va('d3d12va', 'player.decoder.d3d12va'),
  d3d12vaCopy('d3d12va-copy', 'player.decoder.d3d12vaCopy'),
  d3d11va('d3d11va', 'player.decoder.d3d11va'),
  d3d11vaCopy('d3d11va-copy', 'player.decoder.d3d11vaCopy'),
  dxva2('dxva2', 'player.decoder.dxva2'),
  dxva2Copy('dxva2-copy', 'player.decoder.dxva2Copy'),
  videotoolbox('videotoolbox', 'player.decoder.videotoolbox'),
  videotoolboxCopy('videotoolbox-copy', 'player.decoder.videotoolboxCopy'),
  vaapi('vaapi', 'player.decoder.vaapi'),
  vaapiCopy('vaapi-copy', 'player.decoder.vaapiCopy'),
  nvdec('nvdec', 'player.decoder.nvdec'),
  nvdecCopy('nvdec-copy', 'player.decoder.nvdecCopy'),
  drm('drm', 'player.decoder.drm'),
  drmCopy('drm-copy', 'player.decoder.drmCopy'),
  vulkan('vulkan', 'player.decoder.vulkan'),
  vulkanCopy('vulkan-copy', 'player.decoder.vulkanCopy'),
  vdpau('vdpau', 'player.decoder.vdpau'),
  vdpauCopy('vdpau-copy', 'player.decoder.vdpauCopy'),
  mediacodec('mediacodec', 'player.decoder.mediacodec'),
  mediacodecCopy('mediacodec-copy', 'player.decoder.mediacodecCopy'),
  cuda('cuda', 'player.decoder.cuda'),
  cudaCopy('cuda-copy', 'player.decoder.cudaCopy'),
  crystalhd('crystalhd', 'player.decoder.crystalhd'),
  rkmpp('rkmpp', 'player.decoder.rkmpp'),
  amf('amf', 'player.decoder.amf'),
  amfCopy('amf-copy', 'player.decoder.amfCopy'),
  qsv('qsv', 'player.decoder.qsv'),
  qsvCopy('qsv-copy', 'player.decoder.qsvCopy');

  final String hwdec;
  String get desc => tr(_descKey);
  final String _descKey;
  const HwDecType(this.hwdec, this._descKey);

  static final String kHwdec = PlatformUtils.isAndroid
      ? kDebugMode
            ? autoSafe.hwdec
            : [mediacodec.hwdec, autoSafe.hwdec].join(',')
      : auto.hwdec;
}
