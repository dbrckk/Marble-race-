# Marble Race: Lost Tracks

**Current race capacity: 30 physical marbles total (1 local player and 29 opponents).** Internet rooms can host up to four human racers within the same 30-marble grid. Historical update notes below may describe the former 40-marble format.

Original **3D Android marble-racing game** inspired by the look and mechanics shown in Meticulai Games' [Lost Marbles](https://x.com/MeticulAi/status/2111568537684955500) reference video.

Independent implementation in **Godot 4.5.1**, focused on real mobile playability, physics, and stylized toy-table graphics. No proprietary material from the reference game is redistributed.

## Current state: Android QA build (v1.218.0-rc, versionCode 232)

**Visual foundations pass — 19 December 2026 (1.190.0-rc).** This revision
raises the whole 3D presentation (signal cleanliness, film look, materials,
studio reflections and atmosphere) with every effect gated by graphics tier —
Economy stays untouched:

- **Cleaner signal (V1):** 8× anisotropic filtering in `project.godot`, Ultra
  MSAA 4×, contrast-adaptive sharpening (0.24 Balanced / 0.34 Ultra) and
  ordered Bayer 4×4 dithering (0.002) in the existing single screen pass; the
  FXAA-lite path shares its four cross taps with the sharpener.
- **Film look (V2):** soft 8-tap bloom/halation (threshold 0.82, warm tint,
  0.10 Balanced / 0.18 Ultra) inside the same pass under the HUD — no second
  full-screen pass. The first capture review flagged a milky, over-bright far
  horizon, so the strength was cut by ~60 % and the threshold raised.
- **Richer materials (V3):** ORM (AO / roughness / metal) maps per biome plus a
  tileable macro-breakup texture (`tools/build_pbr_orm.py`; AO means 0.92 wood
  / 0.98 ice / 0.96 alloy) and a triplanar wood/wall shader — no more UV
  stretching on vertical faces and credible crevice occlusion. The Forge alloy
  is rendered as neutral brushed steel (procedural cool albedo, 0.68 metallic
  cap, softened relief, cool studio sheen) and catches the studio environment;
  ambient/fill energies were lifted (0.50–0.52 / 0.42–0.46) so side masses no
  longer crush to black.
- **Studio reflections (V4):** a generated equirect studio environment
  (`tools/generate_studio_env.py`) sampled with Fresnel/roughness on marbles
  (0.55 Balanced / 0.85 Ultra), premium glass skins, lacquer bumpers
  (0.50 / 0.80) and the alloy road (0.40 / 0.62).
- **Atmosphere (V5):** per-biome gradient sky shader (`sky_gradient.gdshader`)
  and tiered shadow blur (0 / 1.1 / 1.7) over the 4096 directional shadow map.
  Sun light cookies were prototyped, then removed after captures showed the GL
  Compatibility renderer ignores `light_projector` (no visible pattern) — no
  dead assets, bindings or tests were kept. Economy keeps the flat colour
  background and pays none of the above.
- New regressions `tests/visual_foundations.gd`, `tests/pbr_triplanar.gd`,
  `tests/materials_gloss.gd` and `tests/sky_atmosphere.gd` wired into
  `verify.yml`; `screen_post.gd`, `pbr_surfaces.gd` and `smoke.gd` extended.
- Docs: `docs/AUDIT_VISUEL_2026-12.md` (before/after audit) and
  `docs/GLOSSAIRE_GRAPHISME.md` (rendering glossary).

**Materials upgrade — 19 December 2026 (1.191.0-rc).** A second material pass
keeps the V1–V5 budget rules and adds:
- two procedural linear data maps generated offline by `tools/build_material_maps.py`:
  `assets/textures/materials/ice_craze.png` (cracks / frost / cells) and
  `alloy_brush.png` (brushing / oxide / pitting), 512 px, tileable, mipmapped;
- `shaders/ice.gdshader` for the Glacier finish: triplanar albedo, ice ORM,
  crack/frost mask split (clear vs frosted roughness), cold back-scatter rim and
  Fresnel studio reflections — Economy keeps only the triplanar albedo;
- `shaders/alloy.gdshader` for the Forge finish: neutral steel from scan
  luminance, brushed streaks, thermal oxide patches, sparse pitting, stretched
  studio reflection (two extra longitude taps on Balanced/Ultra) — one albedo tap
  in Economy;
- `shaders/marble.gdshader`: shared `marble_bands()` sampled twice (surface +
  refracted view, `inner_depth` 0.10/0.16) and thin-film rim iridescence
  (`iridescence` 0.45/0.75), both zero in Economy and applied to the player and
  the instanced rival batch;
- regressions `tests/material_maps.gd`, `tests/glacier_material.gd`,
  `tests/forge_material.gd`, `tests/marble_optics.gd` wired into `verify.yml`;
  `pbr_surfaces.gd`, `pbr_triplanar.gd` and `visual_foundations.gd` updated for
  the per-biome shader routing.

**Daily Dash streak milestones — 21 December 2026 (1.218.0-rc).** Local
retention polish for the daily challenge:
- `scripts/daily_dash.gd` adds milestone helpers (3/7/14/30/60/100 days),
  next-goal copy and a milestone note; share text now carries the streak goal
  or milestone celebration plus the plain Play Store URL (no network call);
- `scripts/hud.gd` shows the next streak goal on the menu daily card and the
  milestone or countdown in the Daily results summary; new regression
  `tests/daily_milestones.gd` wired into `verify.yml`.

**Android safe-area HUD — 21 December 2026 (1.217.0-rc).** HUD panels now stay
clear of notches and camera cutouts in landscape:
- `scripts/hud.gd` computes scaled logical insets from
  `DisplayServer.get_display_safe_area()` against the real window and viewport
  (`safe_area_insets`, clamped to 8% per side), applies them to the HUD root
  offsets (`_set_safe_area_insets`/`_apply_safe_area_insets`) and listens to
  viewport size changes; desktop/headless keeps zero insets;
- new regression `tests/safe_area.gd` wired into `verify.yml`.
- Device verification is still required on a notched Android handset.

**Ads privacy completion — 21 December 2026 (1.216.0-rc).** AdMob compliance
is now complete on the client side:
- `scripts/monetization_bridge.gd` initializes UMP/ads when either a rewarded
  or an interstitial unit is configured (interstitial-only configs no longer
  stay uninitialized), reads the UMP privacy-options requirement, and exposes
  `can_manage_privacy()` / `show_privacy_options()` using Poing AdMob v5.1.0
  `show_privacy_options_form`; dismissing the form re-reads consent, destroys
  ads if consent was withdrawn, and fails closed for UNKNOWN/REQUIRED states;
- `scripts/hud.gd` adds a `PRIVACY OPTIONS` button in the skin shop, visible
  only when UMP requires privacy options;
- `ci/play_release_preflight.sh` also rejects Google's sample AdMob
  application ID; new regression `tests/ads_privacy.gd` wired into
  `verify.yml`.

**Play Store release preparation — 21 December 2026 (1.215.0-rc).** The
repository now holds a fresh, publish-ready asset set and release references:
- `docs/store/` icon, feature graphic, boot splash and six 1920×1080 phone
  screenshots were regenerated from real 1.215.0-rc renders (lumen/patina
  lighting, 8-option menu, all three biomes, briefing and results);
- `ci/build_play_release.sh` now reads the `Android Play` version name/code
  from `export_presets.cfg` (1.0.0 / code 229) instead of hardcoding code 100;
- new `docs/PLAY_STORE_FINAL_CHECKLIST_FR.md` consolidates the Play Console
  submission steps, validation evidence and remaining owner-only blockers;
- `assets/textures/boot_splash.png` matches the refreshed store splash. No
  gameplay change; all 107 headless tests remain green.

**Unified Escape/back navigation — 21 December 2026 (1.214.0-rc).** Escape
now follows the same path as the Android system Back button:
- `scripts/hud.gd` adds `_dispatch_back()`, a once-per-frame gate around
  `_on_back_request()`; `_unhandled_input()` routes `ui_cancel` through it
  (closing dialogs, perks, shop, results, sector map, pausing/resuming),
  while the `P` shortcut still toggles pause directly;
- `_notification()` routes `NOTIFICATION_WM_GO_BACK_REQUEST` through the same
  gate, so a single Android back press emitting both `ui_cancel` and the
  system notification in one frame pauses once instead of pause+resume;
- new regression `tests/escape_navigation.gd` wired into `verify.yml`.

**Master volume pref — 20 December 2026 (1.213.0-rc).** The menu options grid
now includes a persistent general volume level:
- `scripts/audio.gd` adds `volume_index` (`LOW` / `NORMAL` / `HIGH` →
  `Master` bus `-8 / 0 / +2 dB`), loaded from `audio/volume_index` and applied
  in `_ready()`; `cycle_volume()` cycles and persists it, `volume_label()`
  feeds the menu label; default `NORMAL` keeps the historical 0 dB mix and the
  existing mute remains independent;
- `scripts/hud.gd` adds `volume_button` (`AudioVolumePreference`) as the
  eighth option-grid button, completing the 2×4 layout; new regression
  `tests/audio_volume.gd` wired into `verify.yml`.

**Android back navigation — 20 December 2026 (1.212.0-rc).** The system Back
button now behaves like a mobile game instead of ignoring or quitting the app:
- `scripts/hud.gd` routes `NOTIFICATION_WM_GO_BACK_REQUEST` through
  `_on_back_request()`: closes the sector map, online leave/performance
  dialogs, pauses or resumes a solo race, returns from results/perks/shop/
  save-restore/lobby to the main menu, and quits from the main menu only on
  mobile;
- new regression `tests/back_navigation.gd` wired into `verify.yml`.

**FOCUS HUD pause toggle — 20 December 2026 (1.211.0-rc).** The pause menu
now exposes the same `HUD: FULL / FOCUS` switch as the main menu:
- `scripts/hud.gd` adds `pause_hud_button` (`HudFocusPause`) to the race pause
  panel and `_refresh_hud_focus_labels()` keeps the main-menu button, pause
  button and persisted `controls/hud_focus` value in sync; switching while
  paused hides or restores TOP RACERS, speed and ghost PB immediately without
  leaving the race;
- `tests/hud_focus.gd` covers the pause toggle, label sync, immediate panel
  restoration and resume.

**Lumen & patina pass — 20 December 2026 (1.210.0-rc).** A focused halo,
lighting and material-texture pass on top of the painted-world art:
- **Halo** (`shaders/screen_post.gdshader`, `tests/screen_post.gd`): soft-knee
  dual-ring bloom now adds a hot-only, six-tap anamorphic streak
  (`bloom_streak` 0.30 Balanced / 0.55 Ultra, cool `streak_tint`, seed threshold
  `bloom_threshold + 0.10` with a narrower knee) so only lamp/specular cores
  feather horizontally; `highlight_tone` per biome joins the existing shadow
  split-tone; no second pass or extra screen read.
- **Light** (`scripts/game.gd`, `tests/light_rig.gd`): the existing pendant
  practicals get biome palettes (`#ffdca6` / `#cfe8ff` / `#ffbe86`), energy
  0.30 Balanced / 0.36 Ultra and range 22 / 25 (Economy keeps `#ffe3b4`,
  0.22, 19); zero new lights or shadows.
- **Textures**: `tools/generate_studio_env.py` upgrades `studio_env.png` from
  1024×512 to 2048×1024 with crisp warm/cool softbox cores, cyan strip and
  ceiling fill; `tools/build_detail_maps.py` adds tileable `marble_patina.png`
  (soft diagonal scratches / dust clouds / sparse pits, 512px, mipmapped).
- **Shaders**: `shaders/marble.gdshader` samples the patina triplanar in object
  space (`patina_strength` 0.55/0.85, dust haze + clearcoat/roughness response),
  replaces blocky voxel sparkles with round soft dots, and calms chrome luster,
  clearcoat, specular and inner emissive weights so close-up highlights stay
  controlled; hero and rival materials share the binding, Economy zeroed.
- Tests: `screen_post`, `light_rig`, `marble_optics`, `material_maps` and
  `materials_gloss` extended; full local suite **104/104 PASS**.

**FOCUS HUD mode — 20 December 2026 (1.209.0-rc).** A new persistent
`HUD: FULL / FOCUS` option in the menu options grid helps 30-marble races read
more clearly:
- `scripts/hud.gd` stores `hud_focus` under `controls/hud_focus`; the menu
  button `HudFocusPreference` toggles it, `_apply_hud_focus()` hides the TOP
  RACERS, speed and ghost PB panels while keeping the timer, place, course
  header, progress bar, 30-marble radar, boost, hazards, guide and touch
  controls; `update_hud()` respects `hud_focus` for the speed and ghost lines;
  FULL remains the default and restores all panels immediately;
- new regression `tests/hud_focus.gd` wired into `verify.yml`.

**Per-biome first-race guide — 20 December 2026 (1.208.0-rc).** Each circuit
now shows the non-blocking STEER → BOOST → fork guide once on a player's first
run, instead of only when career finishes are zero:
- `scripts/hud.gd` stores `guide_seen_tracks` (three bools) with the legacy
  `woodworks_guide_seen` property kept as a setter-backed view of track 0;
  `_load_controls_config()` migrates `controls/woodworks_guide_seen` to track 0
  and reads `controls/guide_seen_track_0..2`, `_save_controls_config()` writes
  both; the guide activates when `not guide_seen_tracks[track]` and
  `career.layouts_completed(track) == 0`, so finishing Woodworks no longer
  hides the Glacier/Forge first-run guide;
- new regressions `tests/biome_guide.gd` and updated `tests/all_track_guide.gd`
  wired into `verify.yml`.

**All-circuit first-race guide — 19 December 2026 (1.207.0-rc).** The
existing non-blocking steer/boost/fork guide now runs on Woodworks, Glacier
and Forge on a player's first solo finish-less race:
- `scripts/hud.gd` drops the Woodworks-only gate on
  `woodworks_guide_active`; the prompt sequence (STEER → BOOST → mint gap /
  diamond / amber bridge arrows) and the retirement at the fork entrance or
  first finish are unchanged, as is the persisted `controls/woodworks_guide_seen`
  key;
- new regression `tests/all_track_guide.gd` wired into `verify.yml`.

**Mechanics zones pass — 19 December 2026 (1.206.0-rc).** The speed/ice
ribbons and Forge vent footprints finish the painted surface sweep:
- `scripts/course_mechanics.gd::_ribbon_visual()` builds each ribbon through
  `game._sculpt_mat(tint, 0.32, false, roughness, 0.25, false, emission)` with
  the original per-station palettes, roughness sets and emission colours/energy;
  `_vent_visual()` uses a flat `_sculpt_mat("#4b4045", 0, false, 0.38, 0.72,
  false)` footprint while the warning rims and flame plumes stay
  `StandardMaterial3D`;
- new regression `tests/zone_materials.gd` wired into `verify.yml`.

**Pinball kickers pass — 19 December 2026 (1.205.0-rc).** The six springy
pinball kicker columns and their machined waistbands reuse
`painted_world.gdshader`:
- `scripts/game.gd::_sculpt_mat()` gains an optional `emission_override`
  colour (still cached and tiered); `scripts/arcade_bumpers.gd::setup()` picks
  the stage and builds the columns with mode 2 (lacquer tint x authored vertex
  palette, roughness 0.24, metallic 0.55, emission 0.27) and the waistbands
  with mode 1 (flat biome trim, 0.28/0.82, emission 0.08); per-instance spring
  tints, batching and pulse visuals are unchanged;
- `tests/bumper_art.gd` now checks the shader contract; `pinball_bumpers`,
  `sculpt_materials` re-verified.

**Timed events pass — 19 December 2026 (1.204.0-rc).** The three timed event
hazards (sweeping arm, ice shutter, forge piston) leave their flat
`StandardMaterial3D`:
- `scripts/game.gd::_world_prop_mat("event")` adds the role with the original
  biome roughness `[0.56,0.34,0.42]` / metallic `[0.12,0.24,0.54]`, emission 0;
  `scripts/race_director.gd` assigns it to both `TimedObstacleArt` and its
  detail inlays, and builds the Forge piston steel through
  `_sculpt_mat("#535b60"/"#797d80", 0, false, 0.32, 0.68/0.54, false)`;
  warning halos stay `StandardMaterial3D` unshaded, floor paint and signs
  untouched;
- new regression `tests/event_materials.gd` wired into `verify.yml`.

**Obstacle finishes pass — 19 December 2026 (1.203.0-rc).** The four
premium obstacle detail batches (chrome peg bands, colour inlays, inset block
plates, rubber footings) reuse `painted_world.gdshader`:
- `scripts/obstacle_finish.gd::setup(stage)` receives the stage; `_make_batch`
  maps each batch name to `bump_band` / `bump_cap` / `bump_plate` /
  `bump_foot` roles in `_world_prop_mat()` with the original roughness and
  metallic pairs (0.25/0.66, 0.30/0.23, 0.35/0.17, 0.77/0.01); the old
  `StandardMaterial3D` stays as a direct-instantiation fallback, MultiMesh
  per-instance tints/budgets/shadows are unchanged;
- `tests/obstacle_details.gd` now checks the shader contract; new regression
  `tests/bumper_materials.gd` wired into `verify.yml`.

**Trackside dressing pass — 19 December 2026 (1.202.0-rc).** Trackside
brass/wood/dark structural boxes, flag staffs, race logo plates and the six
sector sign plaques reuse `painted_world.gdshader`:
- `scripts/course_dressing.gd::_material()` delegates to
  `stage._sculpt_mat(color, 0, false, roughness, metallic, false)` so each
  group keeps its exact colour, roughness and metallic; the authored sign
  plaques use mode 2 (White tint x vertex palette) at 0.46/0.30 instead of a
  local `StandardMaterial3D`; the 44-piece batch split and Economy visibility
  are unchanged;
- `tests/sector_signs.gd` now checks the shader contract; new regression
  `tests/dressing_materials.gd` wired into `verify.yml`.

**Hero landmarks pass — 19 December 2026 (1.201.0-rc).** The three signature
monuments (windmills, crystal spires, forge chimneys) and their animated
accents reuse `painted_world.gdshader`:
- `scripts/game.gd::_world_prop_mat("hero")` adds the landmark role
  (roughness `[0.72,0.26,0.39]`, metallic `[0.06,0.10,0.62]`, emission 0);
  `_sculpt_mat()` gains optional roughness/metallic/attenuation overrides and
  serves the accent material with roughness 0.40, metallic 0.19/0.42 and the
  exact `[0.14,0.64,1.04]` emission energies; `scripts/biome_signature.gd`
  updates the accent energy through `set_shader_parameter("emission_energy")`
  so the breathing/heat pulse stays identical;
- new regression `tests/hero_landmarks.gd` wired into `verify.yml`.

**Opening obstacles pass — 19 December 2026 (1.200.0-rc).** The first and
last obstacle modules (shells, pegs, slalom blocks and their glowing ground
paint) reuse `painted_world.gdshader`:
- `scripts/game.gd::_world_prop_mat("opening")` adds the role with roughness
  0.57, metallic 0 on every biome and the original dark emission `#232121` at
  0.24; `_make_batch`-less surface keeps its zero-shadow, single-mesh contract;
- `scripts/opening_obstacles.gd::build()` assigns
  `game._world_prop_mat("opening")` instead of a local `StandardMaterial3D`;
  Balanced/Ultra add micro-lacquer, clearcoat and studio Fresnel while Economy
  keeps the exact old fallback;
- new regression `tests/opening_materials.gd` wired into `verify.yml`.

**Sculpted surfaces pass — 19 December 2026 (1.199.0-rc).** Banked apexes,
gateway ridges, open-sky canopy bays and their glow trims now use
`painted_world.gdshader` through tinted shader materials:
- `shaders/painted_world.gdshader` gains `base_tint` + `base_tint_mode`
  (0 = vertex palette, unchanged for existing roles; 1 = flat tint for
  uncoloured meshes; 2 = tint x vertex colour), reusing the same micro-lacquer,
  clearcoat and studio Fresnel; `scripts/game.gd::_sculpt_mat()` caches them
  under `sculpt_*` and tiers them with the `worldprop_*` values;
- `scripts/course_sculptures.gd::_material(tint, glow, use_vertex)` delegates
  to the stage material, preserving the old biome roughness/metallic, Glacier
  Economy clearcoat 0.42 and exact glow energies (`0.54`, `1.15`, `0.42` with
  the 0.72 Glacier attenuation); the old flat fallback stays for direct use;
- new regression `tests/sculpt_materials.gd` wired into `verify.yml`.

**Passage architecture pass — 19 December 2026 (1.198.0-rc).** Passage piers,
bypass bridge pylons/trusses and bypass portal arches leave their flat
`StandardMaterial3D` and reuse `painted_world.gdshader`:
- `scripts/game.gd::_world_prop_mat("arch")` adds the architecture role with
  the historical roughness/metallic curves (`[0.69,0.28,0.43]` /
  `[0.10,0.12,0.52]`) and a new `fallback_clearcoat` shader uniform (0.42 on
  Glacier in Economy, 0 elsewhere) so the old ice clearcoat survives;
- `scripts/course_architecture.gd::material(biome, override_material)` accepts
  the stage material; `scripts/course_sculptures.gd` and
  `scripts/shortcut_route.gd` pass `_world_prop_mat("arch")` for
  `NineGatewayPillarPairs`, `BatchedBypassBridgePylons`,
  `BatchedBypassBridgeTrusses` and `BypassPrecisionPortalArches`; geometry,
  collisions and batches are unchanged;
- new regression `tests/architecture_materials.gd` wired into `verify.yml`.

**Hero gates pass — 19 December 2026 (1.197.0-rc).** The starting towers and
the finish line leave their flat `StandardMaterial3D` and reuse the existing
`painted_world.gdshader` with their original surface parameters:
- `scripts/game.gd::_world_prop_mat("gate"/"finish")` adds two constant roles
  (roughness 0.46 / metallic 0.22 for the towers, 0.48 / 0.19 for the finish
  line, emission 0) and passes them from `_make_start_gate()` /
  `_make_finish_line()`; `_apply_graphics_quality()` already tiers
  `worldprop_*` with `detail_strength` 0.45/0.70 and `env_strength` 0.34/0.55;
- `scripts/start_gate.gd` and `scripts/finish_line.gd` accept an optional
  material (old fallback kept for direct callers); `StartTowers` and
  `FinishLine` gain micro-lacquer detail, clearcoat and studio Fresnel on
  Balanced/Ultra while Economy keeps the exact old flat roughness/metallic,
  and the six countdown lamps remain unshaded;
- new regression `tests/hero_gates.gd` wired into `verify.yml`.

**Finish & results pass — 19 December 2026 (1.196.0-rc).** The end of a race
gets a clearer reward moment without a new render pass or light:
- `shaders/screen_post.gdshader`: optional `finish_flash` uniform adds a short
  golden rim pulse on the existing single lens pass; `scripts/game.gd` triggers
  it on a player finish (never on DNF), decays it at 2.4/s, resets it on
  `start_race()` and forces it to zero in Economy (hidden pass);
- `scripts/hud.gd::_build_results()` adds a `ResultHero` band above the existing
  summary: a rank medallion (`ResultMedal` / `ResultMedalLabel` /
  `ResultMedalCaption`), a three-star row (`ResultStars`) and a performance
  note (`ResultHeroNote`), revealed with the existing `result_reveal` tween on
  Balanced/Ultra and shown immediately in Economy; the `Summary` label, its
  `RaceResultsScroll` parent and every action button are unchanged;
- new regressions `tests/finish_flash.gd` and `tests/results_hero.gd` wired
  into `verify.yml`.

**World props pass — 19 December 2026 (1.195.0-rc).** The remaining painted
silhouettes — authored spires / accent forms, near foreground props and skyline
landmarks — move to a shared shader while keeping their vertex palettes:
- `shaders/painted_world.gdshader`: sRGB-decoded vertex paint (per-instance
  tint preserved), lacquer micro maps, clearcoat and Fresnel studio
  reflections on Balanced/Ultra; Economy keeps the exact old roughness,
  metallic and glacier/forge emission without sampling a texture;
- `scripts/game.gd::_world_prop_mat(kind)` builds one material per biome and
  role (`near`, `spires`, `landmarks`), tier-gated (`detail_strength`
  0.45/0.70, `env_strength` 0.34/0.55, zero in Economy);
  `scripts/track_universes.gd` assigns all four world batches with no new
  node, light or shadow pass;
- new regression `tests/world_props.gd` wired into `verify.yml`;
  `world_depth.gd`, `authored_world.gd` and `visual_foundations.gd` updated.

**Terrain pass — 19 December 2026 (1.194.0-rc).** The rolling side terrain and
the twelve depth ridges leave their flat color fills and share a biome-coded
terrain shader:
- `shaders/world_terrain.gdshader`: triplanar albedo/ORM over the existing PBR
  packs, dominant-axis relief + macro breakup + per-biome detail mask
  (`wood_detail` / `ice_craze` / `alloy_brush`), studio env on Balanced/Ultra;
  Economy returns the exact previous flat color / roughness / metallic without
  sampling a texture;
- `scripts/game.gd::_terrain_mat(far)` builds one shared material per biome and
  role (near `RollingSideTerrain`, far `BiomesDepthLandscape_12`), tier-gated
  (`macro_strength` 0.26/0.36, `env_strength` 0.14/0.24, zero in Economy);
  `scripts/track_universes.gd` assigns both with no new batch, node, light or
  shadow pass;
- new regression `tests/world_terrain.gd` wired into `verify.yml`;
  `tests/visual_foundations.gd` includes the terrain shader in its anisotropic
  sampling check.

**Architecture pass — 19 December 2026 (1.193.0-rc).** The 36 showroom walls
leave the flat dark-grey placeholder and become biome-coded architecture:
- dedicated `shaders/showroom_wall.gdshader` with one world-space projection
  (no triplanar cost) sampling the existing PBR albedo / normal / ORM / macro
  packs, the shared `wood_detail` / `ice_craze` / `alloy_brush` detail maps and
  the studio environment; procedural board / ice-block / forge-plate seams with
  per-panel tone variation and subtle Fresnel sheen; Economy keeps the exact
  flat `#37353a` fallback without sampling a texture;
- one shared wall material per biome built by `scripts/game.gd::_wall_mat()`
  for all 36 walls, tier-gated (`env_strength` 0.16 Balanced / 0.28 Ultra, zero
  in Economy); no extra node, light, shadow map or render pass;
- new regression `tests/showroom_walls.gd` wired into `verify.yml`;
  `tests/visual_foundations.gd` includes the wall shader in its anisotropic
  sampling check.

**Surface detail pass — 19 December 2026 (1.192.0-rc).** This revision keeps
the V1–V5 budget rules and adds:
- procedural detail maps generated by `tools/build_detail_maps.py`:
  `assets/textures/materials/micro_normal.png` (tileable OpenGL micro-normal)
  and `wood_detail.png` (fibres / pores / wear), 512 px, mipmapped, sampled
  tier-gated in `shaders/wood.gdshader`, `shaders/ice.gdshader` and
  `shaders/alloy.gdshader` (micro-normal composited over the scan normal);
- retuned studio rig in `scripts/game.gd`: stronger key/fill/ambient and
  softer shadows on Balanced/Ultra (Economy values unchanged, no new light or
  shadow map); dual-scale soft-knee bloom in `shaders/screen_post.gdshader`
  (`bloom_wide` 0.62/0.95, threshold 0.80, knee 0.16);
- dedicated `shaders/painted_rail.gdshader` for `ProfiledSafetyRails`
  (vertex sRGB paint, lacquer micro maps, clearcoat and Fresnel studio
  reflections — `env_strength` 0.45/0.70, zero in Economy, no extra node);
- regressions `tests/light_rig.gd`, `tests/texture_detail.gd` and
  `tests/rail_finish.gd` wired into `verify.yml`; `material_maps.gd`,
  `screen_post.gd`, `sky_atmosphere.gd` and `world_depth.gd` updated.

**Branch candidate — 17 December 2026.** This revision rebuilds the whole
soundscape on top of the retention pass:

- **Original soundtrack library rebuilt** (`tools/generate_soundtracks.py`):
  three distinct 12-bar world scores at 112 BPM (F-major marimba/rhodes
  Woodworks, B-minor glass-bell Glacier, D-minor saw-bass Forge), a stereo
  menu theme, an adaptive stereo drum stem, stereo wind/rolling/mechanism/
  bridge loops and six re-authored tonal cues. Every loop is rendered
  circularly (note tails, reverb and echo wrap the seam, so there is no
  crossfade dip or click) and mastered to a measured EBU R128 target
  (-16 LUFS scores, -17..-19 LUFS loops, soft limiter under -1 dBFS) instead
  of the previous quiet 22.05-32 kHz mono stems.
- **Score arrangement pass** (`tools/generate_soundtracks.py`): Woodworks adds
  celesta twinkles answering the odd-bar phrases two octaves above the pad
  plus a bright upper pad lift across bars 9–12; Glacier adds a high airy
  choir pad an octave above the top chord tones and soft aurora risers
  resolving on bar 9 and wrapping into bar 1; Forge adds ghost snares in the
  sixteenth gaps, echoing anvil answers on bars 3/7/11 and industrial steam
  releases at each four-bar section. Forge now masters through a −3.8 dBFS
  sample ceiling so its dense high end holds an inter-sample true peak of
  −1.0 dBTP at −15.6 LUFS; the other two scores keep the default −1.5 dBFS
  ceiling and their −16.0 LUFS target.
- **Mixer levels corrected** (`scripts/audio.gd` trim constants): background
  music, wind, rolling and percussion now sit at an audible phone level beside
  impacts while every duck, crossfade, warning-priority and mute rule is
  unchanged.
- Local **Daily Dash** (same circuit, layout and perk for every player each
  day, with a day streak and clipboard share), a redesigned main menu, a share
  button on results, a lens vignette and a light colour grade.
- Repairs the GDScript compile error introduced by the speed-rhythm paint
  commit (`track_fx.gd`), which prevented `main` from loading the game.
- **Boost ignition ripple** (`scripts/airtime_director.gd`, `tests/boost_vfx.gd`):
  a fresh boost press on a confirmed floor contact paints one pooled cyan ring
  that expands and fades from the real surface hit (airborne, Economy and
  held-boost states are skipped; the ring reuses the existing three-instance
  batch, so no new draw call or steady physics probe).
- **Optional interstitial break with pacing** (`scripts/ad_pacing.gd`,
  `scripts/monetization_bridge.gd`, `tests/ad_pacing.gd`): leaving the results
  screen of a completed solo race counts once, and a break becomes eligible
  only after three finished solo races, at least three minutes after the
  previous one, at most five per app session (counters are session-local and
  never persisted). Online rooms, DNF runs and plain menu visits never count.
  The bridge fails closed like the rewarded path: without UMP consent, a
  native interstitial SDK and the optional `interstitial_unit_id` in
  `monetization_config.cfg`, nothing is ever shown.
- **Main-menu finish pass** (`scripts/hud.gd`): the six option buttons now sit
  on a quiet backing card so the right column matches the left panel footprint,
  circuit cards keep their biome accent on the left spine only, the active
  circuit alone carries a full warm outline, and stat-chip captions are one
  point larger.
- **Store kit refreshed from the current build** (`docs/store/`, `tools/`):
  new 1280×720 renders for the six phone screenshots, the hero icon and the
  splash, plus a HUD-free feature-graphic frame (`race_*_clean.png`, HUD and
  in-world labels hidden while the capture freezes processing) used by
  `build_store_assets.py`.
- **Orchestrated soundtracks** (`tools/render_orchestral_soundtracks.py`):
  the three world scores, the menu theme and the adaptive percussion stem
  are now original 24-bar / 112 BPM compositions rendered with the
  **GeneralUser GS** soundfont (tinysoundfont + numpy, 44.1 kHz stereo) and
  encoded to Ogg Vorbis — real sampled piano, nylon guitar, flute, oboe,
  solo violin, strings, horns, brass, choir, harp, celesta, glockenspiel,
  vibraphone, music box, crystal and a Power/Electronic drum kit hybrid.
  Each piece is a sample-exact 51.428571 s loop (2 268 000 samples) with
  circular reverb wrap, presence/air tone shaping and true-peak-guarded
  EBU R128 mastering (−16 LUFS worlds/menu, −15.5 Forge, −18 percussion);
  weights land at ~0.95–1.08 MB per file (≈4.0 MB of Ogg scores replacing
  ~1.7 MB of mono 22 kHz WAV/QOA, 3.03 MB for the three worlds). The mixer
  streams Ogg loops (`audio.gd` loop flags in the `.import` + runtime),
  keeping the 112 BPM percussion stem phase-locked.
- **Full-race gameplay video capture** (`tools/record_gameplay_video.gd`):
  records one complete solo Woodworks race — countdown, full run to the
  finish line, photo-finish banner and results screen — under Godot Movie
  Maker at a locked 24 fps with the real OpenGL renderer and the live 48 kHz
  stereo mix (`--write-movie <dir>/frame.png --fixed-fps 24`, frames +
  `frame.wav`, then ffmpeg libx264/aac). A tiny autopilot steers the local
  marble toward the lane centre (`track_center_at(z - 7)` through
  `change_steer`) and fires boost on clean straights; the recorded reference
  run finished P17 / 30 in 56.36 s (65.9 s clip, 1 582 frames, 1280×720,
  −13.2 LUFS / −0.9 dBTP).
- **Lens post pass + FXAA-lite** (`shaders/screen_post.gdshader`,
  `tests/screen_post.gd`): the gradient vignette is replaced by one fullscreen
  screen-texture pass on a CanvasLayer below the HUD. Per biome it applies a
  filmic S-curve, tint, shadow split tone and radial vignette; Balanced/Ultra
  add luma-edge anti-aliasing; Ultra adds a faint grain and a wider chromatic
  split; the `pulse` uniform rises with boost and top speed and stays calm in
  the showroom. Economy skips the pass entirely (no backbuffer read). Lighting
  contrast is deeper (key 1.26-1.30 with specular 0.62, ambient 0.41-0.43,
  stronger contact shadow) without any new light or shadow map.
- **Hero spotlight** (`scripts/game.gd`, `tests/hero_light.gd`): one
  shadowless biome-tinted `SpotLight3D` pools a soft disc of light on the deck
  around the live player marble during countdown/racing. It snaps on
  activation (never sweeps in from the menu), eases with the racer, and is
  hidden with zero energy in Economy, menus, after finishing and while
  eliminated; it adds no shadow map or draw call.
- **Authored PBR detail pack** (`assets/textures/pbr/`, `tools/build_pbr_pack.py`,
  `shaders/wood.gdshader`, `tests/pbr_surfaces.gd`): the road, rooms and timber
  props now sample CC0 photo-scanned detail sets — Poly Haven `wood_planks`,
  ambientCG `Ice004`/`Metal011` — packed offline (albedo + roughness in alpha,
  GL normal, authored brushing for the alloy). Each biome binds its own set;
  `timber_color` still multiplies the detail so the calibrated palette is
  unchanged; Balanced/Ultra use the normal relief, Economy skips it; all
  textures are mipmapped RGBA. See `assets/licenses/ASSET-SOURCES.md`.
- **Enamel micro-normal for painted toys** (`assets/textures/lacquer_normal.png`,
  `shaders/lacquer.gdshader`, `tests/lacquer_normal.gd`): the lacquer obstacles,
  pegs and paddles now sample an original procedural tileable normal map
  (orange-peel bumps, broad lacquer waviness, micro grain and soft scuff
  streaks) on the same triplanar projection as the pigment map, with per-biome
  relief strength (satin timber 0.55, glossy glacier 0.5, brushed forge 0.85);
  faded with the texture footprint and skipped in Economy.
- **Blender-authored hero landmarks** (`tools/blender_hero_models.py`,
  `tools/bake_authored_heroes.gd`, `assets/models/hero_*.glb` + `.res`):
  the three biome monuments are now modelled with Blender 4.5 LTS headless
  (beveled timber windmill tower with tiered copper roof and blade hub,
  faceted glacier crystal cluster, riveted copper-banded forge furnace) from
  original Blender primitives, then baked into single-surface vertex-coloured
  ArrayMesh resources for the existing 12-instance MultiMesh draw: 2 808 /
  1 120 / 3 572 vertices, palettes of 17 / 12 / 17 authored tones, safely inside
  the 5 000-vertex and 5.4 m footprint budgets; procedural builder kept as
  fallback. `tests/authored_heroes.gd` guards the contract.
- **Blender-authored windmill rotor** (`tools/blender_hero_models.py`
  `windmill_sail()`, `assets/models/sail_woodworks.glb` + `.res`): the crossed
  sail pair on the Woodworks towers is now an authored mesh — tapered spar
  with spear tips, copper hub + brass boss and four bolts, framed two-tone
  cream canvas panels with ribs, spar list and copper gussets (1 228 verts,
  8-tone palette, 3.82 m span). `BiomeSignature.windmill_blade()` prefers the
  baked `.res` and keeps the old procedural blade as fallback; the rotating
  detail MultiMesh and its budgets are unchanged.
- **Blender-authored glacier & forge detail meshes** (`detail_ice_branch`,
  `detail_forge_collar` builders → `assets/models/detail_*.glb` + `.res`):
  the animated glacier spurs are now faceted frost branches (mineral sleeve,
  snow ring, frost-capped tip with snow lump, two side buds; 308 verts,
  7 tones) and the forge collars are layered hot rings (soot steel base,
  copper band, amber lip, brass rim, copper clamps, two rows of bold bolt
  studs; 1 828 verts, 7 tones). `BiomeSignature` binds them for biomes 1/2
  with white albedo + vertex-colour use and keeps the emission glow; the old
  cone/torus primitives stay as fallback. 36 / 24 animated detail instances
  and batching are unchanged.
- **Blender-authored obstacle kit** (`detail_bumper_band`, `detail_bumper_cap`,
  `detail_block_top`, `detail_block_foot` → `.glb` + `.res`): the four
  `PremiumObstacleFinishes` GPU batches now draw authored trims — ribbed
  brass/slate peg bands with diamond studs (460 verts), drafted peg caps with
  lip, dark inner ring, boss and six radial ticks (382), embossed block top
  plates with border frame, darker inset panel, corner studs and centre boss
  (656) and moulded rubber footings with groove bands and corner pads (624).
  `obstacle_finish.gd` binds them with the primitive meshes as fallback,
  keeps the per-instance tints (vertex colours now flagged sRGB so the relief
  contrasts properly) and the exact four-batch draw count;
  `tests/obstacle_details.gd` guards budgets, silhouettes, tints and fallback.
- **Blender-authored near-track silhouettes** (`spire_woodworks` /
  `shrub_woodworks`, `spire_glacier` / `shrub_glacier`, `spire_forge` /
  `crown_forge` → `.glb` + `.res`): the two flanking 36-instance world
  batches (`SignatureWorldSpires`, `WorldAccentForms`) now draw authored
  meshes instead of primitive cones — layered forest pine with understory
  bush (328 + 96 verts), crystal cluster with a small frost shard (282 +
  204 verts) and a riveted foundry stack with flared crown (648 + 534
  verts, glowing ports and louvers). `track_universes.gd` binds them through
  `AUTHORED_SPIRES` / `AUTHORED_ACCENTS` + one painted material per biome
  (soft 0.22 emission for Glacier/Forge) with the original primitives as
  fallback; still 8 world batches, 36 instances each, shadowless and visible
  on every quality tier. `tests/authored_world.gd` guards the contract.
- **Blender-authored pinball kicker column** (`bumper_column` → `.glb` +
  `.res`, 504 verts, 964 tris, 7 chrome/lacquer tones): the
  `BouncyLacquerColumns` batch (6 physical spring posts on every course)
  now draws a stepped plinth, chrome collars, lacquer barrel with machined
  grooves, domed shoulder, crown cap, centre stud and six top bolts, all
  inside the physical 0.67 m × 1.34 m cylinder envelope.
  `arcade_bumpers.gd` binds it (`AUTHORED_COLUMN` + `_authored_column()`),
  keeps the plain cylinder as fallback and flips `vertex_color_is_srgb` so
  the per-instance spring-tier tint still modulates the authored tones;
  batches, counts, colliders and pulses are unchanged.
  `tests/bumper_art.gd` guards the contract across the three biomes.
- **HUD control restyle** (`scripts/touch_controls.gd`, draw-only): the
  steering pad is now a frosted-glass overlay (soft halo, quieter fill,
  slim light rim over a dark under-stroke, inner guide ring, four cardinal
  ticks, 25 px knob with backing and filled core) and the boost gauge is a
  machined dial (24-tick outer bezel, charge arc inset at radius − 4.5 with
  an open top notch so 100 % never fuses into the bezel, brighter charge
  tint, glass well with inner ring, smaller BOOST title over a larger
  percentage). Input geometry, radii, boost centre and all touch tests are
  unchanged; no extra draw calls.
- **Floating HUD labels get pills** (`scripts/hud.gd`): the drafting `DRAFT`
  tag and the closest-rival callout now sit on tracked dark-navy accent pills
  (rounded mint border, bottom weight, offsets extending past the label rect,
  `mouse_filter = IGNORE`) instead of raw text over the 3D scene; labels also
  keep a dark outline. `tests/hud_label_pills.gd` guards the pill contract.
- **Blender-authored sector sign boards** (`sector_sign` → `.glb` + `.res`,
  848 verts): the six `SectionMarker_*` labels are no longer raw billboards —
  each sits fixed on a grounded steel plaque (beveled frame, dark slate inset,
  two trim ribs, four copper corner rivets, crown block, mounting post with
  shoe and back bracket) angled toward the lane, all six drawn by one
  `SectorSignPlates` GPU batch (`course_dressing.gd`, vertex-coloured painted
  material, box fallback, one extra draw call). `tests/sector_signs.gd`
  guards the board, labels, budget and fallback.
- **Blender-authored checkpoint flank posts** (`sector_post` → `.glb` +
  `.res`, 1 276 verts, 12 tones): the six `<Biome>SectorPostBatch` pylons at
  every checkpoint are now authored meshes — stepped footing, banded pillar
  with a front flute, moulded plaque frame with a widened inset face,
  corner rivets, top cap and a sconce cradle seating the pulsing beacon
  lens. `game.gd` binds them (`AUTHORED_SECTOR_POST` + `_authored_sector_post`)
  through the biome shell colour (vertex-colour flags on the authored path,
  merged box primitives as fallback); the `SECTOR 0X` labels are scaled to
  30 px / 0.0082 and anchored on the inset face. Same six instances per
  course, one batch, no new colliders. `tests/sector_posts.gd` guards it.
- **Legibility pass** (HUD type + checkpoint presence):
  telemetry/leaderboard text sizes raised (`speed` 19, `remaining` 21,
  `leaderboard` 18, `network`/`ghost` 16, `fps` 17) and the race
  notification card tightened (anchors 0.372–0.456) so short callouts no
  longer sit in a half-empty box; authored checkpoint posts use a lifted
  biome shell (`lightened(0.28)`, metallic 0.42, roughness 0.40) so frame,
  inset and bands escape the silhouette, and the pulsing beacons run hotter
  (1.25 idle, 0.85–1.90 pulse). `tests/hud_legibility.gd` + the extended
  `tests/sector_posts.gd` guard both.
- **Live leaderboard header + card QA**: the top-right card is born as
  `TOP RACERS` (no more transient `LEADERBOARD` placeholder before the
  first throttled HUD tick); verified with a populated live race (header +
  three names + star line fit the 18 px rows) and the tightened race card
  with the longest callout (`CLEAN OVERTAKE!  ·  Cinnamon`) on one line.

The previous verified QA package remains 1.163.0-rc / versionCode 177 at
`281411f271b7b1162ff7896f03441541d91cabbd`; the new candidate must pass the
full GitHub Actions build and physical handset checks before any Play upload.
See [candidate release notes](docs/ANDROID_CANDIDATE.md) and the
[Play Store launch kit](docs/PLAY_STORE_LAUNCH_KIT.md).
This is a QA package, not a Play production AAB. Preserve the existing
installation and export the career code before considering any reinstall.

**Consolidated Android candidate — 15 December 2026.** The complete main-branch
verification passed at revision `281411f271b7b1162ff7896f03441541d91cabbd`.
[Validated debug APK and build identity](https://github.com/dbrckk/Marble-race-/actions/runs/49545020608).
See [candidate release notes and acceptance gates](docs/ANDROID_CANDIDATE.md).
This is a debug QA package, not a Play production AAB. Preserve the existing
installation and export the career code before considering any reinstall.

**Playable scope (December 2026):** three visually differentiated 3D worlds with physical elevation changes, nine repeatable obstacle layouts, 30 individually simulated glass marbles, real banked and elevated side-route shortcuts, six player perks, progression, ghost comparisons and optional online races. A local **Daily Dash** proposes the same circuit, layout and perk to every player each day, tracks a day streak and copies a short shareable result; it never touches career bests or unlocks. Autonomous opponents use deterministic physical steering, real route choices, anticipatory passing and forecasts of moving hazards; human steering stays entirely manual. The phone HUD previews real course geometry and estimates when Forge pistons will be open or blocked on arrival, with a nonrepeating audio danger cue. The three pistons share an illuminated shoulder beacon and matched deck markings for their current phase.

The briefing keeps the circuit name, layout and leading driving advice above the perk choices. All six perks appear before the map, with the full map and reference notes underneath. Start and Back remain pinned when the player scrolls. In race, fork guidance takes precedence over distant clear-gate forecasts and rival labels, while physical gate warnings and the rival's world-space marker stay available.

At the Gauntlet fork, the HUD compares approaching traffic on the main line and the bridge entrance. A congested entrance favors the main track when the player is lined up for it. The bridge remains an option when its entrance is within steering reach. The HUD advises saving boost when the traffic forecast offers no alternative.

Once the player's marble is on the Gauntlet bridge, the HUD switches to the first precision gate. It reads the next part of the bend before forecasting alignment at the gate. Amber stripes trace the scoring corridor on the banked deck.

When a nearby rival could occupy that line, the gate cue advises saving boost. Traffic from the lower road stays out of the forecast. In online races, uncertain nearby motion prompts the player to check traffic.

Crossing each precision portico switches the cue to the next. The final Gauntlet portico previews the ramp and tracks alignment in the air. If the projected crossing is above the scoring window, the HUD warns the player. Nearby traffic takes priority, and the exit piston forecast resumes after the gate. At the return to the main road, the race director compares arrival times of opposing marbles on Woodworks and Gauntlet. The HUD distinguishes single traffic from a pack, advises saving boost when the lane is occupied, and keeps the closest crossing rival highlighted.

A fixed-size **YOU** badge projects from the local marble onto the driving view. Two contrast brackets appear at the starting grid and in close traffic, then fade as the pack opens. The overlay uses the existing 10 Hz rivalry sample, leaves camera and touch controls available, and preserves the look of equipped skins. The ceiling stops obscuring the road when a camera rises above it, while still shading the track.

In solo races, a single in-world marker and the HUD identify the relevant nearby rival by name and side. A stable side-by-side contest gains slightly wider chase framing. Actual same-level passes show the overtaken racer or combine quickly successive passes into one callout.

Woodworks, Glacier and Forge have individually shaped guardrails with timber, ice and steel finishes. Each circuit draws its main guardrails in one instanced batch, including the colored trim. The physical guards and shortcut openings follow the existing course geometry.

Each circuit opens with its own pair of starting towers. The six lamps count down with the HUD and turn green when the race starts. The countdown sits under the speed panel to leave the track, the marbles and the first obstacles visible.

The three timed hazards have their own silhouettes: a banded timber arm, a chamfered ice shutter and a ribbed forge piston. Per-biome geometry is shared across all layouts, with two visible meshes per moving body. The Woodworks and Glacier approach paint uses a bright stripe over a dark border. At the same six camera viewpoints, the draw-call count matches the previous build.

The precision bridges have bent timber frames, faceted ice fins or vented foundry frames. Their open tops keep the chase-camera sightline clear. The bridge piers and main-road vault pillars reuse one mesh per biome. Bridge braces and precision frames keep their existing render batches and the real posts still define the same racing corridor. Nine matched desktop GL Compatibility views report the same draw-call counts as the previous build.

In solo play the existing airtime probe confirms contact with a real bridge floor twice before crossfading to a timber, ice or steel rolling loop. It lowers the rolling sound during a jump and fades back to the main-road loop at the merge. Short local entry and exit ripples reuse the landing pool on Balanced and Ultra. The standard trail picks up the bridge tint on contact. Build the original bridge Foley with `python3 tools/generate_bridge_foley.py` (NumPy and FFmpeg).

Online clients use two fresh server positions to estimate the speed of their own marble. The same nearby floor probe drives the bridge crossfade, trail and transition ripples. Stalled snapshots and large corrections suspend these effects until the visible marble catches up. The local WebSocket integration checks both clients through a bridge approach and merge.

The local marble's rolling sounds at the same level in chase and overhead cameras. The mix lowers wind and light glass contacts in a pack. A confirmed pass briefly lowers wind for a single cue, while predictive danger warnings and strong impacts take priority. The rolling crossfade and the existing spatial impact pool handle both materials without extra audio channels.

Turbo feeds into the existing wind loop. The actual track or bridge bend softens the wind and raises the rolling sound near a turn. The mixer gives predictive warnings priority over turbo ignition and lowers active speed cues during the warning. The same frame orders the HUD warning before the local turbo sound.

Glacier's low-friction slabs and bridge use the ice rolling sound after confirmed floor contact. Lateral slip beyond the current route's heading brightens the ordinary trail and lowers the wind. After a slide, two contacts with grippier road restore the main rolling loop with a short sound and warm surface ripple. The existing local floor probe, rolling voice and ripple pool provide the feedback in solo and online races.

After a real jump or the downstream edge of a banked apex, two stable road samples trigger a short return from wind to rolling sound. The ring follows the physical floor normal and bank departures use a short biome-specific contact sound. Online clients derive the same local presentation from fresh server positions and the local floor probe. Airborne statistics continue to be recorded in the solo race flow.

The opening and final modules have darker obstacle shells and outlined amber hazard paint. Paired mint chevrons mark the physical entry gaps and a dashed ring marks the paddle sweep. Each module keeps its single batched mesh and remains visible in Economy.

Rival marble glass uses two GPU instance batches, one for each level of detail. The camera culls each rival before submission, while the original roll, palette, collision body and race logic remain independent. The player's glass keeps its own material for skins and boost. Matched 640 × 360 GL Compatibility frames at the start of the three circuits use 38 fewer draw calls each. This is a rendering workload measurement on a desktop, with handset frame times to be measured separately.

The chase camera carries forward travel through its damping so the player marble stays framed at racing speed. The touch stick rim matches full analog travel, and the boost button displays its charge and depletion directly. Driving notices sit higher on the screen and a farther edge forecast yields when a closer warning and the route choice are both visible. Circuit selection and menu options have separate space, including direct access to skins and backup.

At the first fork, pale mint arrows trace the main road and amber arrows lead through the physical opening onto the bridge. The HUD gives the direction and time to the turn, then prompts at the opening. Woodworks and Glacier have open checkpoint wings that keep both choices in view from the chase camera.

Bridge exits now share deck-aligned return arrows and a sign at the lip. Woodworks keeps the camera clear at the second checkpoint and keeps the merge cue through the lip. Glacier presents the merge direction and upcoming shutter in one panel, then hands off to the normal collision warning when the marble rejoins the track.

The finish is marked by a two-row checker stripe and lateral oak, ice or steel pylons. The third checkpoint keeps its signs beside the track so the finish remains visible. Results pin the recorded crossing time, rank and layout above the scrollable details. A fall and a timeout have separate outcomes. Retry restarts the current layout with the same perk and its matching personal ghost, while Next Layout rotates the obstacles.

The race checks where the marble crosses the finish plane between physics ticks. Rolling and airborne crossings above the deck count. Passes beneath the deck or beside it do not enter the standings. Offline Forge leaves more space between the rotating paddle and hammer where their combined contacts could push a marble through the deck.

A completed solo run records four passages per sector. A same-layout practice retry compares the selected sector with the preceding run and highlights the passage with the largest time loss on the map. The comparison works along the main road and the elevated bridge. Missing measurements keep the normal sector summary available. Retrying that sector again marks the highlighted passage on the race radar. The driving panel shows the distance to its entry or exit when nearby, and clears it after crossing. Urgent hazard cues still take priority.

Solo checkpoints show the cumulative lead or gap against a ghost recorded with the same layout and perk. The results pin all four sector times, the time gained or lost in each sector, and the sector with the greatest loss. The finish comparison uses the ghost you started with, including when the race sets a new record. Older ghosts supply a finish comparison and acquire sector times when a new record with valid checkpoints is saved.

Open **View Map** after completing all four timed sectors. Tap a section of the map or use the four sector buttons to see its time, entry and exit alongside the physical course features. The greatest loss to the ghost is selected when available. **Retry Same Layout** from the map targets your selection with the same obstacles and perk.

The selected sector numbers its obstacle groups, moving gates, surface zones, spring posts and bridge transitions in race order. Approach chevrons mark the painted route cues or the leading edge of the corresponding physical feature.

On that retry, the radar marks the sector entry. An approach cue displays the remaining distance and appears sooner at higher speed. Sector 1 is announced during the countdown. Hazard warnings and race feedback take priority in the HUD.

The radar and HUD then follow the next numbered feature on the chosen route, using its approach and obstacle positions from the map. The bridge merge appears on the bridge route. Passed features clear as the marble advances.

Finish the guided retry to see the targeted sector's previous time, current time and time gained or lost in **VS LAST TRY**. Restarting that retry from pause keeps its reference time. Returning to the same layout again from the results uses the just-completed attempt. After targeting a specific passage, the results show its previous and current times and the change to the hundredth. The map button can still lead to a different passage if it cost more time on that attempt.

Enable **FPS DISPLAY** before racing to collect frame pacing by course phase. Results offer **COPY FPS REPORT** and an Economy/Balanced comparison on the same layout and perk in solo races.

During an online race, Leave opens a confirmation without pausing the match. Career saves are staged and checked before replacing the live file. Woodworks and Glacier share one snapshot of eligible marble positions per physics tick. Forge checks the active vents directly.

In solo races, a marble trapped after repeated recovery attempts near the final obstacles can back away briefly and roll around the obstruction. A crowded physics replay checks that the player crosses the stripe on all nine layouts.

On the third solo Forge layout, the low crest sits after the final banked turn. The approach to the central gate post stays clear even when a pack arrives together. Online races use the crest position on the deployed server.

On the third solo Woodworks layout, the left spring post has more room beside the rail and matches its marker on the course map. On the first solo Glacier layout, the last crest sits after the banked turn. Both changes are checked with a 40-marble pack launched earlier into the sector.

At Glacier’s bridge exit, the race authority checks for a rider cutting across a pass. The bot cancels the move and opens a longitudinal gap while steering back. A dedicated WebSocket server and two clients exercise the maneuver on all three layouts.

After yielding at Glacier’s bridge exit, a bot remembers the slowdown when evaluating the next passing opportunity. An occupied passing lane keeps it in line. Six touch-driven replays check speed recovery and completed passes across the three layouts.

A bot following a rival that yields at Glacier’s bridge exit can now slow down before the shutter. Six close-queue replays measure actual contact between all three bots and the player as the group crosses the join.

When a player steers off the Glacier bridge into traffic, approaching bots estimate when the two lines will meet and ease off if the player is directly ahead. Six touch-driven trials cover the merge and shutter across all three layouts.

At Glacier’s return shutter, a bot rechecks the passing lane as soon as it commits. If a rival cuts in, the bot cancels the pass, steers back toward its previous line and follows traffic through the shutter. Nine physics replays cover early and late cut-ins across the three layouts.

A Glacier bot that brakes behind a slower racer can resume its pass once the lane opens. A trailing bot waits for the lane change to finish, and bots recheck nearby traffic more often during the maneuver.

Glacier’s bots now compare stopping distances while following traffic. Three bots can slow behind a near-stationary marble and regain speed through the shutter in order. On Forge, a solo marble repeatedly wedged between a slalom block and a baffle can back out before turning inward.

When the Glacier return lane is occupied, a bot eases off and brakes based on the gap and relative speed of the marble ahead. The existing physics carries it back up to speed as space opens.

When a faster bot catches a slow racer at Glacier’s return shutter, it checks the lane opposite the sweep before committing to a pass. It rechecks that lane while passing and yields if another racer occupies it.

Glacier forecasts the return shutter at the entry, midpoint and exit of a marble’s crossing. A slower marble gets a longer warning window, and ten-marble regression runs cover twelve offsets across the shutter cycle on each layout.

Glacier’s first left baffle after the bridge is narrower and closer to the rail, giving a marble pushed sideways by traffic room to recover. The physical regression now sends ten marbles through the merge at mixed speeds.

At Glacier’s bridge return, the raised crest sits on the far shoulder. Marbles on the main track have a clear passing line alongside racers coming off the bridge.

Glacier’s bridge rejoins through a wider opening. Staggered shoulder obstacles leave a usable line from the bridge to the timed shutter on all three layouts. The shutter still varies by layout.

At Glacier’s bridge exit, flanking ice ribs leave both driving lines visible. The last bridge frame opens up and paired sector beacons mark the actual timing line, so racers can see the return arrows and the shutter ahead.

Glacier’s shortcut keeps its right-merge cue through the actual junction. Amber arrows mark the bridge exit and the route toward the middle of the main track, while the HUD previews the next shutter and reserves the live dodge warning for the main track.

Glacier also coordinates an ice slab with the shutter immediately after it. If the shutter sweeps the normally grippy side, the approach paint guides racers toward the center. The HUD sequences the ice and shutter instructions as the racer crosses the join.

Glacier outlines each physical low-friction slab and uses amber chevrons on the grippier approach. The HUD previews the side and time to the ice, and prompts gentler steering when the marble enters it.

In Forge the HUD now shows one piston or vent forecast at a time. An approaching threat takes priority over clear-line messages, and a rare pickup stays visible when it comes before the hazard.

While still on Forge’s bridge, the HUD forecasts the first piston across the full crossing window and shows where to aim after merging. The hazard’s shoulder sign and floor stripes display its current phase.

Forge marks the main line in mint and the bridge entry in amber. The route HUD gives the distance and estimated arrival time, then holds the merge direction for bridge racers until the roads rejoin.

Forge’s three overhead passages now use open industrial ribs with lateral lights. Numbered edge markers and their pulsing beacons sit on the three timed sector lines, keeping the road and upcoming mechanisms visible through each passage.

The racing HUD reserves the center for driving cues and shows one performance notification beside the track. Rival identification and urgent piston warnings stay legible when a sector split and a double pass arrive together.

Moving hazards now carry contrasting approach markings, and Forge pistons and vents show their active states on the floor. At racing speed the HUD reads farther ahead and points to the clear side. Four original sound cues identify genuinely threatened lines while briefly lowering the music and wind.

Glacier marks the real low-friction strips and previews the grippy side of the lane. In solo, a marble repeatedly wedged near the edge now gets a physical inward recovery impulse after the usual attempts have failed. Forge forecasts physical vent crossings and gives the direction to pass a piston when it will block the chosen line. All three circuits now mark the actual bridge opening, and bypassed main-track hazards are filtered from the HUD.

In solo races, the four instant human-only pickups now have authored lines on Glacier and Forge. Their distinct silhouettes, shared pre-race map positions and speed-scaled previews help distinguish the four effects. The forecast yields to earlier urgent moving-gate warnings. A repeatedly wedged solo marble on Forge can now back away from the rail and slalom with a physical recovery impulse.

The first solo Woodworks race teaches steering and boost as soon as each control takes effect. The guide explains how to collect the instant turbo diamond and where the amber bridge arrows lead. Either route completes the guide once both controls have been used. Urgent hazard warnings take priority.

A **genuine solo slipstream**: follow a moving rival on the same physical level to earn a modest, gradual turbo recharge and force-driven acceleration, with a readable DRAFT cue. It scans nearby opponents at ~7 Hz, resets on every rematch and cannot grant unauthoritative boosts in network sessions. See [v1.41 slipstream mechanics and constraints](docs/SLIPSTREAM_SOLO.md).

This is an **Android debug candidate** with rare-item route previews and touch HUD guidance; its newest changes are accepted only after the full CI build passes. It is not a Play Store production release. GitHub Actions covers a 120-second full-physics AI race on each world, route/contact regressions, touch UI, server integration and Android APK packaging. Physical Redmi/Android frame-time, heat and touch feel remain to be verified on the actual handset; production signing and a release AAB are separate tasks. See [safe Android updates](docs/ANDROID_UPDATES.md).

### Original v0.6 design baseline (retained for development history)

- 40 independently simulated rigid-body glass marbles with seeded visual variations and position-aware AI
- 18 segments of inclined wooden planks, rounded colorful safety rails, toy blocks, posts, slalom, rotating paddles, *new swinging hammers*, start/finish arches, checkpoint gates
- Procedural PBR-ish oak color + normal maps; glossy 3D glass shader and soft rim highlights; rounded wooden and plastic geometry
- Warm miniature-workshop environment: walnut workbench, shelves, colored toys, suspended lights, distance fog
- Six perks: Lead Core, Grip Tape, Bounce Back, Aerodynamic, Sticky Magnet and Head Start
- Physically driven recovery impulse for marbles wedged against obstacles — no teleporting or forced scripted paths
- Celebration bursts and audio checkpoints as the player crosses three progress arches
- Responsive orbit-style third-person camera with velocity-dependent field of view and impact camera shake; touch steering, rechargeable boost, three views
- Animated player spark trail, responsive 2D menu and racing HUD with Rajdhani UI fonts
- **v0.4:** physically rolling boost halo, layered swirling-glass optics, instanced brass track rivets, animated checkpoint lanterns and painted chevrons. Adaptive wind and a dynamic percussion stem respond to marble velocity; original finish fanfare and mute preference stored locally.
- **Audio**: quiet original synthesized looping soundtrack, original countdown/start/finish/boost tones, speed-following wooden rolling loop, CC0 wood/glass impacts and UI click samples with a channel pool; in-game mute toggle
- All gameplay content works without internet access; no tracking, no ads and no account.

## Play

Requires [Godot 4.5.1](https://godotengine.org/download/).

```bash
godot --headless --editor --path . --quit
godot --path .
```

On Android: landscape orientation → **QUICK PLAY** → select perk → **START RACE**. Hold LEFT/RIGHT to steer, hold BOOST to accelerate, select CAMERA to switch angle. On PC: **A/D** or arrow keys, **Space**, **C**. Sound may be disabled in the main menu.

## Get a debug Android APK

**GitHub Actions → "Verify and build Android APK" → latest successful run → Artifacts → marble-race-android-debug.** The workflow downloads matching Godot 4.5.1 export templates, tests gameplay, builds an ARM64 debug APK, verifies signature and publishes the artifact for 21 days.

To build locally with Godot: install matching export templates, Android SDK platform 35 + build-tools 35, JDK 17; configure **Editor Settings → Export → Android** for JDK/SDK; run:

```bash
godot --headless --editor --path . --quit
godot --headless --path . --export-debug Android build/marble-race-debug.apk
```

This produces a **debug-signed** APK for direct installation. For Play Store release, create a private release keystore, sign an **AAB**, validate the Android policy and capture real-device performance; do not commit signing keys or secrets.

## Verification

```bash
godot --headless --path . --script res://tests/smoke.gd
godot --headless --path . --script res://tests/daily_dash.gd
godot --headless --fixed-fps 60 --path . --script res://tests/race_diagnostic.gd
```

The smoke test asserts scene, track, 30 physical racers, six-perk-compatible state, player selection, countdown, motion, boost and camera; the long-running diagnostic simulates 110 seconds of game physics and verifies actual racer progress and finishers. Both passed in the build environment. A GL Compatibility rendering pass at 1280×720 was also captured under Mesa; an Android device GPU performance benchmark is still required.

## Assets and reproducibility

- Original procedural textures/music/icon are generated by `tools/generate_assets.py`, `tools/generate_icon.py`, `tools/generate_soundtracks.py` (loop beds, SFX and tonal cues; `generate_race_audio.py` is a compatibility shim into it) and `tools/render_orchestral_soundtracks.py` (world scores, menu theme, percussion — orchestrated with the GeneralUser GS soundfont, which is **not** shipped, only original recordings are).
- Regenerate music with `/opt/data/venvs/audio/bin/python tools/render_orchestral_soundtracks.py` (numpy + tinysoundfont, `SF2_PATH` pointing at GeneralUser-GS.sf2) and loops/SFX with `pip install numpy imageio-ffmpeg; python3 tools/generate_soundtracks.py`.
- CC0 impact and UI samples from **Kenney**, and **Rajdhani** fonts under SIL OFL. See [asset sources and licenses](assets/licenses/ASSET-SOURCES.md).
- No proprietary graphics, sounds or character designs from the reference video were imported.

## Architecture

`scripts/game.gd` owns the modular environment and race state; `scripts/marble.gd` owns physics and AI; `scripts/audio.gd` owns soundtrack and pooled Foley; `scripts/hud.gd` handles touch UI; `scripts/visuals.gd` generates reusable rounded geometry. Shader materials reside in `shaders/` and assets in `assets/`.

**Roadmap:** real Android handset profiling, collision tuning with real touch, audio mix QA, richer workshop props/track variations, saveable settings and release signing.

## v0.4 render pass

Refined procedural oak grain normal-map response and better warm key/ambient balance; additional metallic specular response for brass hardware. Preserves the mobile GL Compatibility renderer and existing physics.


## v0.5 — visibility, surfaces and tactile sound

- Lightweight **batched soft contact shadows** under every physical marble. A single MultiMesh uses a small transparent radial shader rather than 40 dynamic shadow-casting lights.
- **Lacquered barrier shader** with molded-plastic sheen, edge highlights and tiny pigment flecks; reused by race obstacles and spinning paddles.
- **Distance-culling workshop lights** (updates 4 times/second), reducing active local lights in long courses.
- New **positional collision Foley** with seven pooled AudioStreamPlayer3D voices; rolling audio continues to track the player's marble, with a small impact-based music duck.
- Original generated mechanical gear loop that follows the nearest moving paddle/hammer. Rebuild with `python tools/generate_soundtracks.py` (requires the packages listed above).
- Player's **YOU marker stays upright** instead of spinning with the physical ball. Added minimalist live progress and boost-charge bars.
- Automated smoke coverage for spatial sounds, shadow pooling, HUD widgets and release of visuals when leaving a race.

All new art and sound assets are independently generated. The engine remains the Godot 4.5.1 GL Compatibility renderer; Android arm64 performance still needs a physical-phone check.


## v0.6 — kinetic obstacle art and physical audio

- Rounded spinner arms with embedded hazard markings and 3D metallic endcaps, center bearings, black steel drive shaft and static base supports; visual meshes follow existing `AnimatableBody3D` collision axes.
- Pendulum hammer assemblies with steel floor mounts, brass joints, visible connecting rods and dark end bumpers; only the visual art changes, so collisions and race logic remain compatible with v0.5.
- Kinetic swinging motion is sampled from **physics simulation time**, rather than frame-render timestamps, for reproducible motion and contacts at 60 fixed physics ticks.
- Progress checkpoint beacons now brighten and pulse when the player crosses them; player marble's sphere mesh is slightly more detailed in close-ups.
- Two original generated metallic impact sounds are spatialized when the player's marble contacts a spinning paddle or swinging hammer (wood and glass impacts remain unchanged).
- `tools/generate_metal_impacts.py` reproducibly generates the new OGG sounds using NumPy and FFmpeg; no commercial audio dependencies.
- Smoke test now asserts all five spinners, five pendulums, hinge meshes, checkpoint flashes, impact sound resources and time-based kinetic animations. Android APK exported for ARM64.
- Rendered image of a real gameplay frame: [v0.6 GL Compatibility preview](docs/screenshots/v0.6-race.jpg). This preview is a software Mesa rendering, not a phone FPS benchmark.


## v0.7 — cinematic tabletop art pass

- Refined glass with two inexpensive studio-softbox reflections directly in the mobile-compatible shader.
- An entirely decorative **new scene layer** adds instanced brass rail top edges, walnut cross bracing, fastener/section markers, checkpoint flagpoles and actively waving silk flags.
- Course dressing has no collision shapes, so race physics and AI remain unchanged; geometry shares shader/material resources and is primarily positioned off the rolling surface.
- The existing 40-racer simulation, mobile GLES Compatibility renderer, six perks, obstacle art, positional audio and dynamic sound stems are retained.

Before release, run the full headless race simulation, capture the graphical regression screenshot and generate a signed Android debug APK. Physical handset benchmarking remains separate from CI validation.


## v0.8 — Toy track polish and Android profiling

- **New obstacle construction details:** chromed protective rings, molded bumper feet, colored peg inlays, contrasted slalom and gate plate finishes. The original colliders are unchanged; the finish uses only **four MultiMesh batches**.
- **Audio:** two synthesized original soft and hard rubber collision recordings, played positionally for pegs; generated reproducibly with `tools/generate_bump_sounds.py`.
- **Mobile render settings:** switch among **ECONOMY / BALANCED / ULTRA** in the title screen. Economy disables expensive lighting effects and decorative batches; Ultra extends local light visibility. The gameplay physics are identical in every mode.
- **FPS display:** optional live counter in the race HUD to profile a real Android handset; switch from the menu. Video settings are saved offline in `user://marble_settings.cfg` and **do not overwrite** the user's saved sound setting.
- Import, physics and Android export smoke checks cover the additional sound and visual assets. The graphics presets trade visual quality against battery/heat; actual device FPS remains to be measured.



### v0.8 OpenGL captures

These captures were generated from the actual Godot Compatibility renderer, not AI concept art.

![v0.8 Android-style main menu](docs/screenshots/v0.8-menu.jpg)
![v0.8 marble race in progress](docs/screenshots/v0.8-race.jpg)



## v0.9 — Rebuilt Android touch controls

- Left **floating analog joystick** with a dead zone and progressive steering force; smooth force application during fixed physics ticks.
- Independent right **press-and-hold boost zone** supporting two fingers concurrently. Lift boost without cancelling steering, and vice versa.
- A safe bottom-right camera/pause region that does not accidentally trigger boost.
- Menu options **SOFT / NORMAL / SHARP steering sensitivity** and **RIGHT-HAND / LEFT-HAND layout**, saved in the same config file as existing graphics and sound settings.
- On-screen joystick/boost feedback is drawn in Godot, without external textures or dependencies.
- Existing keyboard A/D, arrows, Space and C controls remain available.
- New deterministic `tests/touch_controls.gd` simulates two fingers, joystick motion, independent release, boost/camera conflict protection, saved settings, layout swap and cleanup on menu return.

Manual Android touch latency and ergonomic checks are still required on real hardware.


## v0.10 — final art and Android performance pass

- **Track batching:** 180 individual oak plank render meshes, 108 lacquer rail render meshes and 360 engraved inlays now use **up to 12 MultiMesh batches**. Their original static colliders remain intact, preserving physics.
- **Two material-colored lane-marking GPU batches** replace hundreds of one-off decorative draw instances.
- Original procedurally generated 256px pigment microtexture gives lacquered obstacles subtler roughness variation and satin edge highlights, using a texture fetch rather than multiple per-pixel trigonometric functions. Rebuild with `tools/generate_lacquer_micro.py`.
- **Balanced/Ultra marble LOD:** shared sphere geometry avoids spawning 40 duplicated sphere meshes; Ultra uses extra glass facets, Economy reduces mesh resolution. Original marble-glass shading retained.
- **Mobile frame pacing:** Economy caps rendering to 30 FPS, Balanced/Ultra to 60 FPS; physics stays at 60 Hz. Ultra adds 2x MSAA (supported in the Compatibility renderer); other modes avoid unsupported FXAA.
- **Camera clipping optimization:** sight distance depends on selected graphics quality (85/115/155 m); near plane now 0.16 m for improved depth precision.
- **Contact-shadow updates:** no work while hidden or racers frozen; 30Hz in Balanced, 60Hz in Ultra. Moving marble shadow maps are disabled in favor of the existing batched contact shadows.
- **Shared physics material** for regular AI marbles and track planks reduces replay-time allocations without changing their mass, friction, bounce or forces.
- All prior touch controls, music and SFX, six perks, race logic and decorative obstacle art are preserved.

See [measured render benchmark](docs/PERFORMANCE.md) and [current OpenGL screenshots](docs/screenshots/v0.10-race.jpg).

**Status:** verified in Godot 4.5.1 with complete race simulation, two-finger input regression, OpenGL captures and locally signed debug APK. Actual Android GPU FPS/battery/thermal behavior must be confirmed on the player's device; Play Store release still requires the publisher's release signing key.

## v0.11 — Android control layout fix

Larger analog joystick and boost zone, camera and pause above the touch zone, boost activation confined to the bottom 31% to prevent false taps. Clearly visible BUILD v0.11 on both menu and race HUD. Version code incremented to 11. Rectangular LEFT/RIGHT buttons indicate an outdated installed APK.


## v0.12 — Championship edition

The former single-course prototype now has a small **offline three-track championship**, explicitly designed to feel complete and replayable:

- **WOODWORKS** — first course, alternating chicanes and post slalom. Finish **top 10** to unlock SWITCHBACK.
- **SWITCHBACK** — tighter alternating obstacles and faster kinetic mechanisms. Finish **top 8** to unlock GAUNTLET.
- **GAUNTLET** — advanced layout, faster hazards and tighter openings. Race for top-three gold.
- Per-attempt course variants prevent every race from repeating exactly the same section order; 40 physical contestants retain their normal physics.
- All obstacle modules have **genuine anti-edge shutters**. Riding permanently along the wall is no longer a valid global shortcut. Their inboard gaps remain traversable, and the final runout is intentionally free of hazards to make reaching the finish fair.
- **Career persistence:** total starts, finishes, wins, podiums, best position, best time and up to three medal stars per course saved offline to `user://marble_career.cfg`. Saving happens once at results. Existing sound, graphics and controls settings remain in `user://marble_settings.cfg`.
- **New track selection menu** with lock indicators, personal bests and progress; **updated results** show completion, personal bests and newly unlocked tracks, plus a direct continuation to the next unlocked circuit.
- Simplified race overlay: top three plus player instead of a seven-line leaderboard, course name and number of finishers, smaller pool of workshop props and a more coordinated muted color palette.
- Added automated career persistence, locked-track user-interface and three-course complete race tests. No test writes to the user's actual career save location.

### Android validation

`tests/smoke.gd`, `tests/touch_controls.gd`, `tests/career.gd`, `tests/ui_regression.gd`, `tests/courses.gd` and `tests/end_to_end.gd` all run under GitHub Actions. Success is a prerequisite for generating the Android APK.

This is a *complete small-game candidate*, not yet a verified production release. Physical Android QA, tuning the three difficulty curves on a touchscreen, compatibility coverage and a release-signed Play Store AAB remain necessary before public distribution.


### Final gameplay balancing notes

A two-course automated gameplay run using legitimate steering and rechargeable boost (without position modification) achieved fourth place on WOODWORKS and third place on SWITCHBACK. It confirms the TOP 10 / TOP 8 unlock thresholds are achievable with engaged steering; simply drifting passively near the walls is not a viable strategy.

**Current package:** Android 1.0.0-rc.1, versionCode 13. Release candidate / offline single-player championship. No Play Store release signing is performed by CI.

### Championship edition captures

Screenshots below were rendered by Godot 4.5.1's GL Compatibility renderer, not concept art.

![Marble Race championship track selection](docs/screenshots/championship-marble-menu.jpg)
![Marble Race with redesigned obstacle modules](docs/screenshots/championship-marble-race.jpg)


## v1.1 RC — 15 production pillars & game-feel pass

The project now includes a checked [15-concept engineering matrix](docs/15_GAMEPLAY_PILLARS.md) with source files and verification criteria. The new pass adds velocity-aware analog steering, opponent lane targets, predictive chase camera, graduated feedback, adaptive glossy material quality, more readable boost/speed HUD and stronger fully physical anti-stall recovery. No position teleportation has been introduced. The long-course automated regression now requires that the player's marble actually crosses the finish line rather than merely moving 100 meters.

**v1.1 finish-line safety fix:** Ranked/frozen competitors no longer physically
block the finish. This regression was detected by cross-platform CI and is now
covered by a long-race test requiring the player to cross the actual line.

## v1.2 RC — Replay reliability and hazard anticipation

- Repaired obstacle-variation rotation: every attempt now cycles layouts **0, 1, 2, 0** correctly, including the fourth attempt, without rebuilding a matching existing course.
- Old courses and racer bodies are detached immediately before their queued deletion, preventing temporarily overlapping physics bodies during quick restarts.
- Removed stale light and player-marker references after course replacement.
- New unobtrusive HUD shows which physical outer lane is about to be blocked and the approximate distance, based on a cached list of **28 genuine gate colliders**. No additional geometry or per-frame raycasts.
- Added deterministic `tests/replay_variation.gd` regression exercising 4 consecutive starts, verified gate previews and ensuring only one active board.
- Current version 1.2 RC is an Android QA build; handset UX and FPS still require physical tests.

## v1.3 RC — Race presentation and results polish

- **Position change feedback:** a compact temporary notification distinguishes overtakes from losing places, appearing only when at least two positions change so the HUD avoids excessive flicker.
- **Career-consistent results:** the finish header uses the same one-, two- and three-star thresholds as the stored career. The results panel displays cumulative circuit stars, clear DNF state, personal best and unlock notices. The leaderboard heading now correctly says TOP 5.
- **Adaptive celebration particles:** checkpoint bursts scale by quality profile (12/24/45) and victory confetti by 32/68/100, with a shorter emission lifetime on Economy.
- Added `tests/visual_polish.gd` to cover result semantics, persistent medal display, scene UI and particle quality budgets; wired into GitHub Actions. Existing physics, course, controls, persistence and Android CI tests remain mandatory.

This is a tested Android debug build, not yet the store-signed public release.


## v1.4 RC — Four live sectors & permanent personal bests

Each of the three circuits now has **four measured sectors** (start → CP1, CP1 → CP2, CP2 → CP3, CP3 → finish). A small on-course toast shows the elapsed time for each segment and the difference from its previously saved personal best, using color to distinguish faster/slower sectors. The results screen shows all four split times, with ★ on new sector records.

Records are saved offline alongside existing career progress, independently for every track, and are updated only after a completed race. DNF, malformed timestamps, out-of-bounds crossings and skipped checkpoints cannot fabricate personal bests. The final sector uses the physical finish-line crossing time, not the later results-screen time.

**QA:** `tests/sector_timing.gd` verifies persistence, isolation between tracks, input validation, four genuine splits, finish timing, missing checkpoints, DNF handling and results UI. GitHub Actions runs it automatically before producing the Android ARM64 APK.

## v1.5 RC — Android-safe race pause screen

- Replaces the previous single PAUSED caption with a dedicated pause overlay containing **Resume**, **Restart current race**, and **Main menu** controls sized for landscape Android screens.
- Shows live race position, elapsed time, equipped perk, boost charge, actual track progress, and the next blocked rail if one is nearby.
- Explicitly releases both touchscreen fingers and clears steering/boost so a held input cannot become stuck when resuming.
- Pauses simulation when Android backgrounds the app; never automatically resumes in the background or on return.
- **Escape / Android Back** and keyboard **P** toggle pause; the existing HUD pause button still works.
- The new pause_lifecycle regression test checks frozen race clock, control-release safety, resume, restart, app-background handling, and exit.
- The screenshot in docs/screenshots/v1.5-pause.jpg was captured directly from the Godot renderer.

This remains a debug-signed Android release candidate requiring physical-device UX, battery and audio QA before Play Store signing.

## v1.7 RC — Dedicated Internet multiplayer (2–4 real players)

This release introduces a **real remote-server design**, replacing the Wi-Fi-only prototype:
- A dedicated Godot 4.5.1 headless Linux server simulates all 40 physical marbles.
- Android clients connect using encrypted WSS to a public server. Neither port-forwarding nor shared Wi-Fi is needed.
- **Quick Match** waits for public players; **Create Private Room** generates a six-character invite code that another player can use to join the same room.
- Games start automatically once 2–4 players are connected. AI fills the other marble slots.
- Server snapshots synchronize 40 marbles at 10 Hz; clients interpolate, and send only bounded input controls.
- The server owns boost energy, physics collisions and race timing. On disconnect the AI takes over.
- Online races do not change offline progress, personal best times or championship records.
- The CI launches three independent Godot processes to validate the protocol.
- Deploy instructions: see server/README.md.

**Known limitation:** one active public OR private room per server instance (up to four humans), not a global high-capacity matchmaking network. Worldwide play requires a public WSS domain and a running server. A local integration run does not establish that global access is already live.

## v1.7.1 RC — Internet connectivity resilience

- Reject malformed and insecure public WebSocket addresses before attempting connection.
- An unreachable Internet endpoint now times out after 12 seconds, closes its transport, and restores the offline menu state instead of leaving the user stuck on Connecting.
- The tests/internet_timeout.gd regression is included in GitHub CI.
- A dedicated public server is **not included** in the APK. Deploy the container and configure its wss:// endpoint before describing worldwide matchmaking as live.

### Public worldwide endpoint (Render free)

The default Android matchmaking endpoint is now `wss://marble-race-global.onrender.com`, hosted by the user's connected Render workspace as `marble-race-global` on the free plan, region Frankfurt. A cold server may take up to 90 seconds to respond; the timeout prevents an endless spinner. Sessions remain **one room per instance** (2–4 people) until multi-room allocation is implemented. Free services may suspend after inactivity and are subject to compute limits. The endpoint must still pass a public connection test; a configured URL is not proof of availability.

## v1.9 RC — Network reliability and production hosting

- **Online race ping indicator**: RTT measured using small Godot RPC probes
  (one every 2.5 s), smoothing, and FAIR/SLOW/STALLED states.
- **Disconnect recovery**: 18 s admission timeout after connecting and 12 s
  missed-snapshot timeout during matches. Controls/sessions are cleaned up and
  players can return to offline races; failed connections no longer hang forever.
- **Render /health endpoint**: dedicated server has a standard-library Python
  WebSocket pass-through gateway on the public port, forwarding only WebSocket
  upgrades to the internal Godot server. Normal HTTP health probes return JSON
  rather than flooding Godot's failed-handshake logs.
- **Safe shutdown**: SIGTERM/SIGINT terminates the Godot backend and releases
  both ports, including during Render deployment replacement.
- **Testing**: `tests/network_qos.gd`, `server/test_edge_gateway.sh`,
  `server/online_integration.sh`, existing solo races and Android export.
- **Star-list audit**: see [review of Godot-specific resources](docs/STAR_LIST_GAME_REVIEW.md);
  references vetted but no unlicensed or resource-heavy addons bundled.

**Remaining limits:** this is still one concurrent 2–4-human-player online
room per free Render instance. Public cross-country mobile performance has
not been measured. Debug-signed APK only; not yet a Play Store production AAB.

## v1.10 RC — Mobile adaptive frame pacing

The graphics selector now offers a fourth **AUTO** option alongside Economy,
Balanced and Ultra. AUTO starts at Balanced and monitors the real device FPS during
races. If a sustained 12-second period stays under 39 FPS, it switches to Economy.
If a sustained 28-second period rises above 55 FPS, it restores Balanced.
The middle band clears the timer and prevents oscillation near the thresholds.
Automatic mode never enables Ultra because stable Android play matters more than
unpredictable visual cost. Camera distance, lighting, contact shadows, particle
budgets, AA and sphere LOD follow the effective quality. The user's AUTO choice is
saved without confusing it with the current temporary quality.

Godot headless tests validate all hysteresis transitions, saved preferences and
manual overrides. Real Android frame pacing has not yet been benchmarked.

## v1.11 RC — Race your personal best ghost

- Complete a solo course to save a time-sampled **non-colliding ghost** of your finish. On the next matching course variation **and the same equipped perk**, race against that translucent prior run.
- Ghost plays at 10 Hz with interpolated frames and has no physics colliders or network traffic. It is hidden in Economy graphics mode to conserve mobile GPU capacity.
- HUD displays whether you are ahead/behind your previous trajectory and the target time. The results screen acknowledges new ghost records.
- Only valid, faster completed runs overwrite local ghosts; DNFs and online multiplayer never modify them.
- 1,800-position cap, finite-value validation and three-layout/perk isolation limit corruption and memory usage.
- Test `tests/personal_ghost.gd` covers save/reload, comparison, invalidating a DNF, graphics scaling and online safety.
- This builds on the existing Godot 4 engine; adding Nakama or another external stack is not required for local time-trial ghosts.

## v1.12 RC — Safer online rematches

- Dedicated authority automatically releases steering and boost when a player stops sending controls for **650 ms**, then restores control on the next valid command; other players are unaffected.
- Public and private rooms cycle through **WOODWORKS → SWITCHBACK → GAUNTLET**, then repeat, with obstacle geometry rebuilt on each client to match the server's selected course. A newly emptied room restarts on WOODWORKS.
- New `tests/online_rounds.gd` exercises the dead-man switch, recovery, course switching, 40-racer integrity and room resets in CI.
- The online server still hosts **one room per process**, not independent simultaneous lobbies. Android-device playtesting remains required.

## v1.13 RC — Arcade items and themed racing worlds

- Four sparse, instant-use race pickups in each course: **Turbo**, **Spring**, **Pulse** and **Stabilizer**. No manual activation or inventory.
- **Human racers only**: offline, the local player; online, only authoritative server slots owned by admitted participants. AI racers cannot claim or trigger items.
- In multiplayer, the Godot dedicated server calculates impulses and applies each item once per participating human and round. Shared online pickups remain visible so each participant may claim an item independently; their physics effect reaches clients through the existing position snapshots.
- Pickup geometry uses low-poly glowing orbs and rings; solo HUD shows the pickup type and plays distinct cues built from the game's already licensed bundled sounds.
- Three lightweight, differentiated scenic environments: **Woodland Workshop** (evergreen forms), **Glacier Pass** (ice crystals), **Ember Forge** (basalt spires and warm highlights). All use MultiMesh batches and intentionally have no scenery collision.
- Track material tint, ambient atmosphere, lighting, music/percussion tempo and 1–3 shallow rideable physical crests vary by course.
- New `tests/arcade_items.gd` guards AI exclusions, single-use pickups, multiplayer authority and differences between courses.
- Multiplayer pickup feedback is now replicated directly and reliably to the collecting client (HUD, sound and locally hidden pickup), while physics remains authoritative and synchronized through snapshots. The three sound treatments remix existing music and effects rather than using newly composed biome soundtracks.

## v1.14 RC — Actually different racing-line gameplay

This update adds a **dedicated, authoritative physical game mechanic per track**, not just a cosmetic color change:

- **Woodworks / Woodland Workshop**: five painted **speed lines** near the outside racing lane. Crossing one once gives a small forward impulse, rewarding steering through the alternate racing line. A greater share of obstacle modules use flowing slaloms.
- **Switchback / Glacier Pass**: five **low-friction physical ice sheets**, plus a bounded lateral drift impulse and force while on the icy line; steering can correct the drift. Moving kinetic gates are more frequent.
- **Gauntlet / Ember Forge**: five **periodically erupting heat vents**, with a deterministic 4.8-second cycle and clear animated warning; vent gusts push all nearby marbles, with per-racer cooldown. More kinetic gate sequences and shallow ramps.
- These are **environment mechanics, not items**: they affect AI and human racers equally. The **four rare collectibles remain human-only** and immediately activated.
- The server alone applies multiplayer physics. HUD/SFX for environmental effects are sent to authenticated participating clients; AI players never request notifications.
- New `tests/course_mechanics.gd` exercises individual mechanisms, dynamic telegraphing, layout distribution and client notices.
- All courses continue to use the same common 18-segment straight spine for safe finishability. Full curved spline track topology and exclusive themed soundtracks remain future work. This release adds different racing decisions and physical conditions without breaking existing races.

## v1.15 RC — Continuous winding racing corridors

- The three environments now have different **lateral, winding race corridors** defined by a shared deterministic `scripts/track_path.gd` centerline. Woodland bends are gentle, Glacier bends medium, Ember Forge bends stronger; start and finish gracefully flatten to their original positions.
- The entire playable race floor and physical side guards move with the active centerline, as do obstacle modules, their GPU-instanced lacquer/chrome details, shader-decorated road markings, overhead checkpoint arches and the start/finish structures.
- Each adjacent floor module has an overlapping, genuinely **solid seam bridge** plus two **angled rigid safety guards** to close otherwise dangerous rail gaps at bends. This retains the established 18-section/180-plank GPU-instanced render budget.
- Both AI racing lines and physics-based wall recovery now measure lateral position **relative to the local road center**, anticipating curves while keeping player steering fully manual.
- All 40 starting positions, decorative scenery/flags, rare human-only pickups and environmental effect zones follow the race centerline. Network multiplayer snapshots continue to use ordinary world transforms, with identical deterministic geometry rebuilt on server and clients.
- A dedicated `tests/winding_tracks.gd` checks every section's bend, its collision seam, guard orientation and AI, pickup and hazard alignment. The existing 110-second race, all three track-finish simulations and the full championship still run in CI.
- Design limitation: this is a smoothly varying **racing corridor made from offset rigid modules and protected connecting seams**, rather than a continuous rotated spline with loop-the-loops or real branching routes. Distinct branching shortcuts will require a separate topology and camera pass.

## v1.16 RC — True fork-and-rejoin routes

Three courses now include a **second, physically collidable road** outside the main track. At the first fork, a 4 m opening in the outer safety barrier lets a player steer onto an independent raised bridge; the second opening rejoins the original track before the later hazards. Woodland Workshop and Ember Forge branch to the right, Glacier Pass to the left.

The detached section has separate collision floors and two outer guard rails. Its deck and guard artwork use **two GPU MultiMesh draw batches** rather than a mesh per collider. Theme-specific floor materials include slippery glacier surfaces, while a glowing directional sign marks the optional fork. The bridge avoids some of the main track's obstacle field and grants a **single physics-based dash** on reaching its middle; it does not teleport the marble or fabricate time progress. The reward is an environmental shortcut bonus, not a collectible: rare pickups are still limited to real human players.

AI, physics recovery, and multiplayer stay authoritative: marbles near the detour are recovered relative to the bypass instead of being pushed across the old main-road rail; network clients cannot grant themselves the dash. Only admitted human online racers receive the accompanying sound and HUD notification.

Automated `tests/shortcut_routes.gd` checks the two actual portals, physical deck collider and ray contact, guard count, safe main route, client-side anti-cheat check, server-granted reward and one-use reset. Existing multi-round online tests, long physical races, three-track finish tests, and the Android APK export remain mandatory.

**Remaining scope:** This is a genuine optional branching lane, not yet a wholesale replacement of all course topology by an authored spline network with banked hairpins, multi-level crossings or shortcuts in every sector. We should confirm the real-device touch steering and sightline at both forks before public release.


## v1.17 RC — Branch readability, banking and precision jumps

v1.17 improves **player decision-making and racing feel** on all three v1.16 physical shortcut lanes while preserving the existing 40 physics-simulated racers:

- **Proactive fork/merge HUD**: a compact amber cue 36 m before the turn-off displays the correct LEFT/RIGHT direction and remaining distance; once on the bypass, a mint-green cue shows distance and direction to merge. The label is hidden when no action is needed, preserving visibility on small Android screens.
- **Clear physical signposting**: larger thematic entrance and merger arrows, two overhead glowing guide beams, 15 batched directional chevrons along the optional route, and protected approach edges. All are original Godot geometry, with no extra texture downloads or per-pixel lights.
- **Real banked turns**: small (maximum 0.08 radians, approximately 4.6 degrees) curvature-dependent banking modifies both the rigid collision floor and its rendered mesh. The banking fades at the transitions so marbles do not catch a sudden angle at the fork or rejoin.
- **One optional jump per shortcut**: a low solid launch ramp at a course-specific position, with a short, one-time physical upward impulse for a marble that has legitimately entered the alternate route. Marble momentum, gravity and collisions remain real; no scripted teleport or fake flight.
- **Earned and balanced acceleration**: the previous arbitrary midpoint reward is replaced with an entry-validated, single-use impulse of 4.25 mass-scaled units, reduced from 5.4. The detour is longer than the direct spine, so success still depends on driving well rather than an automatic win. Jump and finish-line bonuses cannot be collected by repeatedly standing in a trigger. These terrain bonuses apply to all physically present marbles, unlike the scarce floating items, which remain human-only.
- **Dedicated-server authority**: only the local simulation or dedicated server can apply these physics; a client cannot grant itself an item, a shortcut or a jump. The relevant player receives a reliable shortcut/jump HUD and audio notification using the game's existing licensed/created sound bank.
- **Full-bridge regression**: tests/shortcut_routes.gd now validates banking, ramp collider and slope, route entry anti-cheat, navigation labels, once-per-race rewards and physics ray contact at fourteen points along each elevated branch, as well as the existing three-round multiplayer and Android build checks.

**Known limits**: the new jumps are intentionally low and controllable rather than extreme stunt jumps. Real Android playtesting is still needed to confirm sightlines, steering sensitivity, collision smoothness at bridge transitions and frame pacing before Play Store publication.

## v1.18 RC — Physical AI navigation, safe fork commitment and fair telemetry

This release targets repeatable racing decisions rather than simply adding more scenery:

- **AI route planning**: chosen opponents begin preparing for a real shortcut up to 22 metres before its fork. Steering takes lateral momentum into account. Once the entry opening has been missed, an uncommitted racer abandons the inaccessible outside lane instead of grinding against a closed outer barrier. Bots already admitted to the alternate road continue until the merge.
- **Obstacle lookahead**: on the main course, AI marbles anticipate the real left/right outer shutters and apply a bounded inward correction within nine metres of a hazard. The deterministic calculation uses the existing 12-metre segment geometry without repeated raycasts or mobile allocations.
- **Fresh rivals on rematches**: which bots attempt the outside route varies reproducibly with both track and course variation. All real players, including remote human-controlled slots, remain strictly outside autonomous steering.
- **Truthful shortcut detection**: server/offline logic records a physical bypass entry only after a marble travels beyond the outer safety rail, not when it merely approaches on the main-road shoulder. One-time jump and bonus still require that authenticated physical entry. Multiplayer clients cannot self-award physics effects.
- **Fixed-horizon racing metrics**: new `tests/ai_navigation.gd` runs each biome for 120 seconds of genuine Godot rigidbody simulation **without ending when the human reaches the finish**. It reports eligible AI, actual bypass entries, jumps, bonuses, AI finishers and non-selected entries. It preserves all 40 marbles, real obstacles and collision surfaces. CI runs this at fixed 60Hz physics for efficient, deterministic verification.
- The regular `tests/courses.gd` additionally reports shortcut activity at the moment of the human finish. **These early results are not directly comparable across courses** because the human completes each course at a different time.
- The existing online multiplayer, rematches, three-course obstacle tests, long race diagnostics and arm64 Android APK build remain covered by CI.

Limits: lateral steering remains physics-based and cannot guarantee that every bot successfully enters a narrow shortcut. These changes have not been benchmarked on a physical Android device; improved fair-duration bot results should be assessed against repeatable physics logs rather than assuming they are better.

## v1.19 RC — Camera clarity and physical impact feel

This iteration improves the physical feel of the existing three-course, 40-marble Android racer without adding rendering passes or changing network authority:

- **Predictive chase camera**: looks through upcoming winding turns, widens its field of view subtly at speed and during boost, and lifts slightly when a real edge shutter is imminent. Alternate elevated and overhead views remain available. The camera tracks the human player's real physics only; AI racers cannot control it.
- **Frame-rate-independent follow**: exponential damping behaves consistently at 30/60 FPS; focus and position smooth separately to reduce abrupt lateral snaps during dense marble collisions. Speed-dependent FOV is clamped to 63–78 degrees for readability rather than exaggerated distortion.
- **Controlled collision shake**: distinguish actual bumper, moving gate, marble-to-marble and downward landing events from routine fast rolling on floor planks. Camera impulses have a bounded amplitude, a short cooldown, and rapid decay. Physics impulses remain untouched.
- **Weighted spatial Foley**: use relative contact velocity for marble-to-marble collisions, prioritize sharp metal/bumper/glass impacts, filter insignificant plank contact events, vary samples/pitch deterministically, and proportionally duck music. Android vibration only occurs on meaningful contacts. Existing locally bundled licensed sounds remain the entire audio source.
- **Anticipatory hazard HUD**: the existing outer-shutter banner shows estimated seconds to impact alongside distance and highlights imminent hazards. The estimate derives from actual forward speed, with guardrails for near-zero speed.
- **Light mobile footprint**: the shared `scripts/race_feedback.gd` contains constant-time computations. There are no added raycasts, geometry objects, expensive effects or per-marble audio nodes. Sound and rendering continue to respect the player's settings.
- **Regression**: `tests/race_feedback.gd` checks frame-rate invariance, all three camera views, bounded camera movement, filtering horizontal floor rolling, relative collision severity, landing feedback, realistic Foley, and hazard ETA. Existing course-finish, human-only pickup, dedicated server, network, long race and Android build tests still run.

Android build: `1.19.0-rc`, code 33. This is a **debug RC**, not a Play Store production AAB. Although automated scene and physics tests pass in CI, live handset steering, actual frame pacing and sensory comfort require a real-device trial.

## v1.20 RC — Reactive course hazards and rewarded close passes

This update introduces three **physically collidable, timed challenges on each track**, at safe module junctions instead of adding more permanent blockers into already crowded slaloms. Their position changes with the track variant, producing fresh racing decisions across rematches while preserving the 40-marble starting grid and the full-width central escape lane.

- **Woodland Workshop:** three side-lane sweeping arms slowly oscillate across a small, bounded lateral range. They create passing windows without closing the road.
- **Glacier Pass:** faster shifting icy shutters with wider lateral motion change where the safe line lies over time.
- **Ember Forge:** three timed pistons rise smoothly from under the real race surface and retract again. A glowing ring communicates the active/charging phase. Their collision bodies move along with the visual, not as fake shader effects.
- Each timed obstacle has a small **glowing ground halo** and a readable themed marker. The existing in-race obstacle warning announces the direction and distance, with estimated time-to-impact. Forge markers distinguish active from preparing hazards.
- **Clean-pass bonus**: marbles passing close alongside an active timed obstacle earn one modest physical speed impulse per obstacle. The server verifies direction, lateral clearance and spatial proximity. AI and human racers have the same physics rules; these are environmental skills, **not rare items**. The four instant-use pickups remain exclusively for real human players.
- **Human feedback:** earned near misses produce compact HUD text and a distinct two-tone cue from the existing licensed audio assets; server-authoritative online rewards send the alert only to the authenticated human who earned it.
- **Performance and stability:** the director adds nine small animated pieces across all three tracks, three per active course, and checks at most three by 40 racers per physics frame. There are no dynamic shadows, particle storms, navigation meshes, network replication of individual hazard transforms or new external dependencies. Only the server or offline simulation awards physics.
- **Automated test:** `tests/race_director.gd` verifies actual animated collision bodies, different biome timing, forge retract/extend motion, warnings, clean-pass proximity and one-time rewards, and client authority. The usual real-server integration, 120-second three-biome race, championship and arm64 Android APK export still run.

This is an Android **debug release candidate**. Device-based verification remains necessary for collision feel, touch accuracy and performance before any public production AAB.

## v1.21 RC — Nine permanent mastery contracts and earned marble finishes

This Android update adds a meaningful skill collection to the replayable three-biome championship:

- **Three mastery challenges on every track** (nine permanent stamps): finish an actual solo race, earn at least one physical clean pass at a timed obstacle during a completed race, and successfully use that course's physical shortcut during a completed race. Stamps accumulate across separate races: all three are not required in one run.
- **No artificial award path:** only the trusted offline race-finalization path reads real race director and shortcut evidence and writes mastery. Incomplete races, repeated awards and online client/server rounds cannot alter solo mastery.
- **Five collectible cosmetic glass marbles:** Copper is the original starting style; Azure, Solar, Amethyst and Prism unlock at **2, 4, 6 and 9** total earned mastery stamps respectively. They change procedural shader color, streaks, player marker and speed-dust tint but preserve mass, radius, friction, perks and collisions. The style selection persists across app restarts.
- **Visible progression:** the circuit selection menu shows the number of stamps and styles; each track button carries M#/3. The perk screen displays the three goals and their earned checks, plus a single tap-to-cycle style control. Solo results show newly completed goals and cosmetics.
- **Preserved older saves:** the existing marble_career.cfg is extended with a mastery section. Missing fields leave historical stars, sectors, ranks and unlocks intact. Invalid and locked cosmetic selections are corrected on load.
- **Small-screen result presentation:** detailed records, new goals, rankings and style unlocks scroll inside the race report; replay, next course and main menu buttons remain visible.
- **Multiplayer stays fair:** earned physical close-pass speed boosts still work online when adjudicated by the server, but the online display does not fabricate offline mastery or remote-only skill totals.
- **Regression coverage:** tests/mastery_rewards.gd validates old-save migration, all nine achievements and five colors, persistence, no repeated rewards, real world triggers, strict offline-only updates and unchanged physics. tests/visual_polish.gd checks scrollable results.

Android debug release candidate **1.21.0-rc**, version code 35. Device-based performance and screen usability must still be verified; this is not a production-signed Play Store AAB.

## v1.22 RC — Rival League long-term goals

After collecting the nine finite mastery stamps, every genuine **finished solo race** also awards reputation toward a five-tier career license: **ROOKIE → CHALLENGER (120) → CONTENDER (320) → ELITE (700) → LEGEND (1,300)**. Race position contributes a predictable score, with small bounded bonuses for physically validated clean passes (at most three) and the genuine optional shortcut. A difficult 1st-place run that also makes all three clean passes and earns the shortcut bonus is worth 63 reputation; ordinary finishes still make progress. Losses and timeouts earn no reputation.

The license, lifetime solo race totals, clean passes and shortcut counts persist in the existing career ConfigFile; old saved progress remains compatible. The menu and perk selection expose the next milestone, while the result panel shows exact earned reputation and rank promotions. The local player's floating tag displays an earned license name as a visual reward. The license never boosts race stats, unlocks paid mechanics, or affects multiplayer. All points are awarded exactly once from the game's trusted offline end-of-race path, and tests/league_progress.gd verifies promotions, data persistence, legacy migration, replay results, invalid ranks and online exclusion.

The existing five shader-based marble styles and physical mastery contracts remain unchanged.

## v1.22 RC — Signature scenery and lightweight atmosphere

The three courses now include physically separate **signature landscape landmarks**, aligned to the winding world centerline and never blocking any racing lane or shortcut. Woodland features timber windmill rotors, Glacier presents angular crystal spires and ice branches, while Ember Forge has dark industrial chimneys with glowing hot collars. Six paired roadside installations per environment include smaller themed signs (only on balanced/ultra quality).

Each world uses **three additional GPU MultiMesh batches**: 12 main monuments, 24–36 thematic details and 72 tiny animated ambient motes. A single GLSL spatial shader animates firefly/snow/ember drift on the GPU using engine TIME and instance IDs, with no per-frame CPU work, network snapshots, colliders, new textures or audio dependencies. On the economy graphics preset, the hero silhouettes remain while secondary geometry, signs and all animated motes are disabled. Graphics settings are applied both at world creation and when toggled at runtime.

Automated tests/biome_signature.gd checks all three specific landmark types, counts, batch/shader material, off-track safety, visual-quality gating, rematches and the existing 40-marble grid. These are rendering improvements; device frame pacing and visibility still require confirmation on the target Android handset.

## v1.23 RC — Animated biome landmarks

All three circuits now have their own low-cost animated off-track signature scenery. Woodland Workshop's windmill blades rotate, Glacier Pass's crystalline branches subtly refract and breathe, and Ember Forge's furnace collars pulse and bob. All motions update at most 20 times per second, use one existing MultiMesh per biome for the animated details, and automatically stop in ECONOMY graphics mode. Gameplay collisions, shortcuts, rare item positions, the 40-marble physics and multiplayer authority remain unchanged. Headless biome regression checks landmark bounds, animated clocks and low-end fallback. Android debug RC version 1.23.0-rc (code 37).

## v1.24 RC — Real overtakes, controlled speed effects and photo finishes

This iteration focuses on immediate race feel for the local Android player, without adding physics work to each of the 40 marbles.

- **Real physical passing:** the local player receives a restrained close-overtake cue only after crossing from *behind* a nearby opponent to *ahead* of them along the live downhill axis. Lateral/elevation limits and maximum physical movement checks filter different-lane flybys, recovery teleports, reversing and disconnected snapshots. A unique opponent is counted once per run; cues are rate limited to avoid noisy traffic piles.
- **Final straight and close finishes:** a one-time reminder highlights the final approach from around 27 metres before the finish. A physically finished human gets a photo-finish callout if another marble crossed the stripe within 0.48 seconds, or is still within 1.8 metres of it. Ordinary finishes and podium finishes are separately labeled.
- **Audio:** very quiet extra chimes reuse the bundled royalty-free SFX; the original boost audio and finish fanfare stay dominant. No external downloads or copyrighted music integrations.
- **Mobile speed cues:** four thin noninteractive screen streaks increase gently with the user's measured forward speed or turbo activation, never exceed 20% opacity, and disappear entirely in ECONOMY graphics mode. Touch-steering and boost input regions stay clickable.
- **Competition replay:** the solo results list adds the number of unique physical opponents passed during that run. It is deliberately *presentation only* and not an authoritative source for career stamps, currencies, online results or matchmaking.
- **Performance:** pass detection samples at 10 Hz and only considers the local player against 39 other marbles; there are no extra collision bodies, nav meshes, raycasts, particles or network packets. Reset on every race prevents stale pass events after rematches.
- **Regression:** a new `tests/race_moments.gd` validates legitimate and fake overtakes, teleports, duplicates, final straight, real photo finishes, four touch-safe streaks and the final results display. Existing Android export, visual tests and end-to-end WebSocket integration remain required.

Android debug candidate **1.24.0-rc**, version code 38, before any device-specific comfort/performance signoff.

## v1.25 RC — Android progress transfer and pinned update signing

**User data first:** The Android main menu offers a native **SAVE / RESTORE** dialog. The **COPY MY CAREER CODE** action exports the real saved ConfigFile as a portable, versioned, SHA-256-checked code that can be pasted into Notes or another app. **CHECK CODE** validates format and career counters and shows a preview; **CONFIRM REPLACE MY CAREER** performs a two-phase file replacement, preserves one local rollback copy (with an in-app UNDO PREVIOUS IMPORT preview), reloads progression and refreshes course locks. The user must paste the code *outside* the game before uninstalling. The code includes medals, finishers, time records, mastery stamps, styles and solo league reputation. Local ghost recordings and preferences are **not** included. No cloud connection or Android file permission is used.

**Safe build identities:** Every GitHub Actions debug APK is accompanied by `debug-build-identity.txt` containing version, package name and actual certificate SHA-256. Debug certs can change across ephemeral GitHub runners: **never assume two debug APKs can update each other in place**. A separate `marble-race-android-stable-signed` artifact is produced only when the repository owner supplies the original keystore and three secrets plus a pinned public certificate SHA-256 variable. `ci/sign_android_release.sh` checks the certificate before signing and verifies the exported APK afterward; a changed certificate or incomplete config causes failure, not a dangerous replacement. The private key is never committed or uploaded.

Full phone-only backup instructions, keystore requirements, GitHub secret names and APK compatibility precautions are in **[docs/ANDROID_UPDATES.md](docs/ANDROID_UPDATES.md)**. Existing play installations signed by other keys cannot necessarily be updated from either channel. Google Play production AAB signing is separate and not claimed ready here.

New headless `tests/career_transfer.gd` and a CI safety-policy regression verify career data round trips, corruption rejection, rollback, Android dialog confirmation, missing-key fallback, and rejection of incomplete release credentials. Version `1.25.0-rc` (code 39).

## v1.26 RC — Verify saved progress before replacement

Career restoration now verifies that the incoming temporary file has been written correctly **before** touching the existing save. It refuses to overwrite a current career that is unreadable, oversized, invalid UTF-8 or inconsistent with the career schema, rather than silently destroying it. When a current save exists, a byte-identical rollback copy is written, flushed, checked and moved into place **before** the imported save replaces the original. Any failed preparation leaves the original live file intact. A new headless regression deliberately corrupts an existing save, verifies that the import is refused, and checks that the previous rollback remains usable.

This hardens the existing **SAVE / RESTORE** feature introduced in 1.25. It does not change the Android signing limitation: existing installations with different signing certificates still cannot update in place, and no stable signing key is stored in this repository. Android debug version **1.26.0-rc** (code 40).

## v1.27 RC — AI shortcut reliability and verified Android release signing

Two previously under-verified systems now have real, repeatable evidence:

**Shortcut racecraft on all three tracks.** The AI specialists now aim at the physical shortcut's open portal earlier instead of trying to cross the solid guard late. Their original anti-stuck mechanism is relaxed only inside that actual entry portal; all closed barriers remain collidable, normal bots retain regular recovery and the human player's steering is unaffected. Glacier Pass additionally uses anticipatory lateral steering suited to its slippery approach. The 120-second headless simulation confirms these physical entries and actual jump/boost rewards by world, comparing the same 6 specialists on each track:

| World | Previous physical route entries | Current verified entries | AI finishers / 39 |
| --- | ---: | ---: | ---: |
| Woodland Workshop | 1 / 6 | 4 / 6 | 37 |
| Glacier Pass | 0 / 6 | 5 / 6 | 36 |
| Ember Forge | 1 / 6 | 3 / 6 | 34 |

No normal AI takes a shortcut accidentally. The regression now requires at least one genuine entrant, ramp launch and route reward on **each** world plus at least 30/39 physically finished bots, so future changes cannot quietly return Glacier's success rate to zero. The real route, server-side reward checks and AI lane selection remain unchanged for online fairness.

**Fully exercised signing pipeline.** Android CI previously fetched only its debug export template, so the optional pinned-signed release path was not actually proven. GitHub Actions now downloads **both** Android templates and runs a real signed `--export-release` APK using a one-time key created in runner temporary storage. That test first verifies a wrong pinned SHA-256 is rejected before compilation, then exports with the correct fingerprint and checks the actual APK signature, version and Android package. The disposable signing key and test APK are deleted; only regular debug artifacts or properly configured personal stable-signed artifacts are uploaded. The user still needs to provide their **own permanent keystore** through the GitHub Actions secrets and pinned public fingerprint for future update-safe production builds. A CI-only test certificate does not make the distributed debug APK update-safe.

Android candidate **1.27.0-rc**, version code 41. As always, real-phone collision feel, touch latency and performance remain a separate signoff from automated checks.

## v1.28 RC — Live 40-marble race pack radar

The Android racing HUD now shows a compact live position strip immediately below the existing course progress bar. The local marble is highlighted; all 39 AI rivals are shown as tiny dots, and finished rivals use a distinct finish color. Positions are calculated from actual downhill world coordinates, not predicted leaderboard ranks. This lets the player anticipate crowded final straights, overtakes and gaps without obscuring the course. The radar has no touch interception, no new textures or 3D meshes, and samples at only 10 Hz with a bounded 40-dot draw. It is still visible in ECONOMY mode because it provides gameplay information rather than decoration. The radar clears automatically before each rematch. New regression checks 40 real racers, accurate position, sampling rate, touch safety, economy compatibility and round reset. Android debug candidate **1.28.0-rc**, version code 42.

## v1.29 RC — Real course briefings and phone-proof pre-race controls

The pre-race perk selection page now includes a **true schematic of the track the player is about to race**, not a stock or procedural fake preview. Its centerline is sampled from the same `TrackPath.center_at()` function as the 3D rigid-body road. The **real physical shortcut branch** is projected using `ShortcutRoute.point_at()`. The three **moving obstacle beacons** use the genuine `RaceDirector.EVENT_Z` and upcoming rematch variation to display which side of the road each hazard occupies. The map clearly labels its shortcuts and hazards and shows **LAYOUT 1/3, 2/3 or 3/3** before starting. Workshop, Glacier and Forge use distinct schematic palettes.

**Mobile layout fix:** the pre-race page keeps **START RACE** and **BACK** in a fixed footer outside the independent scrolling area. Players can swipe the route preview, three mastery goals, league rank, all six selectable perks, perk details and earned marble styles without losing access to the launch button. The map's `mouse_filter = IGNORE` ensures it never intercepts Android scrolling or touch input. Perk buttons remain tall, native Godot touch controls. The intro/briefing and physical routes are lightweight 2D CanvasItem drawing, not another GPU camera or physics simulation.

**Quality gates:** `tests/course_briefing.gd` covers all **three biomes × all three race variations**, asserts projected shortcut points match the real route, verifies the hazard sides match the built active colliders, tests layout labeling and selectable perks, and checks the start and back actions are outside the scrolling content and inside the dialog. Existing 40-racer online fairness, career saves and rendering are unchanged.

Android debug candidate **1.29.0-rc** (version code **43**); signing compatibility cautions from `docs/ANDROID_UPDATES.md` still apply.

## v1.30 RC — Chase and defend real nearby rivals

The local race HUD now gives a brief, readable **CHASE** or **DEFEND** cue naming the physically closest rival within 12 metres and showing the real longitudinal gap. The underlying 10 Hz race-direction sample rejects rivals in distant side lanes or elevated bridges; after a true pass, CHASE changes to DEFEND. This is a presentation-only cue, with no AI advantages, collision changes, new GPU shaders, 3D meshes or network authority. The noninteractive label is hidden during online play and whenever there is no nearby opponent. The existing race-moments integration regression now verifies nearest-rival selection, actual gap, pass reversal, elevation filtering and touch safety. Android candidate **1.30.0-rc** (version code **44**).

## v1.31 RC — Traffic-aware physics AI and meaningful overtaking

The **39 rival marbles now react to nearby traffic**, instead of blindly chasing a slowly oscillating lane. Three seeded driving attitudes (defensive, balanced and opportunistic) change by racer, course and layout. When an AI is actually closing on a slower rival within 8 metres, it checks **two physically possible passing corridors**, penalizes lanes already occupied by another marble, and smoothly steers toward the safer opening. Faster leaders, distant marbles, elevated bridges, finishers and eliminated racers are ignored. Steering remains real low-powered lateral rigid-body force: **no speed cheats, teleportation or fake finishes**.

- Each autonomous rival checks surrounding marbles only about **2–3 times per second**, staggered by racer ID; the sampled target is blended between checks.
- Passing paths are clamped within a ±3.15 metre safe inner racing margin, with existing side-baffle protection and physical collision resolution left untouched.
- Real shortcut specialists retain absolute priority at the fork, including Glacier's carefully validated narrow entry path. Both solo AI and the online authoritative server use the same rules, while **local and network-controlled humans never use AI traffic steering**.
- A new tests/ai_traffic.gd regression checks deterministic decisions, obstructed passing lanes, height separation, distant/faster leaders, rail constraints, player authority, caching, replay resets and no movement cheats. The full 120-second physical AI simulation and live WebSocket end-to-end test remain mandatory before Android packaging.

Android debug candidate **1.31.0-rc** (version code **45**), pending complete CI and phone verification.

## v1.35 RC — Real 3D relief and differentiated racing lines

The **physical raceway**, not merely the scenery, now rises and falls with an individual smooth, continuous vertical profile for Woodland Workshop, Glacier Pass and Ember Forge. The three biomes retain the same 40 real rigid-body marbles and their authoritative race rules, but now have **distinct racing curvature and surface grade**. Forge features the strongest relief, Glacier a medium sequence of crests and dips, and Woodland gentler rolling ground. All contours fade to the original start and finish heights to preserve safe joins.

- `scripts/track_path.gd` provides the shared, deterministic vertical height and derivative for all biomes alongside the existing centerline.
- All **180 physical wooden planks**, real guardrails and their GPU MultiMesh rendering adopt the exact same local grade and altitude. Adjacent bend seams remain covered by physical connecting floors and rails.
- The separate physically collidable shortcut decks, optional takeoff ramps, slippery Glacier slabs, terrain speed zones, forge hazards, decorative landscape, engraved road markings, flags, golden trim and 40 ground shadows align with the same height profile.
- The playable centerline is more distinctive in the three worlds, while existing portal widths, marble steering authority, collision geometry and finish positions are preserved. No artificial position adjustment, bot teleportation or win reward is introduced.
- The prerace Android schematic now includes a **real elevation-profile graph**, computed directly from the same terrain geometry, inside its scrollable area. START and BACK remain pinned outside the scroller.

New headless `tests/terrain_relief.gd` checks finite, safe grades, substantial profile differences, collider and MultiMesh parity, intact shortcuts, raycast contact with physical floor and all 40 racers. The existing full physical navigation, 3-biome shortcut, replay, online networking and Android signing gates remain mandatory. Continuous simulation and real-device visual/thermal QA are still required before a production claim. Debug candidate **1.35.0-rc**, Android version code **49**.

## v1.39 RC — Predictive competitors and truthful live hazard warnings

- **Anticipatory racing AI:** the ordinary autonomous opponents estimate the *future physical position* of a timed obstacle from their measured forward velocity and the obstacle's deterministic phase. When the current driving line would intersect an active arm, shutter or Forge piston, the planner selects a bounded, interior escape line and steers using genuine rigid-body forces. The specialized shortcut entrants are excluded from this steering override. Human and network-controlled racers are never assigned bot steering.
- **No false Forge dangers:** the planner correctly leaves a route alone when the piston will have retracted by the time a marble reaches it, regardless of whether it is up now.
- **Dedicated mobile telegraph:** a separate, small, noninteractive warning line announces actual kinetic hazards even when the existing proximity notice is showing an edge barrier. Forge displays **EST. BLOCKED** or **EST. OPEN** according to the expected arrival phase, clearly identifying it as an estimate dependent on current speed.
- **Context-aware warning sound:** a brief existing original tone changes pitch by biome; it plays at most once per dangerous gate each race, never for a predicted-clear Forge approach, without downloading audio or spawning new per-marble players.
- **Deterministic Android regression:** `tests/ai_hazard_prediction.gd` and `tests/timed_gate_hud.gd` inspect all three environments and three layouts, measured physics steering, proper current-versus-future piston timing, warning silence on clear passages, deduplication, manual control authority and touch-safe placement. They run in GitHub Actions alongside the full 120-second physics race, networking and Android export gates.

**Android candidate:** `1.39.0-rc`, `versionCode 53`. The generated debug APK is suitable for testing, not a guaranteed in-place update over differently signed APKs and not a Play Store signed AAB. Back up the career code before reinstalling if signatures differ; see [Android updates and signing](docs/ANDROID_UPDATES.md).
