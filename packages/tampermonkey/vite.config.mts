import monkey from 'vite-plugin-monkey'
import { lazyPlugins, defineConfig } from 'vite-plus'

import packageJson from './package.json' with { type: 'json' }

export default defineConfig({
  plugins: lazyPlugins(async () => [
    monkey({
      entry: 'src/index.ts',
      userscript: {
        name: 'PiliNaraFuture',
        version: packageJson.version,
        match: ['*://*.bilibili.com/'],
      },
    }),
  ]),
  run: { tasks: { build: { command: 'vp build' } } },
})