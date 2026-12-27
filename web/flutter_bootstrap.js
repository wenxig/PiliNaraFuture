{{flutter_js}}
{{flutter_build_config}}

if (window.piliEmbeddedMain) {
  _flutter.buildConfig.builds[0].mainJsPath = window.piliEmbeddedMain
}

_flutter.loader.load({
  config: {
    canvasKitVariant: window.piliEmbeddedMain ? 'full' : 'auto',
    canvasKitBaseUrl: new URL('canvaskit/', document.baseURI).href,
    fontFallbackBaseUrl: new URL('assets/fonts/', document.baseURI).href,
  },
})
