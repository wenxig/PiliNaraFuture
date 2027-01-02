import assert from 'node:assert/strict'
import test from 'node:test'

import { generateNotes } from '@semantic-release/release-notes-generator'

import config from '../../../release.config.ts'

const [, options] = config.plugins.find(
  ([name]) => name === '@semantic-release/release-notes-generator',
)
for (const version of ['2.4.0-next.1', '2.4.0']) {
  test(version + ' 按正文去重并保留首个提交链接', async () => {
    const notes = await generateNotes(options, {
      cwd: process.cwd(),
      options: config,
      lastRelease: { gitTag: '2.3.1' },
      nextRelease: { version, gitTag: version },
      commits: [
        'fix(ui): 修复布局',
        'fix(ui): 修复布局',
        'fix(video): 修复布局',
        'feat(ui): 修复布局',
        'fix(ui): 修复布局偏移',
      ].map((message, i) => ({ message, hash: String(i + 1).repeat(40) })),
    })
    for (const n of [1, 3, 4, 5])
      assert.ok(notes.includes('/commit/' + String(n).repeat(40)), notes)
    assert.ok(!notes.includes('/commit/' + '2'.repeat(40)), notes)
    assert.equal(notes.match(/^\* /gm)?.length, 4)
  })
}
test('按 feat、fix、pref/perf、refactor 排列发布说明', async () => {
  const notes = await generateNotes(options, {
    cwd: process.cwd(),
    options: config,
    lastRelease: { gitTag: '2.3.1' },
    nextRelease: { version: '2.4.0', gitTag: '2.4.0' },
    commits: ['refactor: 重构', 'pref: 加速', 'perf: 优化', 'fix: 修复', 'feat: 新增'].map(
      (message, i) => ({ message, hash: String(i + 1).repeat(40) }),
    ),
  })
  assert.deepEqual(notes.match(/^### .+$/gm), [
    '### Features',
    '### Bug Fixes',
    '### Performance Improvements',
    '### Code Refactoring',
  ])
  assert.match(notes, /加速/)
  assert.match(notes, /优化/)
})
