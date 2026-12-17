# Android release evidence — 2026-12-17

## Last tested APK

- Source: `f2e27ffed81042bcc196f6e7616d0c0ff0d236c5`, draft [PR #114](https://github.com/dbrckk/Marble-race-/pull/114), not main or Play.
- Package: `com.dbrckk.marble_race`; debug name `1.163.0-rc`, versionCode 177.
- [Verify + debug APK](https://github.com/dbrckk/Marble-race-/actions/runs/49982977106/artifacts/17084222939); archive 39,071,662 bytes, expires January 7, 2027 at 05:29 UTC.
- Archive SHA-256: `604b2494d0d93c4b351b27256779767d25f6424c20f127cc75eaec1c0b9dd4ed`. This is neither the extracted APK hash nor its certificate fingerprint.

## What passed, and what did not run

| Gate | Recorded evidence |
| --- | --- |
| Godot regressions and debug export | [49982977106](https://github.com/dbrckk/Marble-race-/actions/runs/49982977106), exact source above. Adaptive graphics, AI, course mechanics and finish ranking passed. |
| Android API 30 emulator | [49982977186](https://github.com/dbrckk/Marble-race-/actions/runs/49982977186), same source. First race/controls, Back, Home/resume, recap, camera, career backup, in-place upgrade and duel clipboard/gallery/share passed. Upgrade used two packages signed with the same temporary key **within the run**. |
| Native render work | [Viewport benchmark](VIEWPORT_BENCHMARK.md) reports submitted geometry and image comparisons. Software Mesa, not handset frame time. |
| Android 16 cutouts and system Back | This branch adds safe layout and touch remapping; native Godot synthetic insets passed 960×540 and 1000×450 (fit and expanded). No-inset menu pixels matched the reference. [50049536343](https://github.com/dbrckk/Marble-race-/actions/runs/50049536343) verified the Back key and same-race Resume on an actual API 36 emulator with the system cutout active. The predictive edge gesture and a physical handset remain open. |
| Economy fluidity and touch on a physical Android | Open. Collect separate cold and warm runs with [the physical test protocol](ANDROID_PERFORMANCE.md). |
| First race with new players | Open. The [French script](PLAYTEST_FIRST_RACE_FR.md) is not evidence that beginners passed. |
| Two physical Android devices and network | Open. Emulated sharing and loopback multiplayer do not verify a camera handoff between two phones or the production endpoint. |
| Google Play bundle | [Dry run 50042415046](https://github.com/dbrckk/Marble-race-/actions/runs/50042415046) verified API 36 and the Back opt-out on commit `038a72f`, with a disposable signer. Exact production AAB, authorized signature, upgrade version and publication are open. |

Use [the Android update checklist](ANDROID_UPDATES.md). Keep the career export
outside the game before changing builds. Compare package, versionCode and
signing certificate to the installed copy. Do not uninstall a functioning copy
just to try a debug APK; a matching package name does not make the signatures
compatible. Set the next production versionCode only after checking the highest
one already distributed.

### Android 16 preflight

Use a build whose inspected manifest targets API 36. On Android 16, check
full-screen landscape in both directions, on a flat display and with a
short-edge cutout (a simulated cutout is suitable for the emulator check).
Use gesture navigation and three-button navigation. Confirm **Start**, both
steering presets, **Turbo**, **Pause** and **Resume** actually respond, not
just that they are visible. With Android's back gesture during a solo race,
expect one transition to pause, not an exit or an immediate unpause. Check
the setup menu and online leave confirmation separately. The Play build
temporarily keeps the legacy Back callback on the Godot launcher activity
only; the final manifest check rejects a missing opt-out. Migrate to
predictive Back when the engine integration supports it. A manifest check
alone does not exercise gestures. A documented
[Android 16 behavior change](https://developer.android.com/about/versions/16/behavior-changes-16#edge-to-edge)
makes a lower Android API test insufficient for this release gate.

The **Android 16 cutout and Back smoke** PR job is separate from the Play
bundle and the API 30 in-place upgrade job. It uses a test-only x86_64 APK
with a different package name, the same activity-level Back setting and
a Godot probe included only in the CI workspace. Its acceptance marker
requires the OS version and active cutout overlay, a successful tap to
start, one system Back key while the same process remains in front, and
a tap on Resume returning to the same race. It does not validate the
predictive edge gesture, billing, a physical handset, or Play distribution.
