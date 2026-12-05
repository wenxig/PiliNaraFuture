import { glob, readdir, readFile, writeFile } from 'node:fs/promises'
import { join } from 'node:path'

import { valid } from 'semver'

import type { CIConfig } from './config'

export const rootDir = process.cwd()
const yamlVersionField = /^(version:[ \t]*)[^\s#]+(.*)$/m

function replaceVersion(raw: string, pattern: RegExp, version: string, label: string) {
  if (!pattern.test(raw)) throw new Error(`Unable to find version field in ${label}`)
  pattern.lastIndex = 0
  return raw.replace(pattern, `$1${version}$2`)
}

export function assertVersion(version: string) {
  if (!valid(version, { loose: true })) throw new Error(`Invalid semantic version: ${version}`)
}

export class VersionSynchronizer {
  private readonly cwd: string
  private readonly config: CIConfig

  constructor(cwd = rootDir, config: CIConfig = {}) {
    this.cwd = cwd
    this.config = config
  }

  private async versionedJsonPaths() {
    const paths = new Set<string>(this.config.jsonVersionPaths ?? ['package.json'])
    if (this.config.workspace?.manifests) {
      for await (const path of glob([...this.config.workspace.manifests], { cwd: this.cwd })) {
        const manifest = JSON.parse(await readFile(join(this.cwd, path), 'utf-8')) as {
          private?: boolean
        }
        if (manifest.private !== true) paths.add(path)
      }
      return [...paths]
    }
    const packageRoots = this.config.workspace?.roots ?? ['packages']

    const visit = async (directory: string) => {
      const entries = await readdir(directory, { withFileTypes: true })
      for (const entry of entries) {
        if (entry.name === 'node_modules' || entry.name === 'dist') continue
        const path = join(directory, entry.name)
        if (entry.isDirectory()) {
          await visit(path)
          continue
        }
        if (!entry.isFile() || entry.name !== 'package.json') continue
        const relativePath = path.slice(this.cwd.length + 1)
        if (paths.has(relativePath)) continue
        const manifest = JSON.parse(await readFile(path, 'utf-8')) as { private?: boolean }
        if (manifest.private !== true) paths.add(relativePath)
      }
    }

    for (const packageRoot of packageRoots) {
      try {
        await visit(join(this.cwd, packageRoot))
      } catch (error) {
        if (!(error instanceof Error) || !('code' in error) || error.code !== 'ENOENT') throw error
      }
    }

    return [...paths]
  }

  private async setJsonVersion(path: string, version: string) {
    const raw = await readFile(path, { encoding: 'utf-8' })
    const pkg = JSON.parse(raw) as { version?: string }
    if (typeof pkg.version !== 'string') throw new Error(`Unable to find version field in ${path}`)
    await writeFile(path, replaceVersion(raw, /("version"\s*:\s*")[^"]+(")/, version, path), {
      encoding: 'utf-8',
    })
  }

  private async setYamlVersion(path: string, version: string) {
    const raw = await readFile(path, { encoding: 'utf-8' })
    await writeFile(path, replaceVersion(raw, yamlVersionField, version, path), { encoding: 'utf-8' })
  }

  async setVersion(version: string) {
    await this.plan(version)

    for (const path of await this.versionedJsonPaths()) {
      await this.setJsonVersion(join(this.cwd, path), version)
    }

    for (const path of this.config.yamlVersionPaths ?? []) {
      await this.setYamlVersion(join(this.cwd, path), version)
    }
  }

  async plan(version: string) {
    assertVersion(version)
    const paths = await this.versionedJsonPaths()
    const yamlPaths = this.config.yamlVersionPaths ?? []
    for (const path of paths) await this.validateJson(join(this.cwd, path))
    for (const path of yamlPaths) await this.validateYaml(join(this.cwd, path))
    return [...paths, ...yamlPaths]
  }

  private async validateJson(path: string) {
    const raw = await readFile(path, 'utf8')
    const pkg = JSON.parse(raw) as { version?: string }
    if (typeof pkg.version !== 'string') throw new Error(`Unable to find version field in ${path}`)
  }

  private async validateYaml(path: string) {
    const raw = await readFile(path, 'utf8')
    if (!yamlVersionField.test(raw)) throw new Error(`Unable to find version field in ${path}`)
  }
}

export async function setVersion(version: string, cwd = rootDir) {
  await new VersionSynchronizer(cwd).setVersion(version)
}