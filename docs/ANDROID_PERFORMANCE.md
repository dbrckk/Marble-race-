# Marble Race — Android performance diagnosis

The current race simulates **30 real rigid bodies** at 60 Hz regardless of
render profile. The profile affects rendering only.

## Gameplay-preserving optimizations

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
- **Race HUD:** one actual standings sort now supplies both the
  player's rank and the top-three leaderboard instead of sorting
  the 40 marbles twice.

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
   and **BRIDGE RETURN** rows separate. A missing window is not a pass.

### Auto and fixed profiles

Fixed Economy caps the game at 30 FPS on Android to save power. Auto can
render using Economy detail without that 30 FPS cap, so it can observe
enough headroom to return to Balanced. A run can contain multiple render
profiles: the report marks every profile sampled. Use fixed profiles for
comparable measurements. Neither Auto nor the FPS display uploads any data.

### Metrics

- **FPS:** engine-measured rendered frames per second.
- **P95 ms:** 95th percentile of frame intervals. The live overlay uses its
  latest 120 frames. The report uses the whole phase, rounds up to whole
  milliseconds and displays **250+** for its highest bucket.
- **>33.3 ms:** share of frames slower than a 30 FPS frame interval.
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
It does **not** measure the actual GPU or frame rate of a Redmi 15 5G.
The Android on-device overlay supplies that evidence.

CI runs `tests/performance_budget.gd` plus existing course, full 120-second
AI navigation, real server network, rare item and Android APK signing tests.
