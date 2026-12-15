# Marble Race — Premium Android execution plan (2026-12-15)

## Baseline and release safety
- Godot 4.5.1 GL Compatibility; 30 simulated marbles; 3 worlds; 9 layouts.
- Baseline QA: 1.163.0-rc / versionCode 177, commit 281411f271b7b1162ff7896f03441541d91cabbd.
- Keep production release blocked until #74 upgrade verification is reconciled, handset frame pacing is measured, and release signing / AAB are established.
- Never overwrite career data during upgrades. Preserve import/export compatibility.

## Architecture decision
Extend existing world/track simulation and presentation layers, without replacing physics, race authority, network reconciliation, or progression. Add features behind quality tiers and reuse existing pooled visual/audio resources. Preserve the deterministic simulation boundary.

## Priority 1: Gamefeel
- Separate camera spring response for lateral turn, landing and boost; clamp horizon rotation to prevent nausea.
- Scale impact audio/VFX with relative impulse, throttle repetitive contacts, preserve warning priority.
- Verify controls remain readable on narrow Android screens.

## Priority 2: Art direction
- Give Woodworks, Glacier and Forge distinct silhouettes, atmospheric depth, and material response.
- Use instancing and shared materials; verify draw calls and overdraw before increasing geometry.
- Keep hazards legible in Economy, Balanced and Ultra.

## Priority 3: Track variety and items
- Design obstacle combinations with readable telegraph, counterplay and recovery.
- Preserve the human-only pickup rule, deterministic activation and online authoritative state.
- Ensure shortcuts have risk/reward rather than unavoidable advantage.

## Priority 4: Opponent behavior
- Tune overtaking commitment and collision avoidance with reproducible seeds.
- Separate driving skill from arbitrary catch-up; retain believable mistakes.
- Confirm bots do not acquire human-only items.

## Priority 5: Android delivery
- Reconcile PR #74 before version bump.
- Run upgrade-preservation scenario on emulator, then physical device performance in Economy/Balanced/AUTO.
- Confirm touch safe areas, thermal sustained performance and lifecycle resume.
- Build signed Play AAB only with authorized signing and publisher versionCode.

## Definition of done
A batch is complete only when its code is integrated, main build is green, no known save regression exists, and the change is documented with concrete evidence. A debug APK is not a Play release.
