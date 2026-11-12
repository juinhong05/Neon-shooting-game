# Neon Shooting Game — Sixfold

A first-person survival shooter inside a six-sided neon city. Start with three lives. Wave one has a target of 12 kills and each new wave adds six to the target. Extra sentinels hunt you along the streets, around buildings and across cube edges. They gain health and deal more damage each wave. Move when a red targeting line locks onto you, or take cover behind a building.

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
| Mouse wheel down or Q | Equip the next owned weapon, including the sword |
| Mouse wheel up | Equip the previous owned weapon |
| Shift | Sprint |
| Space | Jump away from the current surface |
| R | Reload |
| B | Open or close the armory. Combat pauses while shopping. |
| Esc | Pause or resume |

Follow a street straight across a bright edge to reach the next district. The rounded shell sets the direction of gravity at your feet. Your view turns with the surface while preserving your mouse aim.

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

Each defeat costs one life. While lives remain, you respawn on a street away from enemies with a brief shield. The wave continues with your kills, purchases, credits and surviving enemies intact. Lives carry across waves. Losing the last life ends the run, and **New run** starts again from wave one.

## Sound

The carbine combines recorded balloon-pop foley with a synthesized pulse. The 0.32-second foley excerpt comes from aradlaw’s public-domain recording. The remaining effects are synthesized in Python. [Original recording and license](https://commons.wikimedia.org/wiki/File:Gunshots_8.ogg)

Each district has its own ambient loop and footstep sound. Footsteps follow distance traveled, so sprinting increases their cadence. Jumping plays a takeoff cue and landing adds an impact. Reloading tilts the weapon toward the camera, withdraws and seats the magazine, and cycles the bolt with two timed mechanical cues.

To replace the firing sound, click **Record firing sound** on the title or pause screen and make a short sound into the default microphone. Recording stops after 1.5 seconds or when you click **Stop recording**. The game previews the clip and saves it locally as `user://custom_pulse.wav` for subsequent runs. A silent take keeps the previous sound.

## Rebuild the city

Run `python tools/build_city.py` with Python 3 from the project folder, then let Godot reimport the files. The generator uses the Python standard library to author the cube shell, district architecture, weather emitters, signs, lighting, sentinels, all six guns, the sword, supply cases and the audio mix. Its fixed seed reproduces the same city. Godot animates weather, enemies and reloads, and handles input, combat and surface movement.

| Folder | Contents |
| --- | --- |
| `game/` | Gameplay, interface, surface movement, enemy routing and shaders |
| `tools/` | Python asset generators and Godot gameplay checks |
| `generated/` | Generated scenes, meshes, textures and sounds |
| `audio/` | Recorded source audio used in the firing sound |

With the Godot executable on your PATH, the following runs the arena checks, including each of the 24 directed edge crossings.

```powershell
godot --headless --editor --import --path .
godot --headless --path . --script res://tools/check_arena.gd
```

## Web export

The included **CrazyGames Web** preset uses the Compatibility renderer and a custom export template at `.tools/web_nothreads_release.zip`. To use the preset, obtain the matching Godot 4.7 export templates and place that template at the configured path, or select a matching template in the export settings. The preset writes to `submission/web/index.html`. Create that output folder before exporting and serve the exported files through an HTTP server to play in a browser.
