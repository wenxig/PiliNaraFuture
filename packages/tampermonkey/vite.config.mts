import { readdirSync, readFileSync } from 'node:fs'
import { fileURLToPath } from 'node:url'
import { join, relative } from 'node:path'
import { encode91, decode91, alphabet } from './base91.mts'
import { brotliCompressSync, constants, gzipSync } from 'node:zlib'
import monkey from 'vite-plugin-monkey'
import { defineConfig } from 'vite-plus'
import packageJson from './package.json' with { type: 'json' }

function bundleWeb(brotli: boolean) {
  const root = fileURLToPath(new URL('../../build/web/', import.meta.url))
  const files = [
    'main.dart.js', 'transport.js', 'flutter_bootstrap.js', 'sqlite3.wasm',
    'canvaskit/canvaskit.js', 'canvaskit/canvaskit.wasm', 'version.json',
    ...readdirSync(join(root, 'assets'), { recursive: true, withFileTypes: true })
      .filter(entry => entry.isFile())
      .map(entry => relative(root, join(entry.parentPath, entry.name)).replaceAll('\\', '/')),
  ]
  return Object.fromEntries(files.map(path => {
    let data = readFileSync(join(root, path))
    // Give Flutter's default family local CJK glyphs before it requests Noto subsets.
    if (path === 'assets/FontManifest.json') {
      const manifest: { family: string, fonts: { asset: string }[] }[] = JSON.parse(data.toString())
      const roboto = manifest.find(font => font.family === 'Roboto')
      const cjk = manifest.find(font => font.family === 'LXGWNeoXiHeiPlus')
      if (roboto && cjk) roboto.fonts = cjk.fonts
      data = Buffer.from(JSON.stringify(manifest))
    }
    if (path === 'flutter_bootstrap.js' && !data.includes('piliEmbeddedMain')) {
      throw new Error('请先运行 vp run build:web 更新 Flutter 启动脚本')
    }
    if (!data.length) throw new Error(`Empty Web asset: ${path}`)
    if (brotli) {
      const compressed = brotliCompressSync(data, { params: { [constants.BROTLI_PARAM_QUALITY]: 9 } })
      return [path, encode91(compressed)]
    }
    return [path, gzipSync(data).toString('base64')]
  }))
}

export default defineConfig({
  publicDir: false,
  build: { target: 'esnext' },
  plugins: [{
    name: 'embed-flutter-web',
    apply: 'build',
    config(_, { mode }) {
      const brotli = mode === 'brotli'
      let payload = JSON.stringify(bundleWeb(brotli))
      if (brotli) {
        const root = new URL('./', import.meta.resolve('brotli-dec-wasm'))
        const js = readFileSync(new URL('pkg/brotli_dec_wasm.js', root), 'utf8')
        const license = readFileSync(new URL('LICENSE-MIT.txt', root), 'utf8')
        const wasm = readFileSync(new URL('pkg/brotli_dec_wasm_bg.wasm', root))
        payload += ',' + JSON.stringify({ js, license, wasm: encode91(wasm), alphabet }) + ',url=>import(url),' + decode91.toString()
      }
      return { define: { __WEB_FILES__: JSON.stringify(payload) } }
    },
  }, monkey({
    entry: 'src/index.ts',
    userscript: {
      name: 'PiliNaraFuture',
      version: process.env.RELEASE_VERSION ?? packageJson.version,
      match: ['https://bilibili.com/*', 'https://www.bilibili.com/*'],
      connect: ['bilibili.com', 'hdslb.com', 'bilivideo.com'],
      'run-at': 'document-start',
      noframes: true,
    },
  })],
  run: { tasks: {
    build: { command: 'vp build', cache: false },
    'build:brotli': { command: 'vp build --mode brotli --outDir dist/brotli', cache: false },
  } },
})
