import { access } from 'node:fs/promises'
import { fileURLToPath } from 'node:url'
import webExtension from 'vite-plugin-web-extension'
import { defineConfig } from 'vite-plus'

const app = new URL('../../build/web/', import.meta.url)

export default defineConfig(({ mode }) => {
  const browser = mode === 'firefox' ? 'firefox' : 'chrome'
  return {
    publicDir: fileURLToPath(app),
    build: { outDir: `dist/${browser}` },
    plugins: [
      {
        name: 'pilinarafuture-web-build',
        async buildStart() {
          for (const file of ['index.html', 'flutter_bootstrap.js', 'main.dart.js', 'canvaskit/canvaskit.wasm']) {
            await access(new URL(file, app)).catch(() => {
              throw new Error(`缺少 build/web/${file}，请先在仓库根目录运行 vp run build:web`)
            })
          }
        },
      },
      webExtension({ browser, skipManifestValidation: true }),
    ],
    run: {
      tasks: {
        'build:chrome': { command: 'vp build --mode chrome', cache: false },
        'build:firefox': { command: 'vp build --mode firefox', cache: false },
      },
    },
  }
})
