# Marble Race: competitive race pass

> **Format actuel :** les nouveaux duels utilisent MR2. Voir [règles de compatibilité des duels et entraînement MR1](P1_DUELS_FR.md). Les notes MR1 ci-dessous décrivent les lots précédents.

Source baseline: `ce38b87f` on `main`. This candidate consolidates PRs #111 (traffic), #112 (layout goals) and #113 (results). No Play rollout, billing change, save migration or signing-key change is part of this candidate.

## Android packaging

The APK and AAB no longer carry documentation screenshots or development scripts. Both include the checked-in default online address and bundled asset notices; the generated Play configuration is included only in the AAB. CI verifies the exported archive rather than inferring inclusion from source files. This is a package check, not a production server or purchase test. The Play bundle is checked in Godot’s install-time asset pack, separately from the APK layout.

## Player flow

- **Online setup:** an invalid address or a server that does not admit the player no longer replaces their remembered server. **Default** restores the bundled address without connecting, moving a private invite, or changing other settings.

- **First race** starts Woodworks from the main menu in one tap, using Grip Tape by default. **Setup** still opens the layout map and all six perks. The selected circuit, layout and perk remain visible before launch. Woodworks teaches steering, boost and the first gap in context, with an actionable hint on the first unsuccessful result. Approaching that gap takes precedence over the boost prompt; urgent physical warnings still take priority. The result footer offers the next target for the same layout, while **Next layout** remains optional.
- **Progress and duel safety:** editing a backup code revokes its preview and confirmation. The clipboard is verified before claiming a backup was copied; import and rollback still require an explicit confirmation. Forgetting the saved friend duel and its best time now requires a separate destructive action.
- **Start towers:** the six lights use wider high-contrast faces and darker inactive bezels, with the same timing and single shared draw batch.

- **Race preparation:** the real circuit map, shortcut side and one driving tip now appear above the perk scroller. The six perks keep their race IDs in French and English. Start and Back stay fixed; style and mastery are still available further down.

- Bots reject rail-clipped and occupied passes and wait when both corridors are closed. They resume on the next usable sampled lane; no teleport, rank injection or rubber-band boost is introduced.
- **Share time** after a full solo finish opens a preview with **Copy invite** and, on Android, the system share sheet. Neither sends anything automatically. A friend opens **Duel code** from the main menu, pastes the full invite or the bare `MR1-` code, checks the layout, perk and target time, then races. It opens a temporary exhibition even on a locked circuit, without unlocking it or recording career, personal ghosts, sector PBs, stars or rewards. Returning restores the previous circuit. Individual physics and touch inputs need not replay identically across devices.
- The existing Woodworks bridge batch uses ivory precision lines distinct from the copper rail, Glacier marks lead from ochre to pale gold toward dry grip, and Forge vents transition from cool steel to amber to active orange. No new mesh instances, lights, screen effects or collision shapes.
- The target stays visible while racing. The last accepted duel and its personal best have their own tiny local save. Opening **Duel code** preloads it; **Forget** clears only that slot, and accepting a different challenge replaces it. Results flag the sector with the biggest loss against the friend’s sector time, not the biggest cumulative deficit. The invite includes the circuit, layout and time; its code includes the selected perk and four increasing millisecond timestamps. Only one valid code may be pasted at a time. A checksum catches typical mistypes; the code is neither a verified record nor a leaderboard entry. Winning means strictly faster at the precision shown. Ties and incomplete runs are not wins. Bump the prefix when layout, start timing or competitive physics becomes incompatible. An actual trajectory remains private; only checkpoint and finish times are sent.

- **Race recap** keeps the result, reward and one useful next step visible without scrolling. Solo pilots can open the sector map directly, or expand the full split, ranking and mastery report; race actions stay visible. A duel instead shows the exact target and the biggest segment loss, never career stats. Online defaults to the authoritative ranking.

- **Three material identities:** walnut workshop panelling, frost glazing with a mineral road tile, and vented forge panels with brushed steel underfoot. Existing wall meshes share one opaque material per biome. Each new packed 256 px road tile replaces the old timber albedo sample on that biome and supplies relief from the same lookup in higher settings. Mipmaps filter fine details at distance. No geometry, lights, collision shapes or race rules were added or changed.

- **Showroom props and hero marble:** the old shelf blocks and floating bulbs are replaced by relief insignias (gear, snowflake, anvil) and rail-spanning lamp housings. The three reusable meshes per biome keep the same count of opaque prop instances and add no lights or colliders. High camera angles hide the cross-track fixtures before they can obscure the race. The player's glass uses a shaped studio highlight and a slightly softer specular response; rival shading, mesh detail, skins and collision are unchanged.

- **Distinct track silhouettes:** sculpted embankments, tiered pines, split ice and basalt replace the roadside primitives; the nearby miniatures match the same color language at longer range. Landmark roofs, ice crowns and furnace pipes sit in their original landmark batches. A color-matched ceiling finish uses the same roof mesh and keeps the overhead cutaway. Layouts, race geometry, lights and collision masks are untouched.

- **Race-facing art:** shaped mechanical posts replace the generic pegs, with ordinary pegs moved to the existing instance batches. The opening still fits its original mesh budget. Each shortcut bridge has its own deck grain and recessed guard finish, leaving precision cues and physics untouched. Taller side pylons frame the same finish stripe, with a matching scenic panel beyond the last platform. The finish remains open down the middle.

- **Finish vistas:** a timber roof and workshop glazing, a split-glacier cavity, and forged exhaust banks distinguish the three back walls. The same opaque wall and local 3D crest stay beyond the timing plane; no geometry, texture, light, collision, or draw submission is added. In Godot 4.5.1 Compatibility, nine matched software-rendered samples (approach, crossing and Economy per circuit) submitted the same draws and primitives; the wall edit alone was pixel-identical in Economy. This is not a GPU-time or Redmi measurement.
- **Finish language and duel feedback:** French signs fit the existing plaques, and the final-straight cue, race podium, and photo-finish recap are localized. In MR1, passing first among bots does not trigger a victory or photo finish. Only a strictly better valid time plays the win fanfare; a tie, slower time, missed checkpoint or DNF does not.
- **Glacier handling:** the speed stays separate from a localized readout for ice, observed drift, contact and recovered grip. Near-marble skid marks show motion without reusing the arrows that recommend a lane. The cues remain visible in Economy.

- **Pause dashboard:** current position, elapsed time, turbo and course progress sit above a track-specific hint. Resume is the dominant action; replay and exit remain separate on compact landscape, in French and English. A moving hazard does not claim that a particular lane will be safe after resuming.

- **Interrupted controls:** a focus-only overlay releases held steering and turbo without pausing or leaving a room. Returning requires a fresh touch. A real background pause retains the existing pause/disconnect rules. The existing lifecycle check exercises both mirrored layouts independently of preferences left by earlier CI steps. The emulator upgrade run also drives Android HOME from an active solo race with both controls held, restores the activity, verifies the paused clock and taps the real Resume button.

- **Motion and surface cues:** real turbo now gets a tight bright wake and short amber perimeter streaks; cold grip loss trails a lower, wider crystal spray. Existing impact particles change silhouette for glass or ice, without duplicating emitters. Accelerator plates, ice treatment and Forge vent art differentiate the original physics zones. Economy uses the old zone surfaces and hides the new speed and particle effects. Collision, boost force, timing and hazard warnings are unchanged.

- **Mechanical hardware and pickups:** machined rotor caps, bracing, warning inlays and weighted hammer pivots are integrated into the existing obstacle art. The six pickup effects use faceted jewel medallions with high-contrast glyphs, staying within the original single-surface mesh budget. The main branch's premium marble, speed-responsive wake and landing effects are reconciled with the draft art, with no change to physical obstacle motion or item pickup rules.

- **Light and depth:** per-biome key and bounce colors, existing pendants that dim before being culled, and an anchored contact shadow that softens in the air. Twelve sculpted trestle assemblies replace 24 standalone support boxes with one shadow-free instance batch. Road batch count, collisions and race rules are unchanged. Economy has no active pendant lights or dynamic contact shadows.

- **Showroom-to-grid presentation:** circuit-specific menu identities keep one-tap race, setup and duel access native. A composed right-hand camera frames the actual starting grid, with subtle menu-only movement outside Economy. Woodworks clock faces, Glacier ice fins and Forge exhaust housings share the original start-gate surfaces, preserving all six signal lenses, countdown timing and open approach.

- **Visual race milestones:** wider, zone-specific approach paint frames the same computed passages and sweep envelopes in the existing opening mesh. A verified solo finish reveals two soft checkered ribbons on the existing end wall outside Economy; no AI finish, failed run, or retry can inherit it. The recap uses a distinct place badge and color hierarchy for podium, DNF and friend duels without moving the fixed replay actions.

- **Landmark close-ups:** the opening pair in each biome uses an original Blender monument: a timber mill, a split glacier geode and a cast-metal furnace. Balanced and Ultra substitute those two instances at their existing locations, using one opaque batch and no lights, shadows, or colliders. Economy draws all twelve original cores and retains the original rendering budget. The mill rotor, ice spurs and furnace collars still animate from the existing runtime anchors.

- **Inlaid timing strips:** three Blender strip designs mark the exact existing timing planes, with brass marquetry, pale crystal diamonds and engraved foundry steel. Only a genuine local sector crossing starts a short outward sweep; skipped sectors, out-of-bounds passes and duplicate crossings do not light it. One visible strip batch, no lights or colliders, and the original stripe remains in Economy.

- **Banked turn materials:** Cycles-baked oak marquetry, layered ice and cast steel replace the generic finish for all four rideable banked turns per layout. Each packed color-plus-height atlas uses one texture read on the existing bank batch; only Ultra adds normal relief. A single edge sweep mirrors the existing verified apex cue. Economy draws the original material, and the physics surfaces, friction, contact checks and racing line are unchanged.

- **Sculpted finish shields:** original Blender reliefs replace the flat center badges in Balanced and Ultra: brass stopwatch, ice crystal and cast anvil. The wall and finish-line wings retain their exact positions. The sculpture gains a soft highlight from the same authoritative local arrival that reveals the finish ribbons; AI crossings, falls and retries do not inherit it. Economy retains the original wall and badge.

- **Pendant light depth:** three baked Blender Cycles scattering masks add warm workshop shafts, soft glacial beams and split Forge lighting above the road. Eight camera-facing cards share one batched draw; opaque objects occlude them, they fade before the camera reaches them, and they cut away with the roof fixtures. Economy draws none. No added lights, shadow pass, depth read, or gameplay geometry.

- **Player glass inclusions:** the five earned race finishes keep their original silhouettes and colors, with new Blender Cycles internal mineral bands, foil and small air bubbles seen through a view-dependent glass ray. The detail rolls with the sphere and softens at distance. One packed mipmapped lookup on the live offline player in Balanced and Ultra; no second shell, changed collider, rival sampling, or paid-skin/garage redesign.

- **Race instrumentation:** the live timer, position and speed share one formatted chassis, leaving the central road clear. Three original circuit badges and palette-matched progress rails use the real timing planes as ticks; hazards keep their existing priority and color. The steering widget and turbo gauge have clearer active feedback in Balanced and Ultra, with charge as the primary number. Handedness, touch zones, deadzone, boost events and Economy touch art are unchanged.

- **Track hardware:** original Blender plates replace the five accelerator, ice, and vent bodies per circuit in higher quality. Existing route arrows, Glacier collision and Forge rim and flame stay. An already accepted solo accelerator sends a short light sweep through its paired rails, and the new grate follows the existing vent's safe, charging and hot clock. No collision, impulse, timings or Economy geometry change.

- **Mid-course landmarks:** Woodworks has an open mill wheel, Glacier a split frozen waterfall, and Forge a suspended casting station. Each sits opposite the elevated bypass, on the real showroom floor. Four nearby decoration layers and neutral distance signs leave a clear window on that side in Balanced and Ultra; the trestles, rails, warnings and physics remain untouched. Only one new opaque landmark draw is visible; Economy keeps the complete original scenery.

- **Mid-course architecture:** a roughly 38 m custom Blender silhouette turns the existing hall into a timber mill, an asymmetrical ice crevasse or a foundry hoist tunnel. The same side walls use continuous scenery or cladding within that span, and repeated relief badges give way to the new architecture. Balanced and Ultra use one opaque, non-shadowing architecture draw with no new lights or collision. The Elevated camera cuts it away; Economy uses the previous wall finish and reliefs.

- **Readable timed gates:** three authored two-surface moving heads replace the same shell and detail on the nine timed obstacles in Balanced and Ultra. The lens repeats the existing obstacle signal; a single deck-aligned footprint tracks the closest gate's current physical position within 27 m. The existing timing, alerts and reward rules still come from the race director; no new light, physical body or playable lane indicator. Economy restores the exact former geometry and signals.

- **Continuous road edges:** three original Cycles-baked satin inlays run along the outside of the existing deck, bringing the bends into view without another piece of geometry. The marks share world coordinates across overlapping course plates and fade at the start, finish and on the bridge side of the fork and merge. One mipmapped lookup only on qualifying outer planks in Balanced/Ultra; no new light, material instance, draw, rider input or change in Economy.

- **Podium result tickets:** an original Cycles-rendered trophy for each circuit appears only for a valid solo top-three result, confirmed against the real timed ranking. The recap separates circuit, podium outcome, earned stars and time, while keeping the existing retry, next circuit, map and details actions. The art is lazy loaded and never shown for a duel, a non-podium finish, a DNF, online standings, diagnostics or Economy.

- **Visual duel invitations:** the existing result share sheet opens a 9:16 preview displaying the exact validated MR1 code, course, layout, perk, target and actual sector durations. The player can explicitly save a 1080 × 1920 PNG to Pictures / Marble Race; copy and native text sharing are unchanged. Only a completed offline result with valid splits can open the card. Saving writes an image, not a result, and never opens a recipient picker. The isolated API 30 upgrade harness writes, reopens and removes its own synthetic MediaStore PNG before proving the existing Android chooser and untouched saves. The portrait carries a high-contrast QR that encodes exactly the same MR1 text locally. It contains no URL; a scanner returns copyable text. The printed token and text invitation remain available.

- **Mobile rendering budget:** the 36 original non-colliding showroom wall pieces now share six depth-local GPU instance batches. The same geometry, opaque paint phase by bay and shadow policy remain in every preset. One asset-quality rule applies to all later passes: compare the real chase view and count 3D submissions at the crowded start, shortcut and merge before claiming a render gain. Road materials also skip the original shoulder-hardware calculations on the eight interior planks; the two edge planks and all actual cues keep their original formulas. See [the reproducible native submission benchmark](VIEWPORT_BENCHMARK.md). A viewport or emulator measurement does not establish phone FPS.

- **Mobile frame diagnosis:** the opt-in report keeps the nominal 30 FPS threshold separate from >50 ms stalls, records peaks and sampling gaps, and flags brief or unreached phases. It identifies observed upper-bridge entry for route-matched reruns. This is diagnostic only; it changes no render preset, timing rule or physics.

## First release-polish tranche

- Android's French locale now carries the direct Woodworks entry, initial
  driving guidance, live driving vocabulary and main replay/share actions.
  English remains the fallback. This does not claim complete localization
  of the lobby, career, settings or course notes.
- Imminent physical hazards have a brighter asymmetric outline for contrast
  without relying only on red. The rival marker, route cues,
  gameplay forecast, sound state and steering remain unchanged.
- The menu's optional calm camera is saved independently of sound and
  vibration. It locks chase zoom, removes camera roll and shake, skips the
  showroom/countdown camera sweeps and the finish dolly, and hides decorative
  screen streaks. It does not mute warnings or modify another camera choice,
  race outcomes, input, physics or replay eligibility.
- Alternating scenic bays give the track more depth without adding meshes,
  draw calls, textures or lights. Dark stretches lower exterior contrast so
  the road and obstacle paint draw the eye. Economy retains the same image
  in the controlled wall comparison. Device frame pacing is still unmeasured.

## Track composition and chase cost

- Forge's last straight now faces a recessed furnace hall instead of a
  printed medallion and louvers. The nested portal is painted in the
  existing backdrop shader behind the real finish posts and existing
  podium relief. No scene nodes, light or draw pass were added.
- Glacier's sculpted ice slabs have a brighter physical exit lip and
  short directional scrapes. The treatment stays on the same slab face;
  it does not draw a new racing lane, change the traction boundary or
  replace the live shutter warning. Economy uses its original surfaces.
- Chase framing reads the exact same rounded distance from the closest
  static or timed hazard without building or evaluating phase data for
  a HUD notice. Full warnings and timing forecasts still use the same
  underlying gate selection and physical state. A controlled comparison
  covered 26,217 distances/limits over nine layouts and 4,320 identical
  camera snapshots, including the transforms and lens values. The timed
  lookup stage is cheaper in the local CPU probe; no Android FPS claim.

## Offline duel acceptance

- The invitation and entry guidance are consistent in French: **Code duel**
  then **Coller**. Use the phone's own QR reader, then paste the raw MR1
  text; the game does not request camera access. The draft can be cleared
  without deleting the last accepted duel or its personal best.
- Copy confirmation polls the asynchronous Android clipboard briefly and
  only reports success after reading back the exact invite on the same
  still-visible result. An unconfirmed write offers manual selection.
- A duel score and personal best require a classified finish and all
  three strictly increasing checkpoint times at comparison precision.
  A missed checkpoint, DNF or tie does not win. A valid time may be
  reshared as a new target. QR, text and physics IDs stay compatible with
  the existing MR1 format and the original checksum. Compare on the same
  game version; MR1 is not a signed record or a cross-version track hash.
- Functional desktop evidence: two independent Godot user directories,
  with the real race/recap used for staged checkpoint and finish crossings.
  A saved full portrait PNG was decoded independently into B; B’s return
  card was decoded into A. Malformed input, a duplicate code, tie, missed
  checkpoint, DNF, faster retry and slower return were checked. Relaunch
  restored B’s exact code and record. Career and solo ghost digests
  remained byte-for-byte unchanged during the duel runs. Android clipboard
  capture is separately asserted by the emulator upgrade job.
- Final device check: use two independent Android installs with separate
  app data, same build and airplane mode. Finish a complete race on A,
  save the PNG via **Image card**, and transfer only the image (for example
  via USB). Use an independent reader to decode the complete gallery
  image. Paste that one code into B, initially on Woodworks with Forge
  locked. Check the course/layout/perk and target, finish/retry, relaunch,
  then return B’s card to A. Inspect the two careers and solo ghosts
  before and after. Keep this gate open until actual Android evidence.

## Internet room recovery

- Joining an online room remembers the current solo circuit and layout.
  Leaving, losing the server, or having admission fail releases steering
  and turbo and restores that solo selection. Online course rotation can
  no longer leave the menu on a circuit the local career has not unlocked.
- A live race still uses its separate snapshot deadline. An admitted
  client in the room or recap now leaves if the server does not respond
  for 20 seconds; normal room messages and latency replies refresh that
  timer. It does not silently rejoin or award an interrupted race.
- The French and English main menu now shows a recovery notice after
  an involuntary exit, with an explicit way back online. A deliberate
  exit needs no warning. Results distinguish waiting for another player
  from an automatic next race; the server controls the actual timing.
- Release verification is against the deployable multiplayer endpoint
  and supported physical phones. A local authoritative WebSocket setup
  isolates the lifecycle and save checks; it is not proof of Internet
  deployment, carrier behavior, or Android background/resume timing.

## Android Back and HUD touch ownership

- System Back pauses the active offline race instead of closing the game.
  A second Back or Resume keeps the same race. In a live online race it
  opens the existing leave confirmation; the server keeps running.
  In setup and overlays, Back returns one step without accepting a restore.
- Camera and Pause do not claim new steering touches in either handed layout.
  It is still possible to drag an already captured steering thumb across
  either button; releases are tracked by finger, not by button location.
- French item forecasts name the effect and route side, and the collection
  message states what happened. Visibility, physics and English names match
  the original behavior; Economy uses the same translated cue.

## First-minute driving guidance

- The first steering prompt names the on-screen joystick, not the track,
  and the next prompt names the Turbo button. Neither assumes a preferred
  hand. The pause dashboard also exposes the existing stable-camera setting
  without leaving or restarting a race; menu and pause use one preference.
- The opening panel in French identifies the actual obstacle layout,
  distance and available gaps. On Woodworks the original painted arrow
  on each collider-derived opening has a broader, outlined tail and
  still stops before the pegs. Both render tiers use the aid. No change
  in physics, materials, surfaces or triangle count.
- An actually occupied entry or urgent danger wins over the driving
  tutorial. The tutorial is not silently marked complete while hidden.
  The first recap gives a single next action: how to try the same
  layout again after a failure, or where to improve a real first finish.
- The turbo control matches the French guidance. If the driver holds an
  emptied trigger until charge returns, the dial says to release and
  press again; it does not automatically spend the recovered charge.
  Repeated labels and charge values reuse bounded font-width measurement.
- Automated functional verification uses the real first-race and retry
  buttons, simulated two-finger gestures and unmodified physics, on two
  separately persisted handedness profiles. Both completed the three
  checkpoints and Woodworks finish. This is not a human beginner
  playtest, a touch-latency measurement or an Android FPS result.
- The [French first-race playtest protocol](PLAYTEST_FIRST_RACE_FR.md) fixes
  the instructions, timing origins, and success criteria for five newcomers.

## Hazard cues with and without sound

- A high-contrast outlined triangle identifies an imminent danger next
  to its existing advice. The symbol does not rely on red, sound, vibration,
  flashing, animation, or new text that can grow the driving panel.
- The existing Forge approach paint distinguishes a blocked piston
  (transverse bars), a moving piston (diagonal hatch) and a retracted one
  (short dashes), even in Economy. It identifies the original footprint,
  not a guaranteed driving line. No new meshes, lights, shadow draws or
  physics contacts were added.
- The four short mono alerts keep distinct rhythms/pitches. A warning
  keeps its slot within the existing ten-voice pool during a cue, while
  music and percussion duck earlier and return smoothly. It cannot be
  interrupted by a burst of ordinary sounds wrapping the pool. Starting
  a new race, returning to the menu or disabling sound stops a stale cue.
- Native grayscale comparison uses a real predicted interception with
  sound/vibration disabled. The digital Godot mix was captured under a
  saturated voice burst; the after cue retained its voice with no clipping
  in that fixture. Band-limited PCM is a proxy, not a physical speaker
  test. Compare on-device at two comfortable volume settings before the
  release is signed off.

## Pack simulation cost

- Rivals now use the same scalar hazard-distance lookup as the chase
  camera before choosing a pass. It preserves the exact distance,
  thresholds, and bot decision cadence without constructing a forecast
  notice or sampling its phase just to reject an overtake.
- Built banking anchors are cached at the original 64-bit precision.
  The apex check knows when all remaining banks are still ahead, samples
  the floor once, and reaches the existing physics ray and reward code
  only for a marble in the same original lane/window. No ray, reward,
  steering protocol, or race timer changes.
- Matched 30-body fixtures compare both local CPU regions over all nine
  layouts. Across alternating runs, median local bank-probe time was
  79.79 → 25.65 μs per sampled 30-body step (P95 142.00 → 60.55 μs).
  Median late-pack hazard clearance lookup was 9.99 → 6.51 μs
  per query (P95 11.21 → 7.50 μs). These are isolated software
  timings, not total frame time or a hardware performance pass.
- Nine ordinary physics runs produced byte-identical sampled positions,
  velocities, and finish flags/times before and after the CPU changes.
  Positive bank rewards and full final packs passed separately.
- The existing shadow-free road batches submit only their visible prefix
  once all omitted sections are conservatively behind the chase camera.
  They keep their draw count and full geometry in alternate cameras,
  menus and results. The starting grid remains unchanged. The road-only
  native A/B kept every pixel identical for the cull across 15 pairs;
  resorting vs. stock differed by seven seam pixels across those 15
  captures. Late-chase whole-scene submission fell by about 28–34%
  at the sampled positions in Godot's software viewport. This is a
  triangle-submission measurement, not phone frame pacing.

## Release gates

| Gate | Measure on the final integrated revision |
| --- | --- |
| First race | 4 of 5 new players finish Woodworks unguided and can name their replay target. Note wrong turns and missed prompts. |
| Traffic | Same three seeds and layout per biome; compare safe passes, forced rail contact, jams and time to recover. No forced pass when both corridors are blocked. |
| Three visual moments | Review the Woodworks bridge, recovery after the Glacier ice and the Forge piston opening at game camera distance. Compare Economy and Balanced with the existing instancing and warning priority. No decorative occlusion or visual-only false opening. |
| Sharing | Copy and open a real code between two independent installations; compare layout, perk and split targets. Try a typo, tie, replay and DNF. Confirm an exhibition never updates career or ghosts. |
| Android performance | Existing on-device reports: Economy on a Redmi 13C or equivalent: P95 ≤ 34 ms and at most 1% of frames above 50 ms during the 30-marble start and bridge return, cold and after 15 min. Take three clean, comparable runs. Missing or brief windows and sampling gaps cannot pass. Record device/OS and exact build. The nominal 33.3 ms cutoff alone is not a failure at a 30 FPS cap. |
| Distribution | Match package and signer and use a strictly increasing versionCode. Archive the career export externally, upgrade without uninstalling, check career, layouts, medals and controls, and compare the build identity. A green debug APK is not a Play-signed AAB. |

No test on the owner's smartphone is required for preparing or building this candidate. The hardware, signer and first-observation gates remain open until documented with the exact revision.

The emulator upgrade job injects a tap at the visible launch button and checks that Woodworks opens directly with 30 racers and Grip Tape. It also checks that a synthetic duel opens the Android chooser after a successful upgrade, dismisses it without selecting a recipient, and verifies that the four save digests are unchanged.

### Recent friend duels

The game keeps the eight most recent played invites on the device. Opening a
different invite no longer zeroes another invite’s best time. Open **Duel code →
Recent duels** to reload a saved invite and its own time; your career,
personal ghost and unlocks remain separate. Deliberately forgetting a duel
removes only that duel, not the other saved invites. The original single-slot
save opens without conversion loss. If a replacement save cannot be written,
the game does not claim that a record was saved. New invitations remind players
to use the same game version; their MR1 text and QR token format have not changed.

### Circuit selection art

The selected circuit gets a full-width photo captured from the shipped scene.
Its shaded caption sits within the actual card; the two alternatives stay in
compact rows with visible unlocked/locked states. This reuses the three webp
photos and adds one untextured menu-only scrim to the selection, with no change
to race rendering, routes, controls or physics. The circuit titles remain the
world names; the statuses, progression and identities appear in French when
the interface is French.

In Forge, three differently framed overhead crane gantries replace the
repeated square girders. The strongest frame sits before the later, quieter
portals. The artwork remains one opaque mesh with the same quality cutaway;
the asset has 2,632 triangles instead of 2,696. Race collision
remains unchanged. The lowest central artwork remains vertically above 10.67 m.

### Outcome-led results

The measured race time is the primary line of the ticket, followed by
the route and verified placement. The clock uses milliseconds for photo
finishes and valid duels. A non-finish explicitly labels its elapsed time,
and an invalid duel shows no official time. The occasional earned badge
sits inside the ticket; one finishing marble no longer duplicates the
rank and time in a separate podium row. Rivals still get a real podium.
Layout, retry, details and share buttons keep their touch targets.

### Readable forks and merges

The fork and return plaque reuses the race HUD's contrast panel. A small
split or merge pictogram comes from the actual route direction: left for
the Glacier bridge, right for Woodworks and Forge. Mirroring the controls
does not mirror the course. The icon is withheld on traffic overrides or
imminent hazard banners; the existing forecast and priority stay authoritative.
French route, traffic, gate and live checkpoint phrases use compact local
vocabulary and units, including the player locator. The route and physics are
unchanged.

Glacier's mid-course chamber has an offset layered ice arch with faceted
wall buttresses. It keeps the original one-mesh budget and Economy cutaway;
the Balanced chamber is 1,240 triangles instead of 1,496. No collision
shapes, route widths or hazard windows changed.

### Materials and contact effects

Woodworks reuses the same mipmapped deck/bypass map with an authored
Blender-baked oak grain. The 512px packed linear map keeps the same
pigment and tangent-normal channels and is smaller than the previous
file. Economy still uses the original separate deck material.
Only the local, non-exclusive live glass adds a broader dyed shell and
filtered reflection in Balanced/Ultra; the original Economy, shop and
batched rival surfaces are unchanged. No extra texture fetch or pass is
used for the glass. The existing pooled fast touchdown ripple follows the
real contact plane and stretches backward along the actual direction of
travel, never toward a hazard. Slow contacts, Economy and reduced motion
retain the original form. The effect grants no reward and changes no
physics or timings.
