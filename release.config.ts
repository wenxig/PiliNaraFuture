import { createReleaseNameTemplate, defineConfig } from '@pilinarafuture/releaser'

import pkg from './package.json' with { type: 'json' }
export const releaseBranches = ['main', { name: 'next', channel: 'next', prerelease: 'next' }]

export default defineConfig({
  branches: releaseBranches,
  repositoryUrl: pkg.repository.url,
  tagFormat: '${version}',
  plugins: [
    ['@semantic-release/commit-analyzer', { preset: 'angular' }],
    ['@semantic-release/release-notes-generator', { preset: 'angular' }],
    ['@semantic-release/changelog', { changelogFile: 'CHANGELOG.md' }],
    [
      '@semantic-release/github',
      { assets: ['dist/release/*'], releaseNameTemplate: createReleaseNameTemplate() },
    ],
  ],
}).withCI({
  publishWorkspace: false,
  jsonVersionPaths: ['package.json', './packages/web-extension/package.json'],
  yamlVersionPaths: ['pubspec.yaml'],
})