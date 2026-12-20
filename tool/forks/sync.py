"""Run from the fork's isolated automation branch. Never execute upstream files."""
import json
import os
import re
import subprocess
import sys
import tempfile
from pathlib import Path


def git(*args):
    return subprocess.check_output(['git', *args], text=True).strip()


def latest(url, track):
    if not track.endswith('-v'):
        return git('ls-remote', '--exit-code', url, 'refs/heads/' + track).split()[0]
    tags = git('ls-remote', '--tags', url, 'refs/tags/' + track + '*')
    refs = dict(line.split()[::-1] for line in tags.splitlines())
    prefix = 'refs/tags/' + track
    stable = [ref for ref in refs if re.fullmatch(re.escape(prefix) + r'\d+\.\d+\.\d+', ref)]
    tag = max(stable, key=lambda ref: tuple(map(int, ref[len(prefix):].split('.'))))
    return refs.get(tag + '^{}', refs[tag])


def merge_package(base, current, upstream, path):
    # Synthetic roots limit the merge to this package, including file deletions.
    # No upstream workflow or unrelated monorepo change enters the source tree.
    def subtree(rev):
        return git('commit-tree', git('rev-parse', rev + ':' + path), '-m', 'subtree')

    result = subprocess.run([
        'git', 'merge-tree', '--write-tree', '--merge-base=' + subtree(base),
        subtree(current), subtree(upstream),
    ], capture_output=True, text=True)
    if result.returncode:
        raise RuntimeError(f'{path} merge failed\n{result.stdout}{result.stderr}')
    tree = result.stdout.splitlines()[0]
    git('cat-file', '-e', tree + ':LICENSE')
    git('cat-file', '-e', tree + ':pubspec.yaml')
    git('rm', '-q', '--cached', '-r', '--', path)
    git('read-tree', '--prefix=' + path + '/', tree)


def sync(branch, pin):
    url = 'https://github.com/' + pin['upstream'] + '.git'
    head = 'refs/heads/' + branch
    candidate = 'refs/heads/sync/' + branch
    refs = dict(line.split()[::-1] for line in git('ls-remote', 'origin', head, candidate).splitlines())
    current = refs.get(candidate, refs[head])
    git('fetch', '-q', '--no-tags', '--depth=1', '--filter=blob:none', 'origin', current)
    message = git('log', '-1', '--format=%B', current)
    base = re.findall(r'^Upstream: ([a-f0-9]{40})$', message, re.M)[-1]
    upstream = latest(url, pin['track'])
    print(f'{branch}: {base} -> {upstream}', flush=True)
    if upstream == base:
        return
    git('fetch', '-q', '--no-tags', '--depth=1', '--filter=blob:none', url, base, upstream)
    git('read-tree', current)
    merge_package(base, current, upstream, pin['path'])
    if branch == 'cache-web':
        merge_package(base, current, upstream, 'cached_network_image_platform_interface')
    new = git('commit-tree', git('write-tree'), '-p', current, '-p', upstream,
              '-m', f'chore(sync): 同步 {branch} 上游代码', '-m', 'Upstream: ' + upstream)
    git('push', 'origin', new + ':' + candidate)
    print(f'{branch}: candidate {new}')


if __name__ == '__main__':
    pins = json.loads(Path('lock.json').read_text())
    git('config', 'user.name', 'github-actions[bot]')
    git('config', 'user.email', '41898282+github-actions[bot]@users.noreply.github.com')
    failed = []
    with tempfile.TemporaryDirectory() as tmp:
        os.environ['GIT_INDEX_FILE'] = tmp + '/sync-index'
        for branch, pin in pins.items():
            if pin['repo'] != os.environ['GITHUB_REPOSITORY']:
                continue
            try:
                sync(branch, pin)
            except Exception as error:
                failed.append(branch)
                print(f'::error::{branch} 同步失败，保留已有分支', flush=True)
                print(error, file=sys.stderr)
    if failed:
        sys.exit('Failed: ' + ', '.join(failed))
