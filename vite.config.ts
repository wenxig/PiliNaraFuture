import { existsSync } from 'node:fs'

import { defineConfig } from 'vite-plus'
import type { OxfmtConfig } from 'vite-plus/fmt'
import type { OxlintConfig } from 'vite-plus/lint'

import fmt from './.oxfmtrc.json' with { type: 'json' }
import lint from './.oxlintrc.json' with { type: 'json' }

const desktopDevices: Partial<Record<NodeJS.Platform, string>> = {
  darwin: 'macos',
  linux: 'linux',
  win32: 'windows',
}
const desktopDevice = desktopDevices[process.platform]
const flutterSdk =
  process.platform === 'win32'
    ? './.fvm/flutter_sdk/bin/flutter.bat'
    : './.fvm/flutter_sdk/bin/flutter'
const flutter = existsSync(new URL(flutterSdk, import.meta.url)) ? flutterSdk : 'flutter'
const dart = flutter.replace(/flutter(\.bat)?$/, 'dart$1')

export default defineConfig({
  staged: { '*': ['vp exec cspell --no-must-find-files', 'vp check --fix'] },
  fmt: { ...fmt, vue: false } as OxfmtConfig,
  lint: lint as OxlintConfig,
  run: {
    cache: { tasks: true, scripts: false },
    tasks: {
      ...(desktopDevice && {
        dev: {
          command: `${flutter} run -d ${desktopDevice} --debug`,
          dependsOn: ['grpc'],
          cache: false,
        },
      }),
      'grpc': {
        command: `${flutter} pub get && ${dart} --packages=.dart_tool/package_config.json tool/grpc/generate.dart`,
        cache: false,
      },
      'build': {
        command: `${dart} tool/build.dart all`,
        cache: false,
      },
      'build:web': {
        command: `${dart} tool/build.dart web`,
        cache: false,
      },
      'releaser': {
        command: 'vp run --filter @pilinarafuture/releaser build',
        cache: { output: ['packages/releaser/dist/**'] },
      },
      'release:preview:check': {
        command: 'vp exec rlr branch promote preview --dry-run',
        dependsOn: ['releaser'],
        cache: false,
      },
      'release:preview': {
        command: 'vp exec rlr branch promote preview',
        dependsOn: ['releaser'],
        cache: false,
      },
      'release:stable:check': {
        command: 'vp exec rlr branch promote stable --dry-run',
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