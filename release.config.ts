import angular from 'conventional-changelog-angular'
import { createReleaseNameTemplate, defineConfig } from '@pilinarafuture/releaser'

import pkg from './package.json' with { type: 'json' }
export const releaseBranches = ['main', { name: 'next', channel: 'next', prerelease: 'next' }]

const { writer } = angular() as {
  writer: { transform: (commit: { type: string }, context: unknown) => NoteEntry | undefined }
}
const groupOrder = ['Features', 'Bug Fixes', 'Performance Improvements', 'Code Refactoring']

function transformNote(commit: { type: string }, context: unknown) {
  if (commit.type === 'pref') return writer.transform({ ...commit, type: 'perf' }, context)
  if (commit.type !== 'refactor') return writer.transform(commit, context)
  // Reuse Angular's formatting without dropping non-breaking refactors.
  const entry = writer.transform({ ...commit, type: 'feat' }, context)
  return entry && { ...entry, type: 'Code Refactoring' }
}

interface NoteEntry {
  scope?: string
  subject?: string
  header?: string
  references?: { owner?: string; repository?: string; prefix: string; issue: string }[]
}

function finalizeNotes(context: { commitGroups: { title: string; commits: NoteEntry[] }[] }) {
  const rank = ({ title }: { title: string }) => {
    const index = groupOrder.indexOf(title)
    return index < 0 ? groupOrder.length : index
  }
  context.commitGroups.sort((a, b) => rank(a) - rank(b))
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
      { preset: 'angular', writerOpts: { transform: transformNote, finalizeContext: finalizeNotes } },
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
