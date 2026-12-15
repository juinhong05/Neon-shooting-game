# Neon Shooting Game — Sixfold

A first-person survival shooter inside a six-sided neon city. Start with three lives. Wave one has a target of 12 kills and each new wave adds six to the target. Extra sentinels hunt you along the streets, around buildings and across cube edges. They gain health each wave and deal more damage as the run progresses. Move when a targeting line locks onto you, or take cover behind a building.

## Run

Use Godot 4.7 with a graphics device that supports the Forward+ renderer.

```powershell
git clone https://github.com/juinhong05/Neon-shooting-game.git
cd Neon-shooting-game
```

Import `project.godot` in Godot, wait for asset import to finish, and press **F5** to run the game. Press **Enter** or click **Deploy** to play. The generated assets are included, so Python is only needed when rebuilding them.

| Control | Action |
| --- | --- |
| W A S D | Move |
| Mouse | Aim |
| Left mouse | Fire or swing the sword. Hold to repeat. |
| Right mouse | Hold to aim down sights with a narrower field of view |
| Mouse wheel down or Q | Equip the next owned weapon, including the sword |
| Mouse wheel up | Equip the previous owned weapon |
| Shift | Sprint |
| Space | Jump away from the current surface |
| R | Reload |
| B | Open or close the armory. Combat pauses while shopping. |
| Esc | Pause or resume |

Follow a street straight across a bright edge to reach the next district. The rounded shell sets the direction of gravity at your feet. Your view turns with the surface while preserving your mouse aim.

Aim for the helmet to deal double bullet damage. Hits interrupt an enemy's charging shot. Gold hit markers indicate headshots, a confirmation appears after a kill, and a red arc points toward incoming damage. Enemies telegraph their locked aim point, giving you time to move or take cover.

Hunters close in and hold firing distance. Blue-marked flankers circle around your aim. Gold-marked heavies move more slowly, carry extra armor, and charge a stronger shot for longer. All three follow streets and gravity transitions to pursue you.

All enemies start with compact weapons that reach 8 metres and deal 6–7 damage per hit. From wave 3, hunters and heavies use 16-metre carbines. From wave 6, heavies switch to 28-metre weapons with a longer charge. Flankers keep their compact weapons. Base damage increases by one every two waves until it has gained 16 points, and each weapon upgrade adds two damage.

Open **Settings** from the title or pause screen to adjust mouse sensitivity, master volume, camera motion and desktop reflection quality. Settings are saved locally. **Credits** displays engine and third-party license notices.

The browser has its own **Graphics quality** selector. **Balanced** sharpens the 3D scene and adds neon glow. **High** raises the resolution further and adds edge smoothing, contact shading and denser weather. **Performance** lowers the render cost while keeping the HUD sharp.

## Districts

Rainport has falling rain and rippling pavement. Torii Ward has tiered roofs, lanterns, drifting petals and gates that span its avenues. Frostline has falling snow, cabins and snow-covered pines. Foundry is a furnace district of stacks and metal drums. Canopy has planted terraces and tree-lined streets. Star Array has observatory domes and illuminated masts. Weather falls toward its district’s own ground.

Rainport is the darkest district, with warm pools of streetlight on wet asphalt. Torii Ward uses warm dusk light, Frostline has bright overcast light, Foundry glows amber, Canopy catches a softer green daylight, and Star Array has a cool violet night. Each face has its own light sources. Haze and helmet fill blend as you round a corner.

The project uses Godot’s Forward+ renderer. Python builds curved curtain walls, swept eaves, pitched roofs, observatory domes, and articulated armored suits. It also generates the grain and normal maps for stone, metal and timber. Office panes show recessed interiors as the viewing angle changes. Street fixtures illuminate the avenues, a tracking spotlight follows a patrolling suit, and a helmet light follows the player's aim. Muzzle flashes light nearby surfaces.

## Armory and progression

You start with the **Pulse Carbine** and the **Neon Sabre**. Use the mouse wheel or **Q** to cycle between them. Guns you buy in the armory join the rotation and keep their ammunition when you switch. With the sabre drawn, aim toward a sentinel and left-click to slash. Each swing deals four damage to the nearest exposed enemy in its forward arc, within 2.5 metres. The sword uses no ammunition.

Each sentinel earns **10 credits**. Press **B** to buy a weapon or switch to one you own.

| Weapon | Price | Magazine | Role |
| --- | --- | --- | --- |
| Pulse Carbine | Starter | 18 | Standard automatic rifle |
| Kestrel Pistol | 40 | 12 | Fast reload, two damage per shot |
| Helix SMG | 80 | 36 | High rate of fire |
| Breach Shotgun | 140 | 6 | Six pellets per shell, effective within 26 m |
| Arc Lance | 200 | 8 | Four damage per shot |
| Bastion LMG | 300 | 48 | Sustained fire, two damage per shot |

Each gun comes with **four magazines total**: one loaded and three in reserve. The last shot immediately starts a reload if reserve rounds remain. Press **R** to top off early. Only rounds transferred to the gun are deducted from reserve. Changing weapons, advancing waves, and respawning preserve ammunition.

Reaching the kill target starts the next wave at your current position and restores your health. You keep your aim, current reload, credits, weapons and lives. Surviving enemies keep fighting and reinforcements join them. Wave one starts with 15 hunters for a 12-kill target. Later waves field up to 18 simultaneous hunters and larger reinforcement pools.

## Street supplies

Each face has a first-aid kit and an ammo cache on random open streets. Walk over a kit to restore up to 35 health, or over an ammo cache to collect up to one magazine for your equipped weapon. Supplies stay available when you are already full. Used supplies reappear elsewhere in the district after 16–24 seconds. The HUD points toward local supplies when you are hurt or low on ammo.

Each defeat costs one life and pauses combat on the death screen. While lives remain, click **Respawn** or press **Enter** when you are ready to return. You respawn on a street away from enemies with a brief shield. The wave continues with your kills, purchases, credits and surviving enemies intact. Lives carry across waves. Losing the last life ends the run, and **New run** starts again from wave one.

## Sound

The built-in audio is synthesized by the Python generator, including the layered firing transient, impact sounds, enemy charge cue, footsteps and district ambience. Enemy charge sounds use positional audio to help you locate nearby threats.

Each district has its own ambient loop and footstep sound. Footsteps follow distance traveled, so sprinting increases their cadence. Jumping plays a takeoff cue and landing adds an impact. Reloading tilts the weapon toward the camera, withdraws and seats the magazine, and cycles the bolt with two timed mechanical cues.

To replace the firing sound, click **Record firing sound** on the title or pause screen and make a short sound into the default microphone. Recording stops after 1.5 seconds or when you click **Stop recording**. The game previews the clip and saves it locally as `user://custom_pulse.wav` for subsequent runs. A silent take keeps the previous sound.

## Rebuild the city

Run `python tools/build_city.py` with Python 3 from the project folder, then let Godot reimport the files. The generator uses the Python standard library to author the cube shell, district architecture, weather emitters, signs, lighting, sentinels, all six guns, the sword, supply cases and the audio mix. Its fixed seed reproduces the same city. Godot animates weather, enemies and reloads, and handles input, combat and surface movement.

| Folder | Contents |
| --- | --- |
| `game/` | Gameplay, interface, surface movement, enemy routing and shaders |
| `tools/` | Python asset generators and Godot gameplay checks |
| `generated/` | Generated scenes, meshes, textures and sounds |
| `builds/` | Locally generated release ZIP, browser files and asset manifest |

With the Godot executable on your PATH, the following runs the arena checks, including each of the 24 directed edge crossings.

```powershell
godot --headless --editor --import --path .
godot --headless --path . --script res://tools/check_arena.gd
```

## Web export

### Y8 submission

The Y8 build, media, listing, and instructions are in `submission/y8/`. Start with `submission/y8/START-HERE.md`. Upload `submission/y8/sixfold-y8-r3-web.zip` in Y8's Builds tab. The full bundle is `submission/sixfold-y8-r3-submission-kit.zip`. Run `tools/build_y8.py` with the App ID, Game ID and Godot executable to regenerate the build.

### General browser export

The included **CrazyGames Web** preset uses the Compatibility renderer and a custom export template at `.tools/web_nothreads_release.zip`. To use the preset, obtain the matching Godot 4.7 export templates and place that template at the configured path, or select a matching template in the export settings. The preset writes to `submission/web/index.html`. Create that output folder before exporting and serve the exported files through an HTTP server to play in a browser.

For a checked release with a ZIP, engine notices and a SHA-256 manifest, run the build script with your Godot executable.

```powershell
python tools/build_game.py --godot "C:/path/to/Godot_v4.7-stable_win64_console.exe"
python -m http.server 8080 --bind 127.0.0.1 --directory builds/web
```

Open `http://127.0.0.1:8080` to play the result. The release archive is `builds/sixfold-web.zip`. This script regenerates assets, imports them, runs the gameplay checks and packages the browser export. Browser graphics use the Compatibility renderer, with a different reflection and shading feature set from the desktop Forward+ renderer.

## Asset provenance

See [ASSET_PROVENANCE.md](ASSET_PROVENANCE.md) for the current asset inventory, engine notices and audit limits. Current built-in artwork and sound are generated by the project scripts. Player microphone recordings stay in local user data. Earlier submission archives and Git history may contain the previous sound sample.
