import webExtension from 'vite-plugin-web-extension'
import { lazyPlugins, defineConfig } from 'vite-plus'

export default defineConfig({
  plugins: lazyPlugins(async () => [webExtension({ browser: process.env.TARGET || 'chrome' })]),
  run: {
    tasks: {
      'build:chrome': { command: 'vp build --target chrome' },
      'build:firefox': { command: 'vp build --target firefox' },
    },
  },
})