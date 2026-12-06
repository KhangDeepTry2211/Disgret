"""Packs the reel library (spec 035, ADR-0020).

Run from the repository root:  python tools/reels/pack.py

- Keeps the starter clips in assets/reels/ (they ship inside the app).
- Moves every other clip out of the app: the original goes to reels-cdn/originals/ (never lost),
  a copy ready to host, compressed when it is over 8 MB, goes to reels-cdn/public/clips/.
- Rewrites assets/reels/reels.json: the classification of every clip, with a relative url, the
  size and the sha256 for each cloud clip.
- Writes reels-cdn/firebase.json so that `firebase deploy --only hosting` can serve the folder.

reels-cdn/ is git-ignored. The script can be run again; it reads the originals wherever they are.
Needs ffmpeg for clips over 8 MB. Nothing here touches the network.
"""
import hashlib
import json
import pathlib
import shutil
import subprocess
import sys

ROOT = pathlib.Path(__file__).resolve().parents[2]
ASSETS = ROOT / 'assets' / 'reels'
CDN = ROOT / 'reels-cdn'
ORIGINALS = CDN / 'originals'
CLIPS = CDN / 'public' / 'clips'
FULL = pathlib.Path(__file__).with_name('reels_full.json')

# The clips that ship inside the app: the six of the first version and two small family clips.
STARTERS = ['r1', 'r2', 'r3', 'r4', 'r5', 'r6', 'k165', 'k183']
COMPRESS_OVER = 8 * 1000 * 1000

HOSTING = {
    'hosting': {
        'public': 'public',
        'cleanUrls': False,
        'headers': [
            {
                'source': '**/*.mp4',
                'headers': [
                    {'key': 'Cache-Control', 'value': 'public, max-age=31536000, immutable'},
                    {'key': 'Access-Control-Allow-Origin', 'value': '*'},
                    {'key': 'Content-Type', 'value': 'video/mp4'},
                ],
            }
        ],
    }
}


def sha256(path):
    digest = hashlib.sha256()
    with path.open('rb') as handle:
        for block in iter(lambda: handle.read(1 << 20), b''):
            digest.update(block)
    return digest.hexdigest()


def find_source(clip_id):
    for folder in (ORIGINALS, ASSETS):
        path = folder / f'{clip_id}.mp4'
        if path.exists():
            return path
    sys.exit(f'missing clip {clip_id}.mp4')


def compress(source, target):
    command = [
        'ffmpeg', '-y', '-loglevel', 'error', '-i', str(source),
        '-vf', "scale='min(720,iw)':-2", '-c:v', 'libx264', '-crf', '28', '-preset', 'medium',
        '-pix_fmt', 'yuv420p', '-c:a', 'aac', '-b:a', '96k', '-movflags', '+faststart', str(target),
    ]
    subprocess.run(command, check=True)


def main():
    if not FULL.exists():
        moved = ASSETS / 'reels_full.json'
        if not moved.exists():
            sys.exit('reels_full.json not found')
        shutil.move(str(moved), str(FULL))
    full = json.loads(FULL.read_text(encoding='utf-8-sig'))['reels']
    current = json.loads((ASSETS / 'reels.json').read_text(encoding='utf-8-sig'))
    bundled = {entry['id']: entry for entry in current['reels'] if entry.get('source') == 'asset'}

    ORIGINALS.mkdir(parents=True, exist_ok=True)
    CLIPS.mkdir(parents=True, exist_ok=True)
    entries = []
    saved = 0

    for old in current['reels']:
        if old.get('source', 'asset') == 'asset' and old['id'] in STARTERS:
            entries.append(old)

    for clip in full:
        clip_id = clip['id']
        base = {
            'id': clip_id,
            'title': clip['title'].lstrip('﻿'),
            'tags': clip['tags'],
            'lengthSec': clip['lengthSec'],
            'context': clip['context'],
            'creditUrl': clip['creditUrl'],
        }
        if clip_id in STARTERS:
            if clip_id not in bundled:
                entries.append({**base, 'source': 'asset', 'assetPath': f'assets/reels/{clip_id}.mp4'})
            continue

        source = find_source(clip_id)
        target = CLIPS / f'{clip_id}.mp4'
        original_size = source.stat().st_size
        if original_size > COMPRESS_OVER:
            temporary = CLIPS / f'{clip_id}.tmp.mp4'
            compress(source, temporary)
            if temporary.stat().st_size < original_size:
                temporary.replace(target)
            else:
                temporary.unlink()
                shutil.copyfile(source, target)
        else:
            shutil.copyfile(source, target)
        saved += original_size - target.stat().st_size
        if source.parent == ASSETS:
            shutil.move(str(source), str(ORIGINALS / source.name))
        entries.append({
            **base,
            'source': 'cloud',
            'url': f'clips/{clip_id}.mp4',
            'bytes': target.stat().st_size,
            'sha256': sha256(target),
        })

    manifest = {
        '_huong_dan': 'Phan loai moi clip. source=asset: nam trong app (assetPath). source=cloud: '
        'tai tu REELS_BASE_URL + url, kiem tra bytes va sha256. Tao bang tools/reels/pack.py.',
        'reels': entries,
    }
    (ASSETS / 'reels.json').write_text(
        json.dumps(manifest, ensure_ascii=False, indent=2) + '\n', encoding='utf-8')
    (CDN / 'firebase.json').write_text(json.dumps(HOSTING, indent=2) + '\n', encoding='utf-8')

    cloud = [entry for entry in entries if entry['source'] == 'cloud']
    in_app = sum(
        (ROOT / entry['assetPath']).stat().st_size for entry in entries if entry['source'] == 'asset')
    print(f'in the app: {len(entries) - len(cloud)} clips, {in_app / 1e6:.1f} MB')
    print(f'on the host: {len(cloud)} clips, {sum(e["bytes"] for e in cloud) / 1e6:.1f} MB '
          f'(compression saved {saved / 1e6:.1f} MB)')


main()
