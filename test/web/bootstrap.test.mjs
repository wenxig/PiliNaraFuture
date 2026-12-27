import assert from 'node:assert/strict'
import { readFileSync } from 'node:fs'
import { test } from 'node:test'
import { runInNewContext } from 'node:vm'

const bootstrap = readFileSync(new URL('../../web/flutter_bootstrap.js', import.meta.url), 'utf8')
  .replace('{{flutter_js}}', '')
  .replace('{{flutter_build_config}}', '')

for (const embedded of [false, true]) {
  test(embedded ? 'userscript loads embedded Dart and full CanvasKit' : 'regular Web keeps its Dart entry', () => {
    const build = { mainJsPath: 'main.dart.js' }
    const main = 'blob:https://www.bilibili.com/embedded'
    let config
    runInNewContext(bootstrap, {
      URL,
      window: embedded ? { piliEmbeddedMain: main } : {},
      document: { baseURI: 'https://www.bilibili.com/' },
      _flutter: {
        buildConfig: { builds: [build] },
        loader: { load(options) { config = options.config } },
      },
    })
    assert.equal(build.mainJsPath, embedded ? main : 'main.dart.js')
    assert.equal(config.canvasKitVariant, embedded ? 'full' : 'auto')
    assert.equal(config.canvasKitBaseUrl, 'https://www.bilibili.com/canvaskit/')
  })
}
