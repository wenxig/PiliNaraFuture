// Run from the project root. Use the same Flutter and Dart SDK for pub and Buf.
import { execFileSync } from 'node:child_process'
import { existsSync } from 'node:fs'
import { delimiter, resolve } from 'node:path'

const sdkBin = resolve('.fvm/flutter_sdk/bin')
const env = { ...process.env }
if (existsSync(sdkBin)) env.PATH = sdkBin + delimiter + process.env.PATH

const options = { env, stdio: 'inherit', shell: process.platform === 'win32' }
execFileSync('flutter', ['pub', 'get'], options)
execFileSync('npx', ['--yes', '--prefer-offline', '@bufbuild/buf@1.76.0', 'generate'], options)