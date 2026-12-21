import { createReleaseNameTemplate, defineConfig } from '@pilinarafuture/releaser'

import pkg from './package.json' with { type: 'json' }
export const releaseBranches = ['main', { name: 'next', channel: 'next', prerelease: 'next' }]

interface NoteEntry {
  scope?: string
  subject?: string
  header?: string
  references?: { owner?: string; repository?: string; prefix: string; issue: string }[]
}

function deduplicateNotes(context: { commitGroups: { commits: NoteEntry[] }[] }) {
  for (const group of context.commitGroups) {
    const seen = new Set<string>()
    group.commits = group.commits.filter(({ scope, subject, header, references }) => {
      const issues = references?.map(({ owner, repository, prefix, issue }) => [
        owner,
        repository,
        prefix,
        issue,
      ])
      const key = JSON.stringify([scope, subject ?? header, issues])
      if (seen.has(key)) return false
      seen.add(key)
      return true
    })
  }
  return context
}

export default defineConfig({
  branches: releaseBranches,
  repositoryUrl: pkg.repository.url,
  tagFormat: '${version}',
  plugins: [
    ['@semantic-release/commit-analyzer', { preset: 'angular' }],
    [
      '@semantic-release/release-notes-generator',
      { preset: 'angular', writerOpts: { finalizeContext: deduplicateNotes } },
    ],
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