# Sixfold on Y8 — validation

## Revision r3 · 28 November 2026

Upload `sixfold-y8-r3-web.zip`. The web build reduces the 3D resolution while rendering the HUD at full resolution. It removes positional shadows, glow and multisampling, and uses 80% fewer weather particles. Enemy line-of-sight checks reject whole districts whose bounds do not intersect the query before testing individual buildings.

The gameplay suite, focus/audio/ad suite, packed-game launch, and JavaScript SDK lifecycle suite passed. The r3 upload ZIP was also extracted and played in Chrome at 960 × 540 in a local cross-site iframe. The test loaded the game, clicked Deploy, verified mouse capture, and sampled browser frame intervals for six seconds of movement. The Y8 SDK request was blocked for both revisions to keep the gameplay measurements comparable. Y8's hosted preview and ad delivery still need verification.

| Build | Average FPS across two runs | Frames longer than 50 ms per run |
| --- | --- | --- |
| r2 | 8, 8 | 49, 57 |
| r3 | 30, 28 | 11, 6 |

These measurements describe this local browser test. Performance will vary by device.

## Revision r2 · historical checks

Prepared 18 November 2026 for game 292983.

## Outcome and limitations

The missing-ad report was confirmed: r1 deliberately omitted advertising configuration. Revision r2 supplies Game ID 292983 and calls Y8 interstitials from player-initiated Deploy/New run and Respawn actions.

Y8's hosted loading failure is **not yet reproduced**. The exact previous ZIP loaded in a fresh Chrome cross-site iframe with third-party-cookie restrictions and no cross-origin isolation. Its cold start took approximately 36 seconds. Subsequent tests were faster with warmed caches; these timings do not establish a performance improvement. Computer access to the open Y8 portal timed out, and the failing hosted preview URL was not available during preparation.

The new loading screen remains visible until Godot renders a frame, displays download/preparation status, and offers an error and Retry for startup failures. Runtime names include `sixfold-y8-r2` to reduce cached-resource mixing. The engine remains single-threaded without COOP/COEP requirements. These improvements do not prove that Y8's unknown hosted issue is resolved.

## Checks

| Check | Result |
| --- | --- |
| Gameplay regression suite | Zero failures |
| Native focus/audio/ad suite | Zero failures: combat freezes during ads, controls cannot resume it, focus changes preserve muting, and Resume restores selected volume |
| Exported PCK load | Passed the packed-game launch check |
| SDK lifecycle suite | Passed early/late loading, one initialization, Game ID, capped, thrown/rejected requests, blocked requests, shown ad, duplicate callbacks/requests, missing SDK |
| Exact r2 ZIP in a cross-site iframe | Menu rendered at 960 × 540; ready signal received; loader hidden only after readiness |
| Real SDK initialization | Official CDN SDK initialized with the supplied App ID and Game ID; ad provider reported |
| In-game ad lifecycle | Controlled callback triggered by Deploy shows PAUSED, releases pointer, then permits Resume to recapture it |
| Pointer-lock race | Late Deploy pointer capture is released while an ad is active |
| Blocked SDK | Game loads and Deploy captures the pointer with Y8 CDN requests blocked |
| Missing game pack | Loader failure and Retry tested instead of a blank canvas |

Environment: isolated Chrome via Playwright; 1280 × 720 host viewport. Host `http://localhost:8097/host`; iframe `http://127.0.0.1:8097/game/index.html`. The Browser plugin was unavailable. No test ads, fake SDK, or test controls are packaged in the production ZIP.

Commands: `tools/build_y8.py`, `tools/check_arena.gd`, `tools/check_platform.gd`, `node tools/y8/check_sdk.cjs`, and temporary `.tools/y8-review-qa.cjs`. Logs/screenshots: `builds/y8-review/`. `tools/package_y8.py` checks image/video dimensions and sizes, decodes video, verifies ZIP integrity and configuration, and writes SHA-256 checksums.

Real Y8 ad delivery was **not** verified. The browser ad-display test uses a controlled callback after real SDK initialization to verify the game's behavior, not inventory or monetization eligibility. SDK provider/consent initialization was observed locally. Deliberate network blocking produces expected failed requests; other service/favicon requests can log 404 locally. Successful loading tests had no game asset failure.

## Ad behavior

Ads are requested only following Deploy/New run or Respawn. Waves, kills, reloading, shopping, and ordinary Resume never request an ad. Gameplay pauses and master audio mutes in the SDK before-ad callback. Skipped, blocked, unavailable, or rejected requests leave ordinary play available. After an ad, Resume restores pointer capture and the chosen volume. The fresh click is required for reliable browser pointer lock and prevents combat continuing without aim control.

Y8 controls frequency and availability. No rewarded ads, banners, third-party ads, purchases, or account requirement were added.

## Before resubmission

1. Upload `sixfold-y8-r2-web.zip`, not the whole kit.
2. Verify a cold launch in Y8's own preview; the loading screen identifies r2.
3. Verify a Y8 house/test ad when available, muted gameplay during it, and playable combat after Resume.
4. Test another ad request to exercise Y8's capped/unavailable path.
5. If loading fails, supply the preview URL, on-screen error, and browser/version. The hosted issue remains open until this evidence is checked.

Existing gameplay media remains valid. Cross-browser, low-memory performance, and successful microphone recording were not newly certified. No upload or message to Y8 was performed.

Sources: https://docs.y8.com/sdk/advertising/ and https://docs.y8.com/sdk/ad-placement-guidelines/.
