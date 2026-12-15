"""Build and verify a browser distribution with assets and license notices."""
import argparse
import hashlib
import json
from pathlib import Path
import subprocess
import sys
import zipfile

ROOT = Path(__file__).resolve().parents[1]


def run(*command):
    subprocess.run([str(part) for part in command], cwd=ROOT, check=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--godot", required=True, help="Path to the Godot 4.7 executable")
    args = parser.parse_args()
    version = subprocess.check_output([args.godot, "--version"], text=True).strip()
    if not version.startswith("4.7."):
        parser.error("Use Godot 4.7 with the matching web export template.")
    template = ROOT / ".tools/web_nothreads_release.zip"
    if not template.is_file():
        parser.error("Install the Godot 4.7 web template at .tools/web_nothreads_release.zip.")
    output = ROOT / "builds/web"
    output.mkdir(parents=True, exist_ok=True)
    run(sys.executable, ROOT / "tools/build_city.py")
    run(args.godot, "--headless", "--editor", "--import", "--path", ROOT)
    run(args.godot, "--headless", "--path", ROOT, "--script", "res://tools/check_arena.gd")
    run(args.godot, "--headless", "--path", ROOT, "--export-release", "CrazyGames Web", output / "index.html")
    # Export can return zero even if an OS-level temporary save corrupted the PCK.
    probe = subprocess.run([args.godot, "--headless", "--main-pack", str(output / "index.pck"),
                            "--quit-after", "2"], cwd=ROOT, capture_output=True, text=True)
    if probe.returncode or "ERROR:" in probe.stdout + probe.stderr:
        raise RuntimeError("The exported game failed its load check:\n" + probe.stdout + probe.stderr)
    run(args.godot, "--headless", "--path", ROOT, "--script", "res://tools/export_licenses.gd", "--", output / "GODOT_LICENSES.txt")
    for name in ["ASSET_PROVENANCE.md", "README.md"]:
        (output / name).write_bytes((ROOT / name).read_bytes())
    # An explicit file list keeps stale screenshots and older releases out of the ZIP.
    names = ["index.html", "index.js", "index.wasm", "index.pck", "index.png", "index.audio.worklet.js",
             "index.audio.position.worklet.js", "GODOT_LICENSES.txt", "ASSET_PROVENANCE.md", "README.md"]
    files = [output / name for name in names]
    for path in files:
        if not path.is_file() or path.stat().st_size == 0:
            raise RuntimeError(f"Missing or empty build output: {path.name}")
    manifest = {"engine": version, "files": [
        {"name": path.name, "bytes": path.stat().st_size,
         "sha256": hashlib.sha256(path.read_bytes()).hexdigest()}
        for path in files
    ]}
    manifest_path = output / "manifest.json"
    manifest_path.write_text(json.dumps(manifest, indent=2) + "\n", encoding="utf-8")
    archive_path = ROOT / "builds/sixfold-web.zip"
    pending_archive = archive_path.with_suffix(".zip.tmp")
    with zipfile.ZipFile(pending_archive, "w", zipfile.ZIP_DEFLATED, compresslevel=9) as archive:
        for path in [*files, manifest_path]:
            archive.write(path, path.name)
    with zipfile.ZipFile(pending_archive) as archive:
        if archive.testzip() is not None:
            raise RuntimeError("The build archive failed its integrity check.")
    pending_archive.replace(archive_path)
    print(f"Verified browser build: {archive_path}")


if __name__ == "__main__":
    main()
