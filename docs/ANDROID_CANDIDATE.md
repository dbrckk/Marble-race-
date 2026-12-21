# Android consolidated candidate — 2026-12-15

## Next candidate (unverified upload gate) — 1.218.0-rc, versionCode 232

**Added 17 December 2026.** Not yet built by GitHub Actions and not yet
validated on a physical handset; do not upload it as the verified package
below until the full `verify.yml` run is green.

- **Daily Dash streak milestones (21 December 2026, 1.218.0-rc):**
  milestones 3/7/14/30/60/100 days, next-goal copy on the menu daily card,
  milestone/countdown in the Daily results summary, and share text with the
  streak goal/milestone plus Play Store URL. New regression
  `daily_milestones` wired into `verify.yml`.
- **Android safe-area HUD (21 December 2026, 1.217.0-rc):** HUD root offsets
  inset by the scaled `DisplayServer.get_display_safe_area()` on mobile
  (clamped to 8% per side) so timer, place, top racers and touch controls stay
  clear of notches/cutouts; zero insets on desktop/headless. New regression
  `safe_area` wired into `verify.yml`; real handset validation still pending.
- **Ads privacy completion (21 December 2026, 1.216.0-rc):** UMP/ads now
  initialize for rewarded OR interstitial-only configs; the skin shop exposes
  `PRIVACY OPTIONS` when `PrivacyOptionsRequirementStatus.REQUIRED` and calls
  the Poing v5.1.0 `show_privacy_options_form`; consent is re-read on
  dismissal and withdrawn consent destroys loaded ads (UNKNOWN/REQUIRED stay
  closed). Preflight rejects Google's sample AdMob app ID. New regression
  `ads_privacy` wired into `verify.yml`.
- **Play Store release preparation (21 December 2026, 1.215.0-rc):**
  refreshed `docs/store/` icon/feature graphic/boot splash and six 1920×1080
  screenshots from 1.215.0-rc renders; `assets/textures/boot_splash.png`
  synced; `ci/build_play_release.sh` reads the Play preset version
  name/code dynamically (1.0.0 / code 229) for `play-release-info.txt`; new
  `docs/PLAY_STORE_FINAL_CHECKLIST_FR.md` lists validation evidence and
  owner-only Play Console blockers. No gameplay changes.
- **Unified Escape/back navigation (21 December 2026, 1.214.0-rc):**
  `_dispatch_back()` gates `_on_back_request()` to one call per frame;
  `ui_cancel` (Escape) and `NOTIFICATION_WM_GO_BACK_REQUEST` share it, so
  Escape closes dialogs/menus and a same-frame Android back double event
  cannot pause then resume. `P` keeps its direct pause shortcut. New
  regression `escape_navigation` wired into `verify.yml`.
- **Master volume preference (20 December 2026, 1.213.0-rc):**
  `audio/volume_index` stores LOW / NORMAL / HIGH (Master bus -8 / 0 / +2 dB)
  with `_apply_master_volume()` and `cycle_volume()` in `scripts/audio.gd`;
  the menu options grid gains `volume_button` (`AudioVolumePreference`),
  completing the 2×4 layout. Default NORMAL keeps the historical 0 dB mix.
  New regression `audio_volume` wired into `verify.yml`.
- **Android back navigation (20 December 2026, 1.212.0-rc):**
  `NOTIFICATION_WM_GO_BACK_REQUEST` is handled by `_on_back_request()` in
  `scripts/hud.gd`: closes dialogs/sector map, pauses or resumes a race,
  returns to the main menu from results/perks/shop/save-restore/lobby, and
  quits the app from the main menu only on mobile. New regression
  `back_navigation` wired into `verify.yml`.
- **FOCUS HUD pause toggle (20 December 2026, 1.211.0-rc):** the race pause
  menu now offers `HUD: FULL / FOCUS` through `pause_hud_button`
  (`HudFocusPause`); `_refresh_hud_focus_labels()` keeps the main-menu button,
  pause button and `controls/hud_focus` in sync, and toggling while paused
  hides or restores TOP RACERS, speed and ghost PB immediately. `hud_focus`
  regression extended.
- **Lumen & patina pass (20 December 2026, 1.210.0-rc):** soft-knee dual-ring
  bloom plus a hot-only six-tap anamorphic streak (`bloom_streak` 0.30/0.55,
  cool streak tint) and per-biome `highlight_tone`; existing pendant practicals
  retuned per biome (energy 0.30/0.36, range 22/25, Economy unchanged); studio
  environment upgraded to 2048×1024; new tileable `marble_patina.png` sampled
  triplanar in `marble.gdshader` (`patina_strength` 0.55/0.85), blocky voxel
  sparkles replaced by soft round dots and marble highlights/clearcoat calmed.
  Tests extended without new verify entries; full local suite 104/104 PASS.
- **FOCUS HUD mode (20 December 2026, 1.209.0-rc):** persistent
  `controls/hud_focus` preference and `HUD: FULL / FOCUS` menu button hide
  TOP RACERS, speed and ghost PB panels for crowded 30-marble races while
  keeping timer, place, course header, progress, radar, boost, hazards, guide
  and touch controls; FULL remains default. New regression `hud_focus` wired
  into `verify.yml`.
- **Per-biome first-race guide (20 December 2026, 1.208.0-rc):** `guide_seen_tracks`
  and `controls/guide_seen_track_0..2` replace the single global guide flag,
  with legacy `woodworks_guide_seen` migrated; each circuit shows the guide
  once on its first unfinished layout. New regression `biome_guide` wired into
  `verify.yml`.
- **All-circuit first-race guide (19 December 2026, 1.207.0-rc):** the
  non-blocking steer/boost/fork guide now covers Woodworks, Glacier and Forge
  on the first solo finish-less race; prompts and persisted seen flag
  unchanged. New regression `all_track_guide` wired into `verify.yml`.
- **Mechanics zones pass (19 December 2026, 1.206.0-rc):** speed/ice ribbons
  and Forge vent footprints reuse `painted_world` via `_sculpt_mat()` with exact
  per-station roughness/palette/emission; warning rims and flame plumes stay
  StandardMaterial3D. New regression `zone_materials` wired into `verify.yml`.
- **Pinball kickers pass (19 December 2026, 1.205.0-rc):** spring kicker
  columns and machined waistbands reuse `painted_world` via `_sculpt_mat()`
  with an optional emission override, preserving exact roughness/metallic/
  emission and per-instance spring tints; unshaded markers/halos unchanged.
- **Timed events pass (19 December 2026, 1.204.0-rc):** timed event hazard
  bodies and detail inlays reuse `painted_world` via `_world_prop_mat("event")`
  with original biome roughness/metallic; Forge piston steel uses flat-tinted
  `_sculpt_mat`; unshaded warning halos, floor paint and signs unchanged. New
  regression `event_materials` wired into `verify.yml`.
- **Obstacle finishes pass (19 December 2026, 1.203.0-rc):** the four
  premium obstacle detail batches reuse `painted_world` via `bump_*` roles
  with original roughness/metallic pairs, vertex-colour x instance tints and
  fallback `StandardMaterial3D` for direct instantiation. New regression
  `bumper_materials` wired into `verify.yml`.
- **Trackside dressing pass (19 December 2026, 1.202.0-rc):** brass/dark/wood
  dressing boxes, flag staffs, race logo plates and sector sign plaques reuse
  `painted_world` via `_sculpt_mat()` with exact colour/roughness/metallic and
  mode-2 vertex palettes; batches, culling and Economy visibility unchanged.
  New regression `dressing_materials` wired into `verify.yml`.
- **Hero landmarks pass (19 December 2026, 1.201.0-rc):** signature monuments
  and animated accents reuse `painted_world` via `_world_prop_mat("hero")` and
  the extended `_sculpt_mat()` overrides, preserving original roughness,
  metallic and emission pulse; no new shader/node/light. New regression
  `hero_landmarks` wired into `verify.yml`.
- **Opening obstacles pass (19 December 2026, 1.200.0-rc):** first/final
  obstacle shells, pegs and ground paint reuse `painted_world` via
  `_world_prop_mat("opening")`, preserving roughness 0.57, metallic 0 and the
  dark emission `#232121` at 0.24 in Economy; no new shader/node/light. New
  regression `opening_materials` wired into `verify.yml`.
- **Sculpted surfaces pass (19 December 2026, 1.199.0-rc):** banked apexes,
  gateway ridges, canopy bays and glow trims reuse `painted_world` via
  `_sculpt_mat()` / `base_tint_mode`, keeping exact Economy roughness,
  metallic, clearcoat and glow emission; no new shader/node/light. New
  regression `sculpt_materials` wired into `verify.yml`.
- **Passage architecture pass (19 December 2026, 1.198.0-rc):** passage piers,
  bypass bridge pylons/trusses and bypass portal arches reuse
  `painted_world.gdshader` via `_world_prop_mat("arch")`; new
  `fallback_clearcoat` uniform preserves Glacier's Economy clearcoat. No new
  shader/node/light. New regression `architecture_materials` wired into
  `verify.yml`.
- **Hero gates pass (19 December 2026, 1.197.0-rc):** `StartTowers` and
  `FinishLine` reuse `painted_world.gdshader` through `_world_prop_mat("gate"/
  "finish")`, preserving original roughness/metallic/emission in Economy and
  the unshaded countdown lamps; no new shader/node/light. New regression
  `hero_gates` wired into `verify.yml`.
- **Finish & results pass (19 December 2026, 1.196.0-rc):** golden `finish_flash`
  on the existing screen pass (player finish only, decays, zero Economy) and a
  results hero band with rank medallion, star row and performance note while
  preserving the Summary/scroll/button contracts. New regressions `finish_flash`
  and `results_hero` wired into `verify.yml`.
- **World props pass (19 December 2026, 1.195.0-rc):** shared
  `shaders/painted_world.gdshader` for `SignatureWorldSpires`,
  `WorldAccentForms`, `BiomeSpecificForeground_36` and
  `OriginalBiomeLandmarks_12`: vertex palette preserved, lacquer micro maps +
  clearcoat + studio Fresnel on Balanced/Ultra, exact flat roughness/metallic/
  emission in Economy, no extra node/light/batch. New regression `world_props`
  wired into `verify.yml`.
- **Terrain pass (19 December 2026, 1.194.0-rc):** dedicated
  `shaders/world_terrain.gdshader` shared by `RollingSideTerrain` (36 rolling
  slopes) and `BiomesDepthLandscape_12` (12 depth ridges): triplanar PBR
  albedo/ORM + dominant-axis relief/macro + biome detail masks + studio env,
  `_terrain_mat(far)` per biome/role, Economy exact flat fallback without
  texture samples, no extra batch/node. New regression `world_terrain` wired
  into `verify.yml`.
- **Architecture pass (19 December 2026, 1.193.0-rc):** dedicated
  `shaders/showroom_wall.gdshader` for the 36 showroom walls: one world-space
  projection over the existing PBR packs + `wood_detail`/`ice_craze`/
  `alloy_brush` detail masks + studio env, procedural wood-board / ice-block /
  forge-plate seams, one shared `_wall_mat()` per biome, `env_strength`
  0.16/0.28 (zero Economy) and the exact flat `#37353a` Economy fallback
  without texture samples. New regression `showroom_walls` wired into
  `verify.yml`.
- **Surface detail pass (19 December 2026, 1.192.0-rc):** procedural tileable
  `micro_normal.png` / `wood_detail.png` maps (`tools/build_detail_maps.py`,
  512 px, mipmapped) sampled per tier in `wood`/`ice`/`alloy` shaders; retuned
  studio key/fill/ambient and softer shadows on Balanced/Ultra (Economy
  unchanged, no new light/shadow map); dual-scale soft-knee bloom (`bloom_wide`
  0.62/0.95); dedicated `shaders/painted_rail.gdshader` (vertex sRGB paint,
  lacquer micro maps, clearcoat, Fresnel studio env 0.45/0.70, zero Economy).
  New regressions `light_rig`, `texture_detail`, `rail_finish` wired into
  `verify.yml`.
- **Materials upgrade (19 December 2026, 1.191.0-rc):** procedural linear data
  maps `ice_craze.png` / `alloy_brush.png` (`tools/build_material_maps.py`, 512 px,
  tileable, mipmapped); dedicated `shaders/ice.gdshader` (crack/frost mask,
  clear-vs-frost roughness, cold rim, Fresnel reflections) and
  `shaders/alloy.gdshader` (neutral steel, brushed streaks, thermal oxide,
  pitting, stretched studio reflection) routed per biome in `_wood_mat`;
  `shaders/marble.gdshader` gains shared `marble_bands()` sampled twice with
  refracted inner depth (`inner_depth` 0.10/0.16) and thin-film iridescence
  (`iridescence` 0.45/0.75), zero in Economy. QA visual: Woodworks Pass,
  Glacier Pass after softening rim/sheen, Forge Pass. New regressions
  `material_maps`, `glacier_material`, `forge_material`, `marble_optics` wired
  into `verify.yml`.
- **Visual foundations pass (19 December 2026, tuned in 1.190.0-rc):** 8×
  anisotropic filtering, Ultra MSAA 4×, contrast-adaptive sharpening
  (0.24/0.34) and Bayer 4×4 dithering; 8-tap bloom/halation cut to 0.10/0.18 at
  threshold 0.82 after capture review; ORM (AO/rough/metal) + macro-breakup +
  triplanar wood shader, with the Forge alloy steel-toned and environment-lit;
  generated studio environment reflections on marbles, glass skins, lacquer and
  alloy road; per-biome gradient sky and tiered shadow blur, with lifted
  ambient/fill. Sun-cookie projection was removed after captures showed GL
  Compatibility ignores `light_projector`. All tiers gated — Economy unchanged.
  New regressions `visual_foundations`, `pbr_triplanar`, `materials_gloss` and
  `sky_atmosphere` are wired into `verify.yml` (with `screen_post`,
  `pbr_surfaces` and `smoke` extended).
- Rebuilt the original soundtrack library (`tools/generate_soundtracks.py`):
  three distinct 12-bar world scores, a stereo menu theme, an adaptive
  percussion stem, stereo wind/rolling/mechanism/bridge loops and six tonal
  cues. All loops are circularly seamless and EBU R128 mastered (-16 LUFS
  scores, -17..-19 LUFS loops) instead of the quiet 22.05-32 kHz mono stems;
  `assets/licenses/ASSET-SOURCES.md` documents the new formats.
- Mixer trim constants lift the mastered background bed to an audible mobile
  level; relative duck, crossfade, warning-priority and mute behaviour is
  unchanged and covered by the race_feedback, airtime_director, pack_dynamics
  and biome_soundtracks regressions.
- Local **Daily Dash**: deterministic daily circuit/layout/perk from the civil
  date, local streak record, isolated from career progression and unlocks,
  clipboard share text from the results screen.
- Main menu redesign (brand header, biome-spined circuit cards, stat chips,
  daily card, contextual pro tip) and results share button.
- Screen vignette and light Environment colour grade on non-Economy profiles.
- Local `main` compile error fixed (`scripts/track_fx.gd` untyped inference),
  which had broken loading `game.gd` on the previous head.
- New regression `tests/daily_dash.gd` wired into `verify.yml`.
- Store texts corrected to 30 marbles and Daily Dash; launch kit added
  (`docs/PLAY_STORE_LAUNCH_KIT.md`).
- Boost ignition ripple: one pooled cyan ring at the real floor contact on a
  fresh boost press (skipped airborne, in Economy and while held; no new draw
  call) with a dedicated `tests/boost_vfx.gd` regression wired into `verify.yml`.
- Optional interstitial break with session-local pacing (`scripts/ad_pacing.gd`):
  counted only when leaving the results screen of a completed solo race; one
  candidate break after three finished solo races, ≥ 3 min apart, ≤ 5 per app
  session; never online, never for DNF or plain menu visits. The bridge fails
  closed without UMP consent, a native interstitial SDK and the optional
  `interstitial_unit_id`; `tests/ad_pacing.gd` is wired into `verify.yml`.
- Main-menu finish pass: option grid on a matching backing card, biome accent
  limited to the unselected circuit left spine, full warm outline reserved for
  the selected circuit, slightly larger stat captions.
- Store kit rebuilt from this build: six phone screenshots, hero icon, splash
  and a HUD-free feature-graphic frame (`capture_showcase.gd` saves
  `race_*_clean.png` with the HUD and in-world labels hidden; the asset
  builder prefers it for `feature_graphic_1024x500.png`).
- Lens post pass (`shaders/screen_post.gdshader`, `tests/screen_post.gd`): one
  fullscreen screen-texture pass below the HUD with per-biome filmic grade,
  split tone, vignette, FXAA-lite (Balanced/Ultra), Ultra grain and a
  boost/speed chromatic pulse; hidden in Economy. Light contrast retuned
  (key 1.26-1.30 + specular 0.62, ambient 0.41-0.43) and contact shadows
  slightly deeper, with no new light, shadow map or 3D draw call.
- Hero spotlight: one shadowless biome-tinted SpotLight3D above the live
  player marble (snap on activation, eased follow, hidden in Economy/menus,
  released after finish or elimination; no shadow map or draw call) with a
  dedicated `tests/hero_light.gd` regression wired into `verify.yml`.
- Authored PBR detail pack from CC0 photo scans (Poly Haven `wood_planks`,
  ambientCG `Ice004`/`Metal011`) packed by `tools/build_pbr_pack.py`: per-biome
  albedo+roughness RGBA and OpenGL normal maps bound by `_wood_mat`, calibrated
  `timber_color` tints preserved, authored alloy brushing, Economy relief
  toggle; `tests/pbr_surfaces.gd` wired into `verify.yml`; license recorded in
  `assets/licenses/ASSET-SOURCES.md`.
- Enamel micro-normal for painted toys: original procedural 256px tileable
  normal (`tools/generate_lacquer_micro.py`, mipmapped) bound as `micro_normal`
  in the lacquer shader with per-biome relief strength and the existing
  `visual_quality` Economy toggle; `tests/lacquer_normal.gd` wired into
  `verify.yml`.
- Blender-authored hero landmarks: `tools/blender_hero_models.py` builds the
  three biome monuments headless in Blender 4.5 LTS (original beveled
  primitives, `hex_RRGGBB` materials), `tools/bake_authored_heroes.gd` merges
  each GLB into one vertex-coloured ArrayMesh `.res` (2 808 / 1 120 / 3 572
  verts) bound by `BiomeSignature.hero_mesh` with the procedural builder as
  fallback; `tests/authored_heroes.gd` wired into `verify.yml`.
- Blender-authored windmill rotor: `windmill_sail()` builder exports
  `sail_woodworks.glb`, baked to `sail_woodworks.res` (1 228 verts, 8-tone
  palette, 3.82 m span) and bound by `BiomeSignature.windmill_blade()` with
  the procedural blade as fallback; `tests/authored_heroes.gd` extended.
- Blender-authored Glacier/Forge detail meshes (`detail_ice_branch`,
  `detail_forge_collar` builders baked via `bake_authored_heroes.gd`):
  frost-branch spurs (308 verts) and layered riveted hot rings (1 828 verts)
  bound for biomes 1/2 with white albedo + vertex-colour use, emission kept;
  `tests/authored_heroes.gd` now also checks the detail batches, palettes and
  material flags through a live stage.
- Blender-authored obstacle kit: `detail_bumper_band/cap` and
  `detail_block_top/foot` builders baked via `bake_authored_heroes.gd` into
  the four `PremiumObstacleFinishes` batches (460 / 382 / 656 / 624 verts,
  single surface, 4–5-tone vertex palettes); `obstacle_finish.gd` keeps the
  primitives as fallback, sets `vertex_color_is_srgb`, and lights the
  footings at `#46515e`; `tests/obstacle_details.gd` wired into `verify.yml`.
- Blender-authored near-track silhouettes: six builders (`spire_woodworks`,
  `shrub_woodworks`, `spire_glacier`, `shrub_glacier`, `spire_forge`,
  `crown_forge`) baked to `.res` (328 / 96 / 282 / 204 / 648 / 534 verts,
  palettes 6–10) and bound to the `SignatureWorldSpires` and
  `WorldAccentForms` 36-instance batches with a shared painted material per
  biome (0.22 emission for Glacier/Forge); Woodworks understory uses a
  fuller (0.95, 0.90, 0.95) canopy scale inside the spire clearance;
  `tests/authored_world.gd` wired into `verify.yml`.
- Blender-authored pinball kicker column: `bumper_column.res` (504 verts,
  964 tris, palette 7) bound to `BouncyLacquerColumns` via
  `_authored_column()` with sRGB vertex tones and the original cylinder as
  fallback; `tests/bumper_art.gd` wired into `verify.yml`.
- HUD control restyle (draw-only in `touch_controls.gd`): frosted steering
  pad (rim under-stroke, guide ring, ticks, backed knob) and machined boost
  dial (24-tick outer bezel, inset charge arc with open top notch, glass
  well); touch input geometry and tests unchanged.
- Score arrangement pass: celesta twinkles and upper pad lift (Woodlands),
  choir pad and aurora risers (Glacier), ghost snares, off-beat anvils and
  steam hiss (Forge) in `tools/generate_soundtracks.py`; Forge uses a
  −3.8 dBFS sample ceiling for −1.0 dBTP at −15.6 LUFS.
- Floating HUD labels: `_label_pill()` helper adds tracked navy accent pills
  behind the `DRAFT` tag and the closest-rival callout (mint outline, bottom
  border weight, touch-ignored, dark outline on text); `tests/hud_label_pills.gd`
  wired into `verify.yml`.
- Blender-authored sector sign boards: `sector_sign.res` (848 verts, 8 tones)
  on one `SectorSignPlates` batch for the six fixed, lane-angled
  `SectionMarker_*` labels; box fallback kept; `tests/sector_signs.gd` wired
  into `verify.yml`.
- Blender-authored checkpoint flank posts: `sector_post.res` (1 276 verts,
  palette 12) replaces the merged pillar/plaque/lip boxes in the six
  `<Biome>SectorPostBatch` instances with authored foot, banded pillar,
  plaque frame + wider inset, rivets, cap and beacon cradle; labels set to
  30 px / 0.0082; `tests/sector_posts.gd` wired into `verify.yml`.
- Legibility pass: HUD speed/remaining/leaderboard/network/ghost/fps font
  sizes raised (19/21/18/16/16/17), race notification card anchors
  0.372–0.456; authored sector posts lightened (shell `.lightened(0.28)`,
  metal 0.42 / rough 0.40) and beacon emission 1.25 base / 0.85–1.90 pulse;
  `tests/hud_legibility.gd` wired into `verify.yml`, `sector_posts.gd`
  extended with beacon emission checks.
- Leaderboard card starts as `TOP RACERS` from the first frame; populated
  live list and the longest callout on the tightened card were verified in
  engine. `tests/hud_legibility.gd` extended (header text, long-callout
  width probe).
- Gameplay video tool: `tools/record_gameplay_video.gd` records a complete
  solo Woodworks race (countdown → finish → results) through Movie Maker
  (PNG + WAV, 1280×720 @ 24 fps, real renderer/mix); reference run 65.9 s,
  P17/30 in 56.36 s, audio −13.2 LUFS / −0.9 dBTP.
- Orchestrated music: `tools/render_orchestral_soundtracks.py` renders the
  three world scores, menu theme and adaptive percussion as 24-bar 112 BPM
  Ogg Vorbis loops with GeneralUser GS samples (tinysoundfont + numpy,
  circular convolution hall reverb, presence/air shelves, R128 mastering);
  scores replaced WAV/QOA at 44.1 kHz stereo (≈4.0 MB total music Ogg),
  `audio.gd` streams Ogg loop flags, `tests/biome_soundtracks.gd` updated
  to 24-bar Ogg assertions. GeneralUser GS is build-time only; license text
  added under `assets/licenses/`.

Local validation: the 61 mapped headless suites pass with a clean
`XDG_DATA_HOME`; the 4-worker local run reported `arcade_items` failing a
timing-sensitive pickup assertion that does not reproduce standalone (twice)
or in the earlier targeted runs. Confirm on GitHub Actions and on the handset.

## Validated reference (previous package)

- QA version: 1.163.0-rc, Android versionCode 177.
- Package: com.dbrckk.marble_race.
- Source: `281411f271b7b1162ff7896f03441541d91cabbd`.
- [Successful main build 49545020608](https://github.com/dbrckk/Marble-race-/actions/runs/49545020608).
- [Debug artifact 16881623437](https://github.com/dbrckk/Marble-race-/actions/runs/49545020608/artifacts/16881623437).
- Artifact ZIP SHA-256: `f7e899ce0c74c65ec7204530ecb1c553be2861452c90e4dc9bc1e551ff8e54fc`.
- ZIP size: 41,222,701 bytes. Expires 5 January 2027 at 13:03 UTC.
- The ZIP digest is not the APK's certificate fingerprint. Check the enclosed build identity before upgrading.

## Included improvements

- Nine layouts across three worlds, 30 physical marbles.
- Improved biome art, lighting, sound, landing effects, AI forecasts and result presentation.
- Six human-only arcade powers across solo layouts, four pickups per race. Online retains the original four powers.
- Five remixed late-sector solo layouts; Forge's sensitive second layout retains its original geometry.
- Adaptive graphics based on delivered frames and sustained stutter.
- Compacted contact shadows, physical bridge-plane alignment and reused pickup sampling structures.

## Acceptance and outstanding gates

| Gate | Recorded evidence |
| --- | --- |
| Consolidated main verification | Passed, run 49545020608 |
| APK artifact | Available, debug signing |
| Stable distribution hardening | PR #74, full build passed; emulator rerun pending |
| Upgrade on emulator | Last #74 attempt failed before the seed proof appeared; no successful upgrade inferred from that attempt |
| Phone performance and touch | Not yet measured on a physical Android handset |
| Permanent signing and Play AAB | Not established by this debug artifact |
| Store publication | Not performed |

Before creating a new version, reconcile #74 with main and rerun full validation of the combined revision. The next proposed QA name is 1.218.0-rc and proposed versionCode 232; confirm the code exceeds the publisher's highest distributed code before issuing it. Preserve the Play public name 1.0.0 until the publisher selects a different release name.

## Physical handset acceptance

Run the same solo layout and perk in Balanced, Economy and AUTO. Record the built-in performance summary, verify touch steering and boost remain responsive, and compare the final sector and bridge return. Exercise the six powers in their respective layouts, pause/resume, complete a race, reopen the game and confirm career and settings persistence. Check for severe thermal throttling or sustained stutter during consecutive races. No measured phone performance is claimed before these observations.

## Safe installation

Use [Android updates](ANDROID_UPDATES.md). Copy the career export code to an external note. Compare the package, versionCode and certificate against the current installation. Do not uninstall a functioning installation merely to try a debug candidate. The same package name alone does not ensure a compatible update. Never distribute an ephemeral CI signing key or assume a debug APK can replace a Play-signed installation.
