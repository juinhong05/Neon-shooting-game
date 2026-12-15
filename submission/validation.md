# Submission validation

Prepared on 13 November 2026 for a desktop Basic Launch.

## Build

- Godot 4.7 stable, official web template, single thread, Compatibility renderer.
- The production game is in `sixfold-web.zip`, with `index.html` at the archive root.
- Seven exported files total 41,445,557 bytes (41.45 MB decimal), below the 50 MB limit for Basic Launch without the SDK.
- The production export excludes tests, source-generation tools, and submission artwork.
- The CrazyGames SDK is omitted for this Basic Launch build.

## Verified

- The existing automated arena suite passes with zero failures after the changes. It exercises all 24 directed edge crossings, firing, reloads, weapons, purchases, supplies, survival lives, and six successive wave completions.
- The suite also passed with native Compatibility rendering before the browser integration changes. Screenshots confirmed the city, lighting, glass, weather, and HUD rendered.
- The exported game loaded and ran in the app's Chromium browser.
- The menu, gameplay HUD, and armory were visually checked at a 907 × 510 iframe size.
- Deploy entered gameplay. Firing eliminated sentinels and the automatic respawn resumed gameplay.
- The armory opened with B. Esc displayed the pause screen in the initial browser build.
- Denying microphone access through the iframe permissions policy displayed “Microphone unavailable” and left Deploy available.
- The final headless gameplay suite passes with zero failures, and the final production export completes successfully.
- All three final JPEG covers have the required dimensions.
- Both MP4 previews are H.264, silent, approximately 18 seconds long, and below 50 MB each. Their opening frames use the matching cover artwork.

## Remaining browser verification

Chrome and Edge QA windows were launched with isolated profiles. Computer Use then stopped because it could not determine the Windows browser URL confidently enough to enforce its policy. Results from those windows could not be verified.

The complete-wave automated checks passed in native Godot. A complete wave through browser input is still pending. The final respawn mouse-recapture adjustment also needs a browser retest. Sustained browser frame rate, low-memory hardware, and successful microphone recording were not measured or verified.

Browser automation timed out while attempting to manage focus after a pointer-lock click, leaving the firing button held during that automated session. A fresh manual Chrome/Edge session should check ordinary click release, aiming, Esc, Resume, B, reloading, and a full wave.

The game uses stylized sci-fi combat against armored sentinels. Platform content approval and final acceptance remain CrazyGames' review decisions.

## Reproduce

Export the `CrazyGames Web` preset in Godot 4.7. Its matching release template is available locally at `.tools/web_nothreads_release.zip`. Run `python -m http.server 8078 --bind 127.0.0.1 --directory submission` from the project folder and open `http://127.0.0.1:8078/web/`.

Run the existing automated suite with `godot --headless --path . --script res://tools/check_arena.gd`. The `Browser QA` preset provides a separate build containing those tests. The local `qa/automated/index.html` wrapper starts the suite and displays its output.

The video capture can be reproduced with `godot --path . --rendering-method gl_compatibility --script res://tools/capture_preview.gd --write-movie submission/qa/gameplay.avi --fixed-fps 30 --disable-vsync`.

## Requirements checked

- [CrazyGames technical requirements](https://docs.crazygames.com/requirements/technical/)
- [CrazyGames cover and video specifications](https://docs.crazygames.com/requirements/game-covers/)
- [Godot web export guidance](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_web.html)
