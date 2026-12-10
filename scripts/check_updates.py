#!/usr/bin/env python3
"""Resolve upstream stable releases, updating the manifest only after every check succeeds."""
import json
import re
import tempfile
import zipfile
import os
import subprocess
import sys
import urllib.error
import urllib.parse
import urllib.request
from pathlib import Path

manifest_path = Path('manifest.json')
manifest = json.loads(manifest_path.read_text())
lock = json.loads(Path('manifest.lock.json').read_text())
cache = {}
changes = []

def get_release(repo, host, tag=None):
    key = (repo, host, tag)
    if key in cache:
        return cache[key]
    path = 'releases/latest' if tag is None else 'releases/tags/' + urllib.parse.quote(tag, safe='')
    if host == 'github.com':
        proc = subprocess.run(['gh', 'api', f'repos/{repo}/{path}'], text=True, capture_output=True)
        if proc.returncode:
            raise RuntimeError(f'{repo}: {proc.stderr.strip()}')
        value = json.loads(proc.stdout)
        canonical = urllib.parse.urlparse(value['html_url']).path.strip('/').split('/releases/')[0]
        if canonical.lower() != repo.lower():
            raise RuntimeError(f'{repo}: 上游重定向到 {canonical}，请人工检查')
    else:
        if host == 'gitlab.com':
            suffix = 'permalink/latest' if tag is None else urllib.parse.quote(tag, safe='')
            url = f'https://{host}/api/v4/projects/{urllib.parse.quote(repo, safe="")}/releases/{suffix}'
        else:
            url = f'https://{host}/api/v1/repos/{repo}/{path}'
        request = urllib.request.Request(url, headers={'User-Agent': 'SwitchScript-update-check'})
        try:
            with urllib.request.urlopen(request, timeout=30) as response:
                if urllib.parse.urlparse(response.geturl()).hostname != host:
                    raise RuntimeError(f'{repo}: 上游重定向到其他服务器')
                value = json.load(response)
        except urllib.error.URLError as exc:
            raise RuntimeError(f'{host}/{repo}: 获取发布信息失败: {exc}') from exc
        if host == 'gitlab.com':
            release_url = value['_links']['self']
            if not release_url.startswith(f'https://{host}/{repo}/-/releases/'):
                raise RuntimeError(f'{repo}: GitLab release 仓库不匹配')
            value['html_url'] = release_url
            value['published_at'] = value['released_at']
    if value.get('draft') or value.get('prerelease'):
        raise RuntimeError(f'{repo}: 查询结果不是正式发布')
    cache[key] = value
    return value

try:
    for component in manifest['components']:
        if component.get('enabled') is False:
            continue
        cid, repo = component['id'], component['repo']
        host = component.get('host', 'github.com')
        old = lock.get(cid, {}).get('tag') if component.get('tag') == 'latest' else component['tag']
        if not old:
            raise RuntimeError(f'{cid}: 缺少已锁定的版本')
        latest = get_release(repo, host)
        new = latest['tag_name']
        if old == new:
            continue
        current = get_release(repo, host, old)
        if not current.get('published_at') or not latest.get('published_at') or latest['published_at'] <= current['published_at']:
            raise RuntimeError(f'{cid}: latest={new} 并不晚于当前版本 {old}，请人工检查')
        if cid == 'fizeau':
            assets = [a for a in latest.get('assets', []) if re.search(component['asset'], a['name'])]
            if len(assets) != 1:
                raise RuntimeError(f'{cid}: 新版资产匹配数量不是 1')
            with tempfile.TemporaryDirectory() as tmp:
                proc = subprocess.run(['gh', 'release', 'download', new, '-R', repo, '-p', assets[0]['name'], '-D', tmp], text=True, capture_output=True)
                if proc.returncode:
                    raise RuntimeError(f'{cid}: 下载失败: {proc.stderr.strip()}')
                with zipfile.ZipFile(Path(tmp) / assets[0]['name']) as archive:
                    files = [x for x in archive.namelist() if x and not x.endswith('/')]
                    roots = {x.split('/')[0] for x in files if '/' in x}
                    if not files or len(roots) != 1 or any('/' not in x for x in files):
                        raise RuntimeError(f'{cid}: 新版压缩包外层目录不唯一')
                    component['strip'] = roots.pop()
        changes.append((cid, old, new, latest['html_url']))
        component['tag'] = new
    if changes:
        versions = {c['id']: c['tag'] for c in manifest['components']}
        if versions.get('atmosphere') != versions.get('fusee'):
            raise RuntimeError('atmosphere 和 fusee 版本不一致')
        manifest_path.write_text(json.dumps(manifest, ensure_ascii=False, indent=2) + '\n')
    lines = ['## 组件更新', ''] + [f'- **{cid}**: `{old}` → [`{new}`]({url})' for cid, old, new, url in changes]
    lines += ['', '> 构建校验通过不代表已在 Switch 上实机验证。系统组件的固件和互相兼容性请使用前确认。']
    Path('release-notes.md').write_text('\n'.join(lines) + '\n')
    output = os.environ.get('GITHUB_OUTPUT')
    if output:
        with open(output, 'a') as f:
            f.write('updated=' + ('true' if changes else 'false') + '\n')
    print('\n'.join(lines) if changes else '没有组件更新。')
except (OSError, ValueError, KeyError, RuntimeError) as exc:
    print(f'更新检查失败: {exc}', file=sys.stderr)
    sys.exit(1)
