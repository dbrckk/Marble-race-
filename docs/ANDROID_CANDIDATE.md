# Android consolidated candidate — 2026-12-15

## Validated reference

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

Before creating a new version, reconcile #74 with main and rerun full validation of the combined revision. The next proposed QA name is 1.164.0-rc and proposed versionCode 178; confirm the code exceeds the publisher's highest distributed code before issuing it. Preserve the Play public name 1.0.0 until the publisher selects a different release name.

## Physical handset acceptance

Run the same solo layout and perk in Balanced, Economy and AUTO. Record the built-in performance summary, verify touch steering and boost remain responsive, and compare the final sector and bridge return. Exercise the six powers in their respective layouts, pause/resume, complete a race, reopen the game and confirm career and settings persistence. Check for severe thermal throttling or sustained stutter during consecutive races. No measured phone performance is claimed before these observations.

## Safe installation

Use [Android updates](ANDROID_UPDATES.md). Copy the career export code to an external note. Compare the package, versionCode and certificate against the current installation. Do not uninstall a functioning installation merely to try a debug candidate. The same package name alone does not ensure a compatible update. Never distribute an ephemeral CI signing key or assume a debug APK can replace a Play-signed installation.
