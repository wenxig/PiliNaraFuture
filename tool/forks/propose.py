"""Prepare a reviewable update from the forks' sync branches, without publishing."""
import hashlib
import json
import os
import re
import subprocess
from pathlib import Path


def run(*args):
    return subprocess.check_output(args, text=True).strip()


def discover(pins):
    refs = {}
    bases = {}
    for branch, pin in pins.items():
        repo = pin['repo']
        if repo not in refs:
            lines = run('git', 'ls-remote', '--heads', f'https://github.com/{repo}.git',
                        'refs/heads/sync/*')
            refs[repo] = dict(line.split()[::-1] for line in lines.splitlines())
        sha = refs[repo].get('refs/heads/sync/' + branch)
        if sha and sha != pin['sha']:
            commit = json.loads(run('gh', 'api', f'repos/{repo}/git/commits/{sha}'))
            base = re.findall(r'^Upstream: ([a-f0-9]{40})$', commit['message'], re.M)[-1]
            if commit['sha'] != sha or not re.fullmatch('[a-f0-9]{40}', sha):
                raise ValueError(f'Invalid candidate for {branch}')
            if branch == 'cache-web':
                # Web overrides the native Git package but shares its callers and octo_image.
                native = re.search(
                    r'^  cached_network_image_ce:\n(?:    .*\n)*?      resolved-ref: "?([a-f0-9]{40})"?$',
                    Path('pubspec.lock').read_text(), re.M,
                )
                if not native:
                    raise ValueError('Missing cached_network_image_ce Git revision')
                if base != native[1]:
                    print(f'::warning::Keeping cache-web at {pin["sha"]}: upstream {base} '
                          f'differs from cached_network_image_ce {native[1]}')
                    continue
            print(f"{branch}: {pin['sha']} -> {sha}")
            pin.update(sha=sha, base=base)
        package = pin['package']
        if bases.setdefault(package, pin['base']) != pin['base']:
            raise ValueError(f'Incomplete platform sync for {package}')
    return bases['flutter']


def release_version(sha):
    tags = run('git', 'ls-remote', '--tags', 'https://github.com/flutter/flutter.git')
    for line in tags.splitlines():
        rev, tag = line.split()
        match = re.fullmatch(r'refs/tags/(\d+\.\d+\.\d+)(?:\^\{\})?', tag)
        if rev == sha and match:
            return match[1]
    raise ValueError('Flutter stable has no matching release tag')


def main():
    lock = Path('tool/forks/lock.json')
    pins = json.loads(lock.read_text())
    old = pins['framework-common']['base']
    sha = discover(pins)
    files = {lock: json.dumps(pins, indent=2) + '\n'}
    if old != sha:
        version = release_version(sha)
        previous = json.loads(Path('.fvmrc').read_text())['flutter']
        for name, prefix in [('.fvmrc', '  "flutter": "'), ('pubspec.yaml', '  flutter: '),
                             ('pubspec.lock', '  flutter: "')]:
            file = Path(name)
            content = file.read_text()
            if content.count(prefix + previous) != 1:
                raise ValueError(f'Unexpected Flutter version in {file}')
            files[file] = content.replace(prefix + previous, prefix + version)
    changed = any(path.read_text() != data for path, data in files.items())
    digest = hashlib.sha256(files[lock].encode()).hexdigest()
    if os.getenv('EXPECTED_DIGEST', digest) != digest:
        raise ValueError('Candidates changed since verification')
    if changed:
        for path, data in files.items():
            path.write_text(data)
    if os.getenv('GITHUB_OUTPUT'):
        with open(os.environ['GITHUB_OUTPUT'], 'a') as output:
            print(f'changed={str(changed).lower()}\ndigest={digest}', file=output)


if __name__ == '__main__':
    main()
