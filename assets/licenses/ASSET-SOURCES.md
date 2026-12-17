# Third-party asset licensing (offline game)

Only the following third-party files ship with the game. All other game code, 3D geometry, procedural textures, icon and synthesized soundtrack/tones are original to this repository.

| Assets used | Source | License |
|---|---|---|
| `assets/audio/sfx/plank.ogg`, `bell.ogg` | [Kenney Impact Sounds](https://kenney.nl/assets/impact-sounds), as mirrored with source attribution in [GeorgeQLe/assets-sfx-combat](https://github.com/GeorgeQLe/assets-sfx-combat) | Creative Commons Zero **CC0 1.0** |
| `assets/fonts/Rajdhani-Bold.ttf` and `Rajdhani-Medium.ttf` | [Google Fonts: Rajdhani](https://github.com/google/fonts/tree/main/ofl/rajdhani) | **SIL Open Font License 1.1**, see `Rajdhani-OFL.txt` |

Kenney CC0 does not require attribution but we credit the maker. The font has an attribution/license preservation requirement. If replacing a source sample, verify its license before publishing.

Music and tonal cues were algorithmically authored for this game by `tools/generate_assets.py` (no copyrighted commercial tracks or soundalikes).


### Original soundtrack, Foley and race signals

The current three circuit scores, menu clicks, launch/countdown/results, driving/wind beds,
impacts, bumpers, jump and landing families are original composition and synthesis; no samples
or stems were copied from other games, commercial tracks or the historical CC0 UI/impact files
they replace. Their build recipes are `tools/generate_circuit_scores.py`,
`tools/generate_race_foley.py` and `tools/generate_race_signals.py`.
Legacy Kenney attribution texts are kept for historical revisions.

### Original v0.10 satin lacquer map

`assets/textures/lacquer_micro.png` is an original deterministic procedural texture. Recreate it with `tools/generate_lacquer_micro.py`; no third-party sample/image assets are included.

### Original circuit card images

The three `assets/textures/circuit_*.webp` cards are cropped captures of the actual Godot project, taken from the rebuilt scene at `293c5e9`. They contain no sourced photographs, interface overlays, or generated scenery that is not in the game. The gallery loads three small 640×284 assets rather than rendering new viewports.

To refresh them, run Godot 4.5.1 with the Compatibility renderer at 960×540 on a desktop or virtual display. Use temporary XDG directories to isolate the capture from personal saves:

```sh
work=$(mktemp -d)
mkdir -p "$work/cache" "$work/config" "$work/data" "$work/photos"
XDG_CACHE_HOME="$work/cache" XDG_CONFIG_HOME="$work/config" XDG_DATA_HOME="$work/data" godot \
  --path . --editor --headless --import --quit
XDG_CACHE_HOME="$work/cache" XDG_CONFIG_HOME="$work/config" XDG_DATA_HOME="$work/data" godot \
  --path . --rendering-method gl_compatibility --resolution 960x540 --fixed-fps 60 \
  --script res://tools/capture_circuit_gallery.gd -- "$work/photos"
python tools/build_circuit_cards.py "$work/photos" assets/textures
```
