import { defineConfig } from 'vite-plus'
import type { OxfmtConfig } from 'vite-plus/fmt'
import type { OxlintConfig } from 'vite-plus/lint'

import fmt from './.oxfmtrc.json' with { type: 'json' }
import lint from './.oxlintrc.json' with { type: 'json' }

export default defineConfig({
  staged: { '*': ['vp exec cspell --no-must-find-files', 'vp check --fix'] },
  fmt: { ...fmt, vue: false } as OxfmtConfig,
  lint: lint as OxlintConfig,
  run: {
    cache: { tasks: true, scripts: false },
    tasks: {
      'releaser': {
        command: 'vp run --filter @pilinarafuture/releaser build',
        cache: { output: ['packages/releaser/dist/**'] },
      },
      'release:preview': {
        command: 'vp exec rlr branch promote preview',
        dependsOn: ['releaser'],
        cache: false,
      },
      'release:stable': {
        command: 'vp exec rlr branch promote stable',
        dependsOn: ['releaser'],
        cache: false,
      },
    },
  },
})