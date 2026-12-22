# Marble Race — Android performance diagnosis

The current race simulates **30 real rigid bodies** at 60 Hz regardless of
render profile. The profile affects rendering only.

## Gameplay-preserving optimizations

- **Speed pads, ice and Forge vents:** Woodworks and Glacier skip the
  individual overlap checks for stations that cannot touch the live pack's
  longitudinal range. Forge first rejects racers outside the actual vent's
  physical radius and height before reading velocity. The exact guards,
  order of effect application, race clocks and 30 rigid bodies are unchanged.
  Fixed-position Godot 4.5.1 probes place the whole pack at the launch,
  at the bridge return and inside one station on each circuit. They
  compare activation keys and velocities, not full-frame or Android times.
  All nine fixture signatures matched across four alternating runs.
  Isolated median tick time (microseconds, baseline → candidate), launch /
  bridge return: Woodworks 33.81 → 20.91 / 34.98 → 19.48; Glacier
  31.90 → 21.35 / 34.30 → 20.44; Forge 23.43 → 17.79 / 23.20 → 18.97.
  These are local CPU timings of the zone subsystem only, not handset FPS.
  The course mechanics, bridge precision, 30-racer smoke and three-course
  career paths are also covered by the existing headless scenarios.

- **Shortcut:** the physics-only reward check is evaluated for racers
  in the conservative `-88.0 <= z <= -46.5` band. The first portal,
  all biome takeoffs and the reward gate are within this interval.
  Far-away racers no longer sample the curved bypass point function.
- **Course zones:** 5 biome effects perform a cheap longitudinal reject
  before full three-dimensional checks. The vent circle has the same
  exact radius-squared test and the ice/boost ribbons retain their
  original dimensions.
- **Moving hazards:** a real crossing-position and height gate runs
  *before* formatting an event+player dictionary key. Reward eligibility,
  impulses and authority are unchanged.
- **Rare items:** human eligibility is checked once per physics tick,
  reusing an array. Each of the four item positions tests only
  eligible local/remote human racers, never the AI marbles.
  Dedicated server permissions are checked live on every tick.
- **Rival glass:** the renderer reuses each opponent's global position
  and uses typed bounds for the same two visible batches. Frustum plane
  order, cull margin, colors and native transform updates are unchanged.
  An isolated moving-pack comparison verifies instance and image parity;
  its script time is not a measurement of Android frame time.
- **Chase camera:** obtain the same rounded distance to the nearest
  obstacle without constructing a forecast notice or evaluating its phase.
  Full warnings preserve the same selected event and state. The local
  lookup probe is not a device frame-rate result.
- **Race HUD:** one actual standings sort now supplies both the
  player's rank and the top-three leaderboard instead of sorting
  the 30 marbles twice.

- **Track curve calculations:** the same 11 constant tables use typed float
  access. Paired Godot 4.5.1 headless runs over height, grade and centre
  cut the lookup workload by about 16–18% (not whole-frame time).
  All three curves matched exactly at 5,001 sampled positions per course.
  A fixed-step before/after race trace captured 1,302 samples of all
  30 marbles across all nine layouts (one reached recap); the position,
  velocity, finish and elimination output was byte-identical.
- **Under-deck supports:** the one existing trestle batch stops submitting
  fully rearward pieces during the normal chase, without hiding any part
  of the running surface. The countdown, alternate cameras and recap keep
  the complete batch. See [the native comparison](VIEWPORT_BENCHMARK.md).

## Measure on a real Android device

1. Install an APK using the safe update precautions in
   [ANDROID_UPDATES.md](ANDROID_UPDATES.md).
2. In the main menu, select **GRAPHICS: BALANCED** and enable **FPS DISPLAY**.
3. Finish a solo race and tap **COPY FPS REPORT**. Wait for **REPORT COPIED**,
   then paste it into a note or message. If clipboard access cannot be
   confirmed, the game shows the full report in a selectable text view.
4. Tap **TEST ECONOMY** in the results to replay the same layout with the same
   perk. Copy the second report. **TEST BALANCED** repeats the comparison in
   the other direction. The selected profile also becomes your graphics preference.
5. Repeat on Woodworks, Glacier and Forge. Keep the same camera and follow a
   similar line on both runs. For sustained performance, repeat after 15 minutes
   of play and record the phone model, exact build, battery/thermal conditions,
   and whether the same refresh-rate setting was used. Keep the **FIRST 5s**
   and **BRIDGE RETURN** rows separate. Run three clean attempts per
   preset both cold and warm; save the reports together with the APK link.
   Compare only matching observed return routes: **VIA UPPER DECK VERIFIED**
   requires floor contact on the detached span, near the end of the upper
   deck, then on the main road after the merge. **VIA MAIN OBSERVED** and
   **MAIN / DROPPED FROM UPPER** are not upper-deck samples; **UNKNOWN** is
   inconclusive. The fork-entry flag alone does not prove a route. The ±8 m
   timing window is unchanged. A missing or brief window is not a pass;
   cross the segment again rather than fill it from the overall average.

### Auto and fixed profiles

Fixed Economy caps the game at 30 FPS on Android to save power. Auto can
render using Economy detail without that 30 FPS cap, so it can observe
enough headroom to return to Balanced. A run can contain multiple render
profiles: the report marks every profile sampled. Use fixed profiles for
comparable measurements. Each sampled phase or focus window now names the
profile that rendered it. Discard `PROFILE MIXED` or `PROFILE UNKNOWN` windows
when comparing a fixed Economy/Balanced target. Auto uses monotonic foreground frame intervals,
not the simulation delta, which can shorten when the physics step limit is
reached. Recurring long stalls count toward a fallback instead of clearing
the evidence. One interval contributes at most one second, and returning
from a real pause or switching out of an active race clears stale evidence.
Neither Auto nor the FPS display uploads any data.

### Metrics

- **FPS:** engine-measured rendered frames per second.
- **P95 ms:** 95th percentile of frame intervals. The live overlay uses its
  latest 120 frames. The report uses the whole phase, rounds up to whole
  milliseconds and displays **250+** for its highest bucket.
- **>33.3 ms:** exact nominal 30 FPS interval budget. The 30 FPS cap
  can alternate 33,333 and 33,334 μs during a perfectly steady run, so
  do not call a capped run a failure based on this percentage alone.
- **>50 ms / MAX:** count and share of longer foreground stalls, and the
  actual worst interval (before histogram rounding). Compare alongside
  P95, not only average FPS. The live overlay's **SLOW >50** uses this
  threshold too. A **BRIEF WINDOW** has fewer than 20 samples
  and should not be used on its own to accept a release.
- **SAMPLING GAPS:** intentional sampling boundaries such as a resume.
  A run with interruptions is not a clean like-for-like comparison.
- **PHYS / DRAW:** mean of the sampled physics time in milliseconds and render
  draw calls for the phase. A zero value can indicate an unavailable engine
  monitor.

The report covers the start to checkpoint 1, mid-race to checkpoint 3 and
the final sector. Recording ends when the player finishes or is eliminated.
Additional rows cover the last 1.15 seconds of the countdown, the first five
seconds after GO, four metres on either side of the first obstacle's entrance
and eight metres on either side of the bridge merge. The merge window
applies to either route. On Gauntlet, **GAUNTLET BRIDGE JUMP** measures the
upper route from four metres before the ramp centre to five metres past the
last precision gate, including flight and landing. For a profile comparison,
take the bridge on both runs. A short window takes a monitor sample on its
first measured frame. An unreached phase or window shows **NO SAMPLES**.
Frame intervals are measured with a
monotonic clock, and the first frame after resuming re-establishes the clock
without including the pause. The report counts long foreground stalls.
The live HUD uses a 120-frame window. Race summaries use fixed-size
histograms. Godot monitor values are sampled about once per second, with a
first sample for each short window.
The feature is opt-in and copies to the clipboard on request.

**Important:** Automated headless regression establishes that the
optimization rejects irrelevant geometry and preserves core behaviors.
It does **not** measure the actual GPU or frame rate of a Redmi 13C.
The Android on-device overlay supplies that evidence.

CI runs `tests/performance_budget.gd` plus existing course, full 120-second
AI navigation, real server network, rare item and Android APK signing tests.

### Release receipt (record per player-facing candidate)

Use a physical device; do not fill this from an emulator or desktop GPU. Keep
the raw reports in the release evidence, not in the Android package.

| Build + device + Android version | Profile / thermal condition | Layout & route | First 5s N / P95 / >50ms | Bridge return N / P95 / >50ms | Max / gaps | Result |
| --- | --- | --- | --- | --- | --- | --- |
| Exact commit + APK identity | Economy, cold or after 15 min | Same layout, perk, camera and route | Fill from report | Fill from report | Fill from report | Pass / fail / rerun |

For the low-end release gate, require three comparable runs in Economy, cold
and after 15 minutes; each of the two intended windows must reach at least
20 samples, have no gaps, a reported P95 at most 34 ms, and at most 1% of
intervals above 50 ms. Use the actual count and N for the 1% comparison (the
display percentage can be rounded). Compare Balanced on the same route as a
diagnostic; a failed warm Balanced measurement is not a reason to degrade a
passing Economy profile. An unreached bridge, paused app or mismatched route
is a rerun, not a pass. Log whether the upper bridge was actually taken.

### Check a collected series

Paste each complete report into its own UTF-8 text file. For one route/layout,
pass the three cold reports and the three reports collected after 15 minutes
to the offline checker (Python 3.9+):

```bash
python3 tools/performance/android_release_gate.py \
  --commit "$BUILD_COMMIT" --apk-sha256 "$APK_SHA256" --apk "$EXTRACTED_APK" \
  --cold cold-{1,2,3}.txt --warm warm-{1,2,3}.txt
```

Record the SHA-256 of the extracted **APK**, not the downloadable ZIP, and
keep the APK identity receipt with the six reports.

Les rapports du nouvel APK de test CI incluent la révision Git, le mode
caméra et le réglage de mouvements. Garder la même caméra (par défaut, Suivi)
et le même réglage sur les six courses. Une caméra ou un réglage modifié
pendant l'échantillonnage donne `CAMERA MIXED` : refaire la course. Une
compilation locale, un ancien APK et les exports non instrumentés ne peuvent
pas remplir ce contrôle de sortie. Le rapport reste consultable.

L'option `--apk "$EXTRACTED_APK"` vérifie le SHA-256 du fichier extrait et la
révision intégrée, puis le vérificateur compare la révision de chacun des six
rapports. Le fichier reçu ne prouve pas qu'il était installé sur le téléphone.
Codes : seuil atteint (0), hors seuil (1), série incomplète ou incomparable
(2). Les fenêtres brèves, pauses, doublons, trajets non vérifiés, émulateurs
identifiables et configurations différentes sont refusés. Comparaison exacte
des comptes d'intervalles, sans arrondir les pourcentages. L'appareil physique,
l'installation et les conditions thermiques restent à attester séparément.
Rien n'est envoyé automatiquement.
