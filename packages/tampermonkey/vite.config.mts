import monkey from 'vite-plugin-monkey'
import { defineConfig } from 'vite-plus'
import packageJson from './package.json' with { type: 'json' }

const app = new URL(process.env.PILI_WEB_URL ?? 'http://127.0.0.1:8765/index.html')
if (app.protocol !== 'https:' && !(app.protocol === 'http:' && ['127.0.0.1', 'localhost'].includes(app.hostname))) {
  throw new Error('PILI_WEB_URL 需要使用 HTTPS 或本机 HTTP 地址')
}

export default defineConfig({
  define: { __PILI_WEB_URL__: JSON.stringify(app.href) },
  plugins: [monkey({
    entry: 'src/index.ts',
    userscript: {
      name: 'PiliNaraFuture',
      version: process.env.RELEASE_VERSION ?? packageJson.version,
      match: ['https://bilibili.com/*', 'https://www.bilibili.com/*', `${app.protocol}//${app.hostname}${app.pathname}*`],
      connect: ['bilibili.com', 'hdslb.com', 'bilivideo.com'],
      'run-at': 'document-start',
      noframes: true,
    },
  })],
  run: { tasks: { build: { command: 'vp build', cache: false } } },
})
