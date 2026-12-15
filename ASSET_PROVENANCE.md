# Asset provenance and distribution notes

This record covers the current source tree and browser releases made by `tools/build_game.py`. Development uses AI-assisted code authoring. This inventory documents sources and license handling. Legal clearance requires a separate review.

## Game content

| Content | Source |
| --- | --- |
| Cube, architecture, furniture, weather and lights | `tools/build_city.py` and `tools/districts.py` generate the scenes and geometry |
| Armor, articulated characters and weapons | `tools/sentinel.py`, `tools/sculpt.py` and `tools/build_city.py` generate the meshes and assemblies |
| Surface maps and loading emblem | `tools/sculpt.py` generates seeded texture and normal maps and draws the cube emblem |
| Built-in audio | `tools/build_city.py` synthesizes waveforms using seeded noise and oscillators |
| Interface | Project code draws shapes and text using system fonts or Godot's fallback font |
| Combat effects | `game/combat_effects.gd` creates procedural particles and collapse animation |

The current game content is generated within this project. Models, animations, textures, music, logos, characters and other artwork from commercial games are not included in the new build. Tripo and Mixamo assets have not been added.

The previous firing sound used an excerpt from aradlaw's balloon-pop recording, documented as public domain at https://commons.wikimedia.org/wiki/File:Gunshots_8.ogg. The current generator replaces that excerpt with synthesis. The external sample has been removed from the current source tree and current export inputs. Historical Git commits and previously created submission archives can still contain the older version.

The microphone feature stores a player's recording in the local Godot user-data directory. Such recordings are outside the release archive. A player who redistributes a recording is responsible for having permission to use its contents.

## Engine and fonts

Godot is distributed under the MIT license and includes third-party components with their own notices. The game's Credits dialog displays the license and copyright information from the running engine. The build script also exports this information to `GODOT_LICENSES.txt` and includes it in the release ZIP. See https://godotengine.org/license and https://docs.godotengine.org/en/stable/about/complying_with_licenses.html.

System font files are resolved from the player's device. The project's interface does not copy Windows font files into the release. Godot's bundled fallback fonts are covered by the engine's component notices.

## Scope of the review

The review checked project sources, generated asset inputs and the current release file list. It did not perform a worldwide copyright or trademark clearance search. The game title and fictional weapon names have not received trademark clearance. Original generation and documented dependencies reduce reliance on third-party content, but cannot establish that every element is legally risk-free in every jurisdiction.

Use the ZIP and manifest in `builds/` for the current version. Earlier files under `submission/` predate this audit and this gameplay update.
