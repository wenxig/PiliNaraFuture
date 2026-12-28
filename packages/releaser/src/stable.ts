import { execFileSync, spawnSync } from 'node:child_process'
import { mkdtempSync, rmSync } from 'node:fs'
import { tmpdir } from 'node:os'
import { join } from 'node:path'
import { setTimeout as delay } from 'node:timers/promises'

const manifests = ['package.json', 'packages/web-extension/package.json', 'pubspec.yaml']

function resolveVersion(path: string, text: string) {
  const pattern =
    path === 'pubspec.yaml'
      ? /^version: \d+\.\d+\.\d+(?:-next\.\d+)?$/
      : /^  "version": "\d+\.\d+\.\d+(?:-next\.\d+)?",?$/
  const result = text.replace(
    /^<<<<<<< .*\n([^\n]+)\n=======\n([^\n]+)\n>>>>>>> .*$/gm,
    (block, ours, theirs) => (pattern.test(ours) && pattern.test(theirs) ? theirs : block),
  )
  if (result !== text && !/^(?:<<<<<<<|=======|>>>>>>>)/m.test(result)) return result
}

export function expectedAssets(version: string, code: string, preview: boolean) {
  const v = version + '+' + code
  const android = ['arm64-v8a', 'armeabi-v7a', 'x86_64'].map(a => 'android_' + v + '_' + a + '.apk')
  const expected = preview
    ? android
    : [
        ...android,
        'ios_' + v + '_unsigned.ipa',
        ...['arm64', 'x86_64'].map(a => 'macos_' + v + '_' + a + '.dmg'),
        ...['portable.zip', 'setup.exe'].map(a => 'windows_' + v + '_x64_' + a),
        'tampermonkey_' + v + '.user.js',
        ...['web', 'chrome', 'firefox'].map(a => a + '_' + v + '.zip'),
        ...['amd64', 'arm64'].flatMap(a =>
          ['tar.gz', 'deb', 'rpm', 'AppImage'].map(ext => 'linux_' + v + '_' + a + '.' + ext),
        ),
      ]
  const assets = expected.map(file => 'PiliNaraFuture_' + file)
  if (!preview) assets.push('altstore.json')
  return assets
}

export class StableRelease {
  private readonly cwd: string
  constructor(cwd: string) {
    this.cwd = cwd
  }

  private run(command: string, ...args: string[]) {
    return execFileSync(command, args, {
      cwd: this.cwd,
      encoding: 'utf8',
      maxBuffer: 16 << 20,
    }).trimEnd()
  }

  protected github(...args: string[]) {
    return JSON.parse(this.run('gh', ...args))
  }

  private git(...args: string[]) {
    return this.run('git', ...args)
  }

  // Build a candidate tree without switching branches or touching the user's index.
  private mergeTree(target: string, source: string) {
    const merge = spawnSync(
      'git',
      [
        '-c',
        'merge.conflictStyle=merge',
        'merge-tree',
        '--write-tree',
        '--name-only',
        '-z',
        target,
        source,
      ],
      { cwd: this.cwd, encoding: 'utf8', maxBuffer: 16 << 20 },
    )
    if (merge.status === 0) return merge.stdout.split('\0')[0]
    if (merge.error || merge.status !== 1) throw merge.error ?? new Error(merge.stderr)
    const [tree, ...paths] = merge.stdout.split('\0\0')[0].split('\0')
    const unresolved = []
    const dir = mkdtempSync(join(tmpdir(), 'rlr-'))
    const index = (args: string[], input?: string) =>
      execFileSync('git', args, {
        cwd: this.cwd,
        encoding: 'utf8',
        input,
        env: { ...process.env, GIT_INDEX_FILE: join(dir, 'index') },
      }).trim()
    try {
      index(['read-tree', tree])
      for (const path of paths) {
        let content: string | undefined
        const read = (ref: string) =>
          execFileSync('git', ['show', ref + ':' + path], { cwd: this.cwd, encoding: 'utf8' })
        if (
          path === 'CHANGELOG.md' &&
          [target, source].every(ref =>
            this.git('ls-tree', ref, '--', path).startsWith('100644 blob'),
          )
        ) {
          const ours = read(target)
          const theirs = read(source)
          if (theirs.endsWith(ours)) content = theirs
          else if (ours.endsWith(theirs)) content = ours
        } else if (manifests.includes(path)) {
          content = resolveVersion(path, read(tree))
        }
        if (content === undefined) unresolved.push(path)
        else {
          const blob = index(['hash-object', '-w', '--stdin'], content)
          index(['update-index', '--cacheinfo', '100644', blob, path])
          console.log('已自动合并', path)
        }
      }
      if (!paths.length || unresolved.length)
        throw new Error('需要手动解决合并冲突：\n' + unresolved.join('\n'))
      return index(['write-tree'])
    } finally {
      rmSync(dir, { recursive: true, force: true })
    }
  }

  private async verifyBuild(branch: string, sha: string) {
    const deadline = Date.now() + 3 * 60 * 60 * 1000
    while (Date.now() < deadline) {
      const [run] = this.github(
        'run',
        'list',
        '--workflow',
        'release.yaml',
        '--branch',
        branch,
        '--commit',
        sha,
        '--event',
        'push',
        '--limit',
        '1',
        '--json',
        'status,conclusion,url',
      )
      if (run?.status === 'completed') {
        if (run.conclusion !== 'success') throw new Error('构建未成功：' + run.url)
        return
      }
      if (branch === 'next') throw new Error('未找到已完成的预发布构建：' + sha)
      await delay(20000)
    }
    throw new Error('等待正式版构建超时：' + sha)
  }

  private verifyAssets(commit: string, preview: boolean) {
    const subject = this.git('log', '-1', '--format=%s', commit)
    const version = /^chore\(release\): (\d+\.\d+\.\d+(?:-next\.\d+)?) \[skip ci\]$/.exec(
      subject,
    )?.[1]
    if (!version || version.includes('-next.') !== preview)
      throw new Error('缺少对应的发布提交：' + commit)
    const sha = this.git('rev-parse', commit + '^')
    const release = this.github('release', 'view', version, '--json', 'isDraft,isPrerelease,assets')
    if (release.isDraft || release.isPrerelease !== preview)
      throw new Error('发布状态不符：' + version)
    const manifest = this.github(
      'release',
      'download',
      version,
      '--pattern',
      'release-manifest.json',
      '--output',
      '-',
    )
    const code = this.git('rev-list', '--count', sha)
    if (
      manifest.commit_hash !== sha ||
      manifest.version_name !== version ||
      manifest.release_tag !== version ||
      manifest.version_code !== Number(code)
    )
      throw new Error('发布清单与构建不符：' + version)
    const expected = expectedAssets(version, code, preview)
    const missing = expected.filter(
      name =>
        !release.assets.some(
          (asset: { name: string; size: number; state: string }) =>
            asset.name === name && asset.size > 0 && asset.state === 'uploaded',
        ),
    )
    if (missing.length) throw new Error('缺少发布产物：' + missing.join(', '))
    console.log('已验证 GitHub Release', version)
    return sha
  }

  async promote(dryRun: boolean, override = true) {
    if (dryRun) console.log('仅使用本地 origin 跟踪分支模拟合并，不推送或发布')
    else {
      if (this.git('status', '--porcelain')) throw new Error('请先清理工作区')
      this.git('fetch', '--prune', 'origin')
    }
    const head = (branch: string) => this.git('rev-parse', 'refs/remotes/origin/' + branch)
    const main = head('main'),
      next = head('next'),
      develop = head('develop')
    const merged = this.git('merge-base', main, next) === next
    const tree = merged
      ? undefined
      : override
        ? this.git('rev-parse', next + '^{tree}')
        : this.mergeTree(main, next)
    if (override && tree) console.log('覆盖 origin/main，完整采用 origin/next 文件树', tree)
    if (dryRun) {
      console.log(merged ? 'main 已包含 next' : 'next → main 合并预检通过')
      return
    }
    if (main === next) throw new Error('没有新的预发布版本')
    for (const branch of ['main', 'next']) {
      const local = this.git('branch', '--list', branch, '--format=%(objectname)')
      if (local && this.git('merge-base', local, head(branch)) !== local)
        throw new Error('本地分支有未同步提交：' + branch)
    }
    const previewSha = this.verifyAssets(next, true)
    await this.verifyBuild('next', previewSha)
    let build = main
    if (tree) {
      build = this.git(
        'commit-tree',
        tree,
        '-p',
        main,
        '-p',
        next,
        '-m',
        "Merge branch 'next' into main",
      )
      this.git('push', 'origin', build + ':refs/heads/main')
    } else if (this.git('log', '-1', '--format=%s', main).startsWith('chore(release):')) {
      build = this.git('rev-parse', main + '^')
    }
    console.log('等待正式版构建', build)
    await this.verifyBuild('main', build)
    this.git('fetch', '--prune', 'origin')
    const stable = head('main')
    if (
      head('next') !== next ||
      head('develop') !== develop ||
      this.git('rev-parse', stable + '^') !== build
    )
      throw new Error('分支已变化或缺少正式版提交，停止回合')
    this.verifyAssets(stable, false)
    const back = this.git(
      'commit-tree',
      this.mergeTree(develop, stable),
      '-p',
      develop,
      '-p',
      stable,
      '-m',
      'chore(release): 同步正式版到开发分支 [skip ci]',
    )
    this.git(
      'push',
      '--atomic',
      'origin',
      stable + ':refs/heads/next',
      back + ':refs/heads/develop',
    )
    console.log('正式版已同步到远程 next 和 develop，本地分支保持不变')
  }
}