# Upload Sixfold to Y8

Revision r3, prepared 28 November 2026 for game 292983.

**Use sixfold-y8-r3-web.zip.** This revision reduces browser rendering work and accelerates line-of-sight checks in response to Y8's performance feedback.

1. Sign in to https://developer.y8.com/ and open Sixfold under your studio.
2. In Basic Info, copy the text from LISTING.md. Choose desktop only, landscape, English, and keyboard/mouse controls. Complete the AI Declaration accurately.
3. In Builds, upload **sixfold-y8-r3-web.zip**. It contains index.html at its root.
4. In Media, use the mapping below. All image files have the exact required dimensions. Upload the gameplay MP4 and wait for video processing.
5. Launch the build in Y8's preview. The loading screen identifies `sixfold-y8-r3`. Click Deploy, then test movement and combat through the first wave. If a Y8 ad appears, click Resume after it closes to capture the mouse.
6. If loading still fails, copy the preview URL, on-screen error, and browser/version. Do not resubmit until the hosted preview works. Check ordinary gameplay, Escape/Resume, armory, and tab-switch muting.
7. Resolve portal validation messages, then request review. REVIEW-RESPONSE-DRAFT.md contains an optional reply draft; it has not been sent.

## Media mapping

| Y8 slot | File(s) |
| --- | --- |
| Standard Screenshot | media/sixfold-standard-01-760x570.png and media/sixfold-standard-02-760x570.png |
| Widescreen Screenshot | media/sixfold-widescreen-01-1280x720.png and media/sixfold-widescreen-02-1280x720.png |
| Landscape Promo | media/sixfold-landscape-1920x1080.jpg |
| Portrait Promo | media/sixfold-portrait-1080x1920.jpg |
| Game Card Promo | media/sixfold-game-card-760x570.jpg |
| Gameplay Video | sixfold-gameplay-1280x720.mp4 |

The video is 20 seconds of continuous gameplay, H.264 MP4, 1280 × 720, 30 fps, with no title card, cuts, or promotional overlays. It is silent, as it is intended as a hover preview. Images and video show the current game using its web-compatible renderer.

## SDK configuration

App ID: `6af74413c0ba661c2a1d9bff`  
Game ID: `292983`

Y8 interstitials are configured with Game ID 292983. Deploy and New run request the `start` placement; Respawn requests `next`. Automatic wave transitions and active combat never request ads. Y8 controls availability and frequency. Guest play remains available if the SDK is unavailable, blocked, or returns no ad. Auto-login is disabled because the game has no account features. Real ad delivery still needs verification in the Y8-hosted preview; local tests verified initialization, callbacks, and game pause/mute behavior.

## Rebuild

From the project directory:

```powershell
python tools/build_y8.py --godot "D:/Godot_v4.7-stable_win64.exe/Godot_v4.7-stable_win64_console.exe" --app-id 6af74413c0ba661c2a1d9bff --game-id 292983
```

The browser files are generated in builds/y8/web and the upload ZIP in submission/y8. Run the build where Godot can write its temporary files. The pipeline checks that the exported game loads. Run `node tools/y8/check_sdk.cjs` for ad lifecycle tests and `python tools/package_y8.py` to validate and bundle the r3 kit.

## Sources

- Developer workflow: https://docs.y8.com/studio/overview/
- Game requirements: https://docs.y8.com/studio/game-requirements/
- Media specifications: https://docs.y8.com/studio/media/
- SDK initialization: https://docs.y8.com/sdk/intro/

See VALIDATION.md for completed checks and remaining portal verification. Publication is subject to Y8 review; this package has not been uploaded or submitted by this preparation task.
