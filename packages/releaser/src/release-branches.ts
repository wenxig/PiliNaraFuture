import { execFile } from 'node:child_process'
import { promisify } from 'node:util'

import { rootDir } from './set-version'
import { StableRelease } from './stable'

const execFileAsync = promisify(execFile)

export type ReleaseBranchAction = 'develop' | 'preview' | 'stable'

export interface GitResult {
  status: number
  stdout: string
}

export type GitRunner = (args: string[], options?: { allowFailure?: boolean }) => Promise<GitResult>

export function createGitRunner(cwd = rootDir): GitRunner {
  return async (args, options = {}) => {
    try {
      const result = await execFileAsync('git', args, { cwd, encoding: 'utf-8' })
      return { status: 0, stdout: result.stdout }
    } catch (error) {
      const status = typeof error === 'object' && error && 'code' in error ? Number(error.code) : 1
      if (options.allowFailure) return { status, stdout: '' }
      throw error
    }
  }
}

export interface ReleaseBranchOptions {
  action: ReleaseBranchAction
  dryRun: boolean
  help: boolean
  override: boolean
}

export const releaseBranchUsage = `Usage: dr branch prepare|promote <action> [--dry-run]

Actions:
  develop  Switch to develop, creating it or merging stable main back into it
  preview  Merge origin/develop into next and push next to trigger a preview release
  stable   Merge origin/next into main and push main to trigger a stable release

Options:
  --no-override  Merge normally instead of replacing the target tree
  --dry-run  Simulate stable merge or print the branch operation
  --help     Show this help`

const promotionBranches = {
  preview: { source: 'develop', target: 'next' },
  stable: { source: 'next', target: 'main' },
} as const

export function parseReleaseBranchArgs(args: string[]): ReleaseBranchOptions {
  if (args.includes('--help') || args.includes('-h')) {
    return { action: 'develop', dryRun: false, help: true, override: true }
  }

  const positionalArguments = args.filter(argument => !argument.startsWith('-'))
  const [action] = positionalArguments
  if (
    positionalArguments.length !== 1 ||
    (action !== 'develop' && action !== 'preview' && action !== 'stable')
  ) {
    throw new Error(
      `Unknown or missing release branch action: ${positionalArguments.join(', ') || '(missing)'}`,
    )
  }

  const unknownOptions = args.filter(
    argument =>
      argument.startsWith('-') && argument !== '--dry-run' && argument !== '--no-override',
  )
  if (unknownOptions.length > 0) throw new Error(`Unknown option: ${unknownOptions[0]}`)

  return {
    action,
    dryRun: args.includes('--dry-run'),
    help: false,
    override: !args.includes('--no-override'),
  }
}

export function describeReleaseBranchAction(action: ReleaseBranchAction) {
  if (action === 'develop') {
    return `Dry run: develop
  1. Require a clean worktree and fetch origin.
  2. Create develop from origin/main when it does not exist.
  3. Otherwise synchronize develop, merge origin/main back into it, and push develop.
  No git command was executed.`
  }

  if (action === 'stable')
    return 'Dry run: simulate origin/next -> origin/main using local tracking refs'
  const { source, target } = promotionBranches[action]
  return `Dry run: ${action} (${source} -> ${target})
  1. Require a clean worktree and fetch origin.
  2. Switch to ${source} and require it to exactly match origin/${source}.
  3. Switch to ${target}, synchronize it with origin/${target}, then merge ${source}.
  4. Push ${target} to trigger CI and switch back to ${source}.
  No git command was executed.`
}

export class ReleaseBranchManager {
  private readonly git: GitRunner

  constructor(
    git?: GitRunner,
    private readonly cwd = rootDir,
  ) {
    this.git = git ?? createGitRunner(cwd)
  }

  private async branchExists(ref: string) {
    const result = await this.git(['show-ref', '--verify', '--quiet', ref], { allowFailure: true })
    return result.status === 0
  }

  private async requireCleanWorktree() {
    const status = await this.git(['status', '--porcelain'])
    if (status.stdout.trim()) {
      throw new Error('The worktree must be clean before switching release branches')
    }
  }

  private async requireRemoteBranch(branch: string) {
    if (!(await this.branchExists(`refs/remotes/origin/${branch}`))) {
      throw new Error(`Remote branch origin/${branch} does not exist`)
    }
  }

  private async requireExactRemote(branch: string) {
    const [local, remote] = await Promise.all([
      this.git(['rev-parse', `refs/heads/${branch}`]),
      this.git(['rev-parse', `refs/remotes/origin/${branch}`]),
    ])
    if (local.stdout.trim() !== remote.stdout.trim()) {
      throw new Error(
        `Local ${branch} contains commits that are not synchronized with origin/${branch}`,
      )
    }
  }

  private async switchToRemoteBranch(branch: string) {
    await this.requireRemoteBranch(branch)
    const hasLocalBranch = await this.branchExists(`refs/heads/${branch}`)
    if (hasLocalBranch) {
      await this.git(['switch', branch])
      await this.git(['merge', '--ff-only', `refs/remotes/origin/${branch}`])
    } else {
      await this.git(['switch', '--track', '-c', branch, `origin/${branch}`])
    }
    await this.requireExactRemote(branch)
  }

  async prepareDevelop() {
    await this.requireCleanWorktree()
    await this.git(['fetch', '--prune', 'origin'])

    if (await this.branchExists('refs/remotes/origin/develop')) {
      await this.switchToRemoteBranch('develop')
      await this.requireRemoteBranch('main')
      await this.git(['merge', '--no-ff', '--no-edit', 'refs/remotes/origin/main'])
      await this.git(['push', 'origin', 'develop'])
      return
    }

    await this.requireRemoteBranch('main')
    if (await this.branchExists('refs/heads/develop')) {
      throw new Error(
        'Local develop exists without origin/develop; inspect it before creating the remote branch',
      )
    }

    await this.git(['switch', '-c', 'develop', 'refs/remotes/origin/main'])
    await this.git(['push', '--set-upstream', 'origin', 'develop'])
  }

  async promote(action: 'preview' | 'stable', dryRun = false, override = true) {
    if (action === 'stable') return new StableRelease(this.cwd).promote(dryRun, override)
    if (dryRun && !override) {
      console.log(describeReleaseBranchAction(action))
      return
    }
    if (override) {
      if (!dryRun) {
        await this.requireCleanWorktree()
        await this.git(['fetch', '--prune', 'origin'])
      }
      const resolve = async (ref: string) => (await this.git(['rev-parse', ref])).stdout.trim()
      const source = await resolve('refs/remotes/origin/develop')
      const target = (await this.branchExists('refs/remotes/origin/next'))
        ? await resolve('refs/remotes/origin/next')
        : undefined
      if (!dryRun) {
        for (const branch of ['develop', 'next']) {
          if (!(await this.branchExists('refs/heads/' + branch))) continue
          const check = await this.git(
            [
              'merge-base',
              '--is-ancestor',
              'refs/heads/' + branch,
              'refs/remotes/origin/' + branch,
            ],
            { allowFailure: true },
          )
          if (check.status !== 0) throw new Error('本地分支有未同步提交：' + branch)
        }
      } else console.log('仅预检本地 origin 跟踪分支，不包含未推送的提交')
      // A repeated promotion must not replace the release bot's version commit.
      if (
        target &&
        (await this.git(['merge-base', '--is-ancestor', source, target], { allowFailure: true }))
          .status === 0
      ) {
        console.log('next 已包含 develop，没有新的预发布提交')
        return
      }
      const tree = await resolve(source + '^{tree}')
      console.log('覆盖 origin/next，完整采用 origin/develop 文件树', tree)
      if (dryRun) return
      const commit = target
        ? (
            await this.git([
              'commit-tree',
              tree,
              '-p',
              target,
              '-p',
              source,
              '-m',
              "Merge branch 'develop' into next",
            ])
          ).stdout.trim()
        : source
      await this.git(['push', 'origin', commit + ':refs/heads/next'])
      return
    }
    const { source, target } = promotionBranches[action]
    await this.requireCleanWorktree()
    await this.git(['fetch', '--prune', 'origin'])
    await this.switchToRemoteBranch(source)

    const hasRemoteTarget = await this.branchExists(`refs/remotes/origin/${target}`)
    if (!hasRemoteTarget) {
      if (await this.branchExists(`refs/heads/${target}`)) {
        throw new Error(
          `Local ${target} exists without origin/${target}; inspect it before creating the remote branch`,
        )
      }
      await this.git(['switch', '-c', target, source])
      await this.git(['push', '--set-upstream', 'origin', target])
      await this.git(['switch', source])
      return
    }

    await this.switchToRemoteBranch(target)
    await this.git(['merge', '--no-ff', '--no-edit', source])
    await this.git(['push', 'origin', target])
    await this.git(['switch', source])
  }

  async execute(action: ReleaseBranchAction) {
    if (action === 'develop') await this.prepareDevelop()
    else await this.promote(action)
  }
}