"""Export Sixfold with Y8 ads, a visible startup screen and versioned assets."""
import argparse
import hashlib
import json
import re
from pathlib import Path
import shutil
import subprocess
import sys
import zipfile

ROOT = Path(__file__).resolve().parents[1]


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--godot')
    parser.add_argument('--app-id', required=True)
    parser.add_argument('--game-id', required=True)
    parser.add_argument('--revision', default='r3')
    parser.add_argument('--reuse-web', action='store_true', help='Use the already exported builds/web files')
    args = parser.parse_args()
    if not args.app_id.strip() or not args.game_id.isdigit():
        parser.error('Supply the real Y8 App ID and numeric Game ID.')
    if not re.fullmatch(r'[a-z0-9-]+', args.revision):
        parser.error('Revision must use lowercase letters, digits, and hyphens.')
    build_id = 'sixfold-y8-' + args.revision
    if not args.reuse_web:
        if not args.godot:
            parser.error('--godot is required to export')
        subprocess.run([sys.executable, str(ROOT / 'tools/build_game.py'), '--godot', args.godot], check=True)
        subprocess.run([args.godot, '--headless', '--path', str(ROOT), '--script', 'res://tools/check_platform.gd'], check=True)
    source = ROOT / 'builds/web'
    output = ROOT / 'builds/y8/web'
    kit = ROOT / 'submission/y8'
    output.mkdir(parents=True, exist_ok=True)
    kit.mkdir(parents=True, exist_ok=True)
    names = ['index.png', 'GODOT_LICENSES.txt', 'ASSET_PROVENANCE.md']
    for name in names:
        shutil.copy2(source / name, output / name)
    for suffix in ['.js', '.wasm', '.pck', '.audio.worklet.js', '.audio.position.worklet.js']:
        name = build_id + suffix
        shutil.copy2(source / ('index' + suffix), output / name)
        names.append(name)
    config = {'appId': args.app_id.strip(), 'gameId': args.game_id, 'ads': True, 'build': build_id}
    config_name = build_id + '-config.js'
    (output / config_name).write_text('window.SIXFOLD_Y8_CONFIG = ' + json.dumps(config) + ';\n', encoding='utf-8')
    for source_name, destination in [('y8-init.js', build_id + '-y8.js'), ('loader.js', build_id + '-loader.js')]:
        shutil.copy2(ROOT / 'tools/y8' / source_name, output / destination)
        names.append(destination)
    source_html = (source / 'index.html').read_text(encoding='utf-8')
    engine_config = json.loads(re.search(r'const GODOT_CONFIG = (\{[^\n]+\});', source_html)[1])
    engine_config['executable'] = build_id
    engine_config['mainPack'] = build_id + '.pck'
    engine_config['ensureCrossOriginIsolationHeaders'] = False
    engine_config['fileSizes'] = {name.replace('index.', build_id + '.', 1): size
                                  for name, size in engine_config['fileSizes'].items()}
    html = (ROOT / 'tools/y8/shell.html').read_text(encoding='utf-8')
    html = html.replace('__BUILD_ID__', build_id).replace('__ENGINE_CONFIG__', json.dumps(engine_config))
    (output / 'index.html').write_text(html, encoding='utf-8')
    names += ['index.html', config_name]
    manifest = {'platform': 'Y8', 'build': build_id, 'configuration': config, 'files': [
        {'name': name, 'bytes': (output / name).stat().st_size,
         'sha256': hashlib.sha256((output / name).read_bytes()).hexdigest()}
        for name in names]}
    (output / 'manifest.json').write_text(json.dumps(manifest, indent=2) + '\n', encoding='utf-8')
    names += ['manifest.json']
    archive_path = kit / (build_id + '-web.zip')
    with zipfile.ZipFile(archive_path, 'w', zipfile.ZIP_DEFLATED, compresslevel=9) as archive:
        for name in names:
            archive.write(output / name, name)
    with zipfile.ZipFile(archive_path) as archive:
        assert archive.testzip() is None
        assert 'index.html' in archive.namelist()
    print(f'Y8 browser build: {archive_path} ({archive_path.stat().st_size:,} bytes)')


if __name__ == '__main__':
    main()
