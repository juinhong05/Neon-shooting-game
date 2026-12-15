"""Validate and bundle the prepared Y8 build, media and listing."""
import hashlib
import json
from pathlib import Path
import re
import subprocess
import zipfile

from PIL import Image
import imageio_ffmpeg

ROOT = Path(__file__).resolve().parents[1]
KIT = ROOT / 'submission/y8'
BUILD_ID = 'sixfold-y8-r3'
EXPECTED = {
    'sixfold-standard-01-760x570.png': (760, 570),
    'sixfold-standard-02-760x570.png': (760, 570),
    'sixfold-widescreen-01-1280x720.png': (1280, 720),
    'sixfold-widescreen-02-1280x720.png': (1280, 720),
    'sixfold-landscape-1920x1080.jpg': (1920, 1080),
    'sixfold-portrait-1080x1920.jpg': (1080, 1920),
    'sixfold-game-card-760x570.jpg': (760, 570),
}


def main():
    for name, size in EXPECTED.items():
        file = KIT / 'media' / name
        with Image.open(file) as image:
            assert image.size == size, (name, image.size)
            image.verify()
        limit = 2_000_000 if size == (760, 570) else 5_000_000
        assert 0 < file.stat().st_size <= limit
    video = KIT / 'sixfold-gameplay-1280x720.mp4'
    assert 0 < video.stat().st_size < 50_000_000
    probe = subprocess.run([imageio_ffmpeg.get_ffmpeg_exe(), '-i', str(video),
                            '-f', 'null', '-'], capture_output=True, text=True, check=True)
    assert '1280x720' in probe.stderr and 'Video: h264' in probe.stderr
    duration = re.search(r'Duration: (\d+):(\d+):(\d+\.\d+)', probe.stderr)
    assert duration
    hours, minutes, seconds = map(float, duration.groups())
    length = hours * 3600 + minutes * 60 + seconds
    assert length >= 15
    build = KIT / (BUILD_ID + '-web.zip')
    with zipfile.ZipFile(build) as archive:
        assert archive.testzip() is None
        assert 'index.html' in archive.namelist()
        assert all('/' not in name for name in archive.namelist())
        config = archive.read(BUILD_ID + '-config.js').decode()
        assert '6af74413c0ba661c2a1d9bff' in config and '292983' in config
        assert '"ads": true' in config
        integration = archive.read(BUILD_ID + '-y8.js').decode()
        assert 'autoLogin: false' in integration and 'gameId: config.gameId' in integration
        assert 'beforeAd:' in integration and 'afterAd:' in integration
        assert BUILD_ID + '-loader.js' in archive.namelist()
        assert 'https://cdn.y8.com/minimal-sdk/2-0/y8.min.js' in archive.read('index.html').decode()
        uncompressed = sum(item.file_size for item in archive.infolist())
    files = [build, video, *[KIT / 'media' / name for name in EXPECTED],
             *[KIT / name for name in ['START-HERE.md', 'LISTING.md', 'VALIDATION.md', 'REVIEW-RESPONSE-DRAFT.md']]]
    manifest = {'prepared': '2026-11-28', 'build': BUILD_ID, 'app_id': '6af74413c0ba661c2a1d9bff',
                'game_id': '292983', 'ads': True, 'web_uncompressed_bytes': uncompressed,
                'video_seconds': length, 'files': [
                    {'path': path.relative_to(KIT).as_posix(), 'bytes': path.stat().st_size,
                     'sha256': hashlib.sha256(path.read_bytes()).hexdigest()} for path in files]}
    manifest_file = KIT / 'manifest.json'
    manifest_file.write_text(json.dumps(manifest, indent=2) + '\n', encoding='utf-8')
    archive_path = ROOT / ('submission/' + BUILD_ID + '-submission-kit.zip')
    with zipfile.ZipFile(archive_path, 'w', zipfile.ZIP_DEFLATED, compresslevel=6) as archive:
        for path in [*files, manifest_file]:
            archive.write(path, path.relative_to(KIT).as_posix())
    with zipfile.ZipFile(archive_path) as archive:
        assert archive.testzip() is None
    print(json.dumps({'kit': str(archive_path), 'kit_bytes': archive_path.stat().st_size,
                      'web_zip_bytes': build.stat().st_size, 'web_uncompressed_bytes': uncompressed,
                      'images': len(EXPECTED), 'video_seconds': length, 'video_bytes': video.stat().st_size}, indent=2))


if __name__ == '__main__':
    main()
