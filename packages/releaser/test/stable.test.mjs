import assert from 'node:assert/strict'
import { execFileSync } from 'node:child_process'
import { mkdtempSync, rmSync, writeFileSync } from 'node:fs'
import { tmpdir } from 'node:os'
import { join } from 'node:path'
import test from 'node:test'

import { StableRelease, expectedAssets } from '../src/stable.ts'

function fixture(t) {
  const dir = mkdtempSync(join(tmpdir(), 'stable-test-'))
  t.after(() => rmSync(dir, { recursive: true, force: true }))
  const git = (...args) => execFileSync('git', args, { cwd: dir, encoding: 'utf8' }).trim()
  git('init', '-q', '-b', 'develop')
  git('config', 'user.name', 'test')
  git('config', 'user.email', 'test@example.org')
  git('init', '-q', '--bare', '.git/remote')
  git('remote', 'add', 'origin', join(dir, '.git/remote'))
  function commit(version, notes, subject) {
    writeFileSync(join(dir, 'pubspec.yaml'), 'version: ' + version + '\n')
    writeFileSync(join(dir, 'CHANGELOG.md'), notes + 'base\n')
    git('add', '.')
    git('commit', '-qm', subject)
  }
  commit('1.0.0', '', 'base')
  git('switch', '-qc', 'main')
  commit('1.0.1', 'fix\n', 'fix: main')
  git('switch', '-qc', 'next', 'develop')
  commit('1.1.0-next.1', 'new\nfix\n', 'chore(release): 1.1.0-next.1 [skip ci]')
  git('switch', '-q', 'develop')
  git('push', '-q', 'origin', 'main', 'next', 'develop')
  const head = ref => git('rev-parse', ref)
  class MockRelease extends StableRelease {
    github(command, action, version, ...args) {
      if (command === 'run') {
        if (args.includes('main')) {
          const build = head('origin/main')
          const stable = git(
            'commit-tree',
            build + '^{tree}',
            '-p',
            build,
            '-m',
            'chore(release): 1.1.0 [skip ci]',
          )
          git('push', '-q', 'origin', stable + ':refs/heads/main')
        }
        return [{ status: 'completed', conclusion: 'success' }]
      }
      const preview = version.includes('-next')
      const sha = head(preview ? 'origin/next^' : 'origin/main^')
      const code = git('rev-list', '--count', sha)
      if (action === 'download')
        return {
          commit_hash: sha,
          version_name: version,
          release_tag: version,
          version_code: Number(code),
        }
      const names = expectedAssets(version, code, preview)
      return {
        isDraft: false,
        isPrerelease: preview,
        assets: names
          .filter(name => name !== this.omit)
          .map(name => ({ name, size: 1, state: 'uploaded' })),
      }
    }
  }
  return { release: new MockRelease(dir), git, head, dir }
}

test('dry run preserves dirty worktree and rejects unrelated conflicts', async t => {
  const { release, git, dir, head } = fixture(t)
  const main = head('origin/main')
  writeFileSync(join(dir, 'dirty'), 'unchanged')
  await release.promote(true)
  assert.equal(head('origin/main'), main)
  for (const branch of ['main', 'next']) {
    git('switch', '-q', branch)
    writeFileSync(join(dir, 'logic'), branch)
    git('add', 'logic')
    git('commit', '-qm', 'fix: logic')
    git('push', '-q', 'origin', branch)
  }
  await assert.rejects(release.promote(true), /logic/)
  assert.equal(git('status', '--porcelain'), '?? dirty')
})

test('missing preview asset blocks main push', async t => {
  const { release, head } = fixture(t)
  release.omit = 'PiliNaraFuture_web_1.1.0-next.1+1.zip'
  await assert.rejects(release.promote(false), /缺少发布产物/)
  assert.equal(head('origin/main'), head('main'))
})

test('failed stable verification blocks sync and retry reuses existing release', async t => {
  const { release, git, head } = fixture(t)
  release.omit = 'altstore.json'
  await assert.rejects(release.promote(false), /altstore/)
  assert.equal(head('origin/next'), head('next'))
  assert.equal(head('origin/develop'), head('develop'))
  const stable = head('origin/main')
  release.omit = undefined
  const github = release.github.bind(release)
  release.github = (...args) =>
    args[0] === 'run' ? [{ status: 'completed', conclusion: 'success' }] : github(...args)
  await release.promote(false)
  assert.equal(head('origin/main'), stable)
  assert.equal(head('origin/next'), stable)
  assert.equal(head('origin/develop^2'), stable)
  assert.equal(git('show', 'origin/main:CHANGELOG.md'), 'new\nfix\nbase')
  assert.equal(git('show', 'origin/main:pubspec.yaml'), 'version: 1.1.0-next.1')
  assert.equal(git('branch', '--show-current'), 'develop')
})