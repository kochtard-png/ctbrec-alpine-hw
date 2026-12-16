import json, os, re, urllib.request
url = 'https://hub.docker.com/v2/repositories/jafea7/ctbrec-alpine/tags?page_size=100'
candidates = []
while url:
    req = urllib.request.Request(url, headers={'User-Agent': 'ctbrec-alpine-hw-github-actions'})
    with urllib.request.urlopen(req, timeout=30) as resp:
        data = json.load(resp)
    for item in data.get('results', []):
        tag = item.get('name', '')
        if not re.fullmatch(r'\d+\.\d+\.\d+', tag):
            continue
        # Select only tags with a linux/amd64 image.
        images = item.get('images') or []
        amd64 = [i for i in images if i.get('architecture') == 'amd64' and i.get('os', 'linux') == 'linux']
        if not amd64:
            continue
        candidates.append((tuple(map(int, tag.split('.'))), tag, item))
    url = data.get('next')
if not candidates:
    raise RuntimeError('No numerical linux/amd64 CTBRec Alpine tags found: refusing to publish.')
_, version, item = max(candidates, key=lambda x: x[0])
# Digest reflects the upstream tag, including republishing the same version.
digest = item.get('digest') or ''
if not digest:
    raise RuntimeError('Docker Hub did not return a digest for the selected tag.')
with open(os.environ['GITHUB_OUTPUT'], 'a') as f:
    print(f'version={version}', file=f)
    print(f'digest={digest}', file=f)
print(f'Upstream: {version} ({digest})')
