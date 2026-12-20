# Third-party asset licensing (offline game)

Only the following third-party files/samples influence the shipped game. All other game code, 3D geometry, procedural textures, icon, compositions and synthesized tones are original to this repository.

| Assets used | Source | License |
|---|---|---|
| `assets/audio/sfx/glass_*.ogg`, `wood_*.ogg`, `plank.ogg`, `bell.ogg` | [Kenney Impact Sounds](https://kenney.nl/assets/impact-sounds), as mirrored with source attribution in [GeorgeQLe/assets-sfx-combat](https://github.com/GeorgeQLe/assets-sfx-combat) | Creative Commons Zero **CC0 1.0** |
| `assets/audio/sfx/ui_click.ogg`, `ui_select.ogg` | [Kenney UI Audio](https://kenney.nl/assets/ui-audio), mirrored in [Calinou/kenney-ui-audio](https://github.com/Calinou/kenney-ui-audio) | **CC0 1.0**, see `Kenney-UI-CC0.txt` |
| `assets/fonts/Rajdhani-Bold.ttf` and `Rajdhani-Medium.ttf` | [Google Fonts: Rajdhani](https://github.com/google/fonts/tree/main/ofl/rajdhani) | **SIL Open Font License 1.1**, see `Rajdhani-OFL.txt` |
| World scores, menu theme and percussion (`assets/audio/music/*.ogg`) — original compositions rendered with samples from **GeneralUser GS v2.0.3** by S. Christian Collins (soundfont itself **not** shipped) | [GeneralUser GS](https://github.com/mrbumpy409/GeneralUser-GS) @ commit `97049183643d5fc5a9322a69c5b09efb667c6c3a` (SHA-256 `9575028c…688cfe`), rendered offline with tinysoundfont | **GeneralUser GS License v2.0** — unrestricted use for music creation, private or commercial, including profit from recordings; copy in `GeneralUser-GS-LICENSE.txt` |
| `assets/textures/pbr/*_detail_*.png` (wood, ice, alloy) | CC0 photo scans: Poly Haven **wood_planks** (polyhaven.com/a/wood_planks) and ambientCG **Ice004** / **Metal011** (ambientcg.com/a/Ice004, ambientcg.com/a/Metal011) | Creative Commons Zero **CC0 1.0** |

Kenney CC0 does not require attribution but we credit the maker. The font has an attribution/license preservation requirement. If replacing a source sample, verify its license before publishing.

All compositions are original to this game (no copyrighted commercial tracks or soundalikes). The world scores, menu theme and adaptive percussion stem are orchestrated with sampled instruments from the **GeneralUser GS v2.0.3** soundfont and rendered offline by `tools/render_orchestral_soundtracks.py` (the SF2 bank is a build-time tool, never included in the game or repository). Loop beds, short tonal cues and SFX remain synthesised by `tools/generate_soundtracks.py`. Every loop is rendered around the same 112 BPM / 24-bar (51.428571 s = 2 268 000 samples) grid with circular reverb wrap (no crossfade dip or seam click), presence/air tone shaping and FFmpeg-measured EBU R128 mastering with a true-peak guard below −1 dBTP.

### Original soundtracks, loop beds and tonal cues

Orchestrated pieces (`tools/render_orchestral_soundtracks.py`, GeneralUser GS samples, 24 bars @ 112 BPM, Ogg Vorbis 44.1 kHz stereo, looped as a whole stream):

| Assets | Content | Format |
|---|---|---|
| `assets/audio/music/woodland_overture.ogg` | Woodworks — G major storybook overture: piano broken chords, nylon guitar, flute melody, oboe counter-line, solo violin, strings + horns pad, acoustic bass, pizzicato, glockenspiel, harp glissandi | ~0.95 MB, −16.0 LUFS |
| `assets/audio/music/glacier_prism.ogg` | Glacier — D major crystalline prism: celesta + music box + glockenspiel, vibraphone blooms, glassy crystal, flute interlude, solo violin, choir + strings pad, fretless/contrabass, harp glissandi | ~0.98 MB, −16.0 LUFS |
| `assets/audio/music/forge_velocity.ogg` | Forge — C minor heroic drive: trumpet/brass-section theme, driving string + contrabass ostinato, picked electric bass, horns power chords, choir, trombone stabs, timpani, glockenspiel sparks | ~1.03 MB, −15.5 LUFS |
| `assets/audio/music/marble_workshop.ogg` | Menu — C major welcome: piano melody + comping, strings, horns, flute B-section, celesta sparkles, harp, glockenspiel, solo violin, acoustic bass | ~1.08 MB, −16.0 LUFS |
| `assets/audio/music/pace_percussion.ogg` | Adaptive race drum stem — hybrid Electronic kit (kick/snare/toms/crash/open hats), procedural 16th hats, shaker, clap and rim layers | ~0.9 MB, −18.0 LUFS |

Procedural loop beds, SFX and short cues (`tools/generate_soundtracks.py`):
| `assets/audio/sfx/airrush.ogg` | 5.6 s stereo wind bed, breathing noise bands | 44.1 kHz stereo Vorbis, -18 LUFS |
| `assets/audio/sfx/wood_roll.ogg`, `bridge_timber_roll.ogg`, `bridge_ice_roll.ogg`, `bridge_steel_roll.ogg` | 3.0 s / 2.0 s stereo rolling loops per surface | 44.1 kHz stereo Vorbis, -17..-19 LUFS |
| `assets/audio/sfx/mechanism_loop.ogg` | 2.0 s clockwork gear whirr with eight pawl clicks | 44.1 kHz stereo Vorbis, -19 LUFS |
| `assets/audio/sfx/boost.ogg`, `start.ogg`, `count.ogg`, `checkpoint.ogg`, `finish.ogg`, `fanfare.ogg` | Tonal one-shot cues (ignition sweep, rising mallet triad, countdown tick, two-note checkpoint chime, resolved finish arpeggio, victory fanfare) | 44.1 kHz Vorbis, RMS-calibrated short cues / -14.5..-15.5 LUFS long cues |

The mixer (`scripts/audio.gd`) references these stems at a shared -16..-19 LUFS level; its trim constants (`MUSIC_TRIM_DB`, `PERC_TRIM_DB`, `AIR_TRIM_DB`, `ROLL_TRIM_DB`) lift the background bed to an audible mobile level while every relative duck, fade, crossfade and warning-priority rule is unchanged.


### Original v0.8 rubber bumper sounds

`assets/audio/sfx/bumper_soft.ogg` and `assets/audio/sfx/bumper_hard.ogg` are original algorithmically synthesized sounds, reproducible using `tools/generate_bump_sounds.py`. They are not redistributions of third-party audio.

### Original v0.10 satin lacquer map

`assets/textures/lacquer_micro.png` (pigment grain / flecks / roughness) and `assets/textures/lacquer_normal.png` (tileable enamel orange-peel + scuff micro-normal) are original deterministic procedural textures. Recreate both with `tools/generate_lacquer_micro.py`; no third-party sample/image assets are included.

### Derived ORM maps, macro breakup and studio environment (1.189–1.190)

- `assets/textures/pbr/{wood,ice,alloy}_detail_orm.png` (R = AO, G = roughness, B = metallic) are derived offline from the existing CC0 detail sets above by `tools/build_pbr_orm.py`; the underlying scans keep their CC0 1.0 licence.
- `assets/textures/pbr/macro_breakup.png` is an original periodic spectral-noise map generated by the same script.
- `assets/textures/env/studio_env.png` is an original deterministic 2048×1024 equirect studio map (warm/cool softbox cores, cyan strip, ceiling fill) generated by `tools/generate_studio_env.py` (numpy/PIL); no third-party panorama is used.
- No light-cookie textures ship (the GL Compatibility prototype was removed after QA showed no visible projection).
- `assets/textures/materials/ice_craze.png` and `alloy_brush.png` are original deterministic procedural data maps generated by `tools/build_material_maps.py`; no third-party textures are used. They are linear data (never bind them with `source_color`) and ship with tracked `.import` files that enable mipmaps.
- `assets/textures/materials/micro_normal.png`, `wood_detail.png` and `marble_patina.png` are original deterministic procedural data maps generated by `tools/build_detail_maps.py` (512px, tileable, mipmapped, linear data); no third-party textures are used.

### CC0 PBR surface detail pack (v1.172)

`assets/textures/pbr/wood_detail_*`, `ice_detail_*`, `alloy_detail_*` were built offline from the three CC0 1.0 photo-scanned material sets listed in the table above by `tools/build_pbr_pack.py` (1K source maps -> 1024/512 PNG). The script re-tones the albedo luminance around the previous procedural means so existing per-biome `timber_color` tints keep their calibrated brightness, stretches the scanned roughness into the finish bands read by `shaders/wood.gdshader`, boosts the tangent-space normals, rotates the plank set 90 degrees so boards run along the track, and adds authored anisotropic brushing (albedo, roughness and micro normal slope) to the alloy set. Albedo PNGs carry roughness in the alpha channel; normal PNGs are OpenGL tangent-space maps. Only the packed PNGs ship; the CC0 originals are not redistributed.

### Original Blender-authored hero landmarks (v1.174)

All `assets/models/*.glb` meshes (`hero_woodworks`, `hero_glacier`, `hero_forge`, `sail_woodworks`, `detail_ice_branch`, `detail_forge_collar`, `detail_bumper_band`, `detail_bumper_cap`, `detail_block_top`, `detail_block_foot`, `spire_woodworks`, `shrub_woodworks`, `spire_glacier`, `shrub_glacier`, `spire_forge`, `crown_forge`, `bumper_column`, `sector_sign`, `sector_post`) and their baked `.res` counterparts are original artwork generated for this repository by `tools/blender_hero_models.py` (run with Blender 4.5 LTS; Blender itself is not redistributed) and baked by `tools/bake_authored_heroes.gd`. No third-party models, textures or scans are included in these files.
