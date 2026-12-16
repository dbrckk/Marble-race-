# Marble Race: competitive race pass

Source baseline: `ce38b87f` on `main`. This candidate consolidates PRs #111 (traffic), #112 (layout goals) and #113 (results). No Play rollout, billing change, save migration or signing-key change is part of this candidate.

## Player flow

- **First race** starts Woodworks from the main menu in one tap, using Grip Tape by default. **Setup** still opens the layout map and all six perks. The selected circuit, layout and perk remain visible before launch. Woodworks teaches steering, boost and the first gap in context, with an actionable hint on the first unsuccessful result. Approaching that gap takes precedence over the boost prompt; urgent physical warnings still take priority. The result footer offers the next target for the same layout, while **Next layout** remains optional.
- Bots reject rail-clipped and occupied passes and wait when both corridors are closed. They resume on the next usable sampled lane; no teleport, rank injection or rubber-band boost is introduced.
- **Share time** after a full solo finish opens a preview with **Copy invite** and, on Android, the system share sheet. Neither sends anything automatically. A friend opens **Duel code** from the main menu, pastes the full invite or the bare `MR1-` code, checks the layout, perk and target time, then races. It opens a temporary exhibition even on a locked circuit, without unlocking it or recording career, personal ghosts, sector PBs, stars or rewards. Returning restores the previous circuit. Individual physics and touch inputs need not replay identically across devices.
- The existing Woodworks bridge batch uses ivory precision lines distinct from the copper rail, Glacier marks lead from ochre to pale gold toward dry grip, and Forge vents transition from cool steel to amber to active orange. No new mesh instances, lights, screen effects or collision shapes.
- The target stays visible while racing. The last accepted duel and its personal best have their own tiny local save. Opening **Duel code** preloads it; **Forget** clears only that slot, and accepting a different challenge replaces it. Results flag the sector with the biggest loss against the friend’s sector time, not the biggest cumulative deficit. The invite includes the circuit, layout and time; its code includes the selected perk and four increasing millisecond timestamps. Only one valid code may be pasted at a time. A checksum catches typical mistypes; the code is neither a verified record nor a leaderboard entry. Winning means strictly faster at the precision shown. Ties and incomplete runs are not wins. Bump the prefix when layout, start timing or competitive physics becomes incompatible. An actual trajectory remains private; only checkpoint and finish times are sent.

- **Race recap** keeps the result, reward and one useful next step visible without scrolling. Solo pilots can open the sector map directly, or expand the full split, ranking and mastery report; race actions stay visible. A duel instead shows the exact target and the biggest segment loss, never career stats. Online defaults to the authoritative ranking.

- **Three material identities:** walnut workshop panelling, frost glazing with a mineral road tile, and vented forge panels with brushed steel underfoot. Existing wall meshes share one opaque material per biome. Each new packed 256 px road tile replaces the old timber albedo sample on that biome and supplies relief from the same lookup in higher settings. Mipmaps filter fine details at distance. No geometry, lights, collision shapes or race rules were added or changed.

- **Showroom props and hero marble:** the old shelf blocks and floating bulbs are replaced by relief insignias (gear, snowflake, anvil) and rail-spanning lamp housings. The three reusable meshes per biome keep the same count of opaque prop instances and add no lights or colliders. High camera angles hide the cross-track fixtures before they can obscure the race. The player's glass uses a shaped studio highlight and a slightly softer specular response; rival shading, mesh detail, skins and collision are unchanged.

- **Distinct track silhouettes:** sculpted embankments, tiered pines, split ice and basalt replace the roadside primitives; the nearby miniatures match the same color language at longer range. Landmark roofs, ice crowns and furnace pipes sit in their original landmark batches. A color-matched ceiling finish uses the same roof mesh and keeps the overhead cutaway. Layouts, race geometry, lights and collision masks are untouched.

- **Race-facing art:** shaped mechanical posts replace the generic pegs, with ordinary pegs moved to the existing instance batches. The opening still fits its original mesh budget. Each shortcut bridge has its own deck grain and recessed guard finish, leaving precision cues and physics untouched. Taller side pylons frame the same finish stripe, with a matching scenic panel beyond the last platform. The finish remains open down the middle.

- **Motion and surface cues:** real turbo now gets a tight bright wake and short amber perimeter streaks; cold grip loss trails a lower, wider crystal spray. Existing impact particles change silhouette for glass or ice, without duplicating emitters. Accelerator plates, ice treatment and Forge vent art differentiate the original physics zones. Economy uses the old zone surfaces and hides the new speed and particle effects. Collision, boost force, timing and hazard warnings are unchanged.

- **Mechanical hardware and pickups:** machined rotor caps, bracing, warning inlays and weighted hammer pivots are integrated into the existing obstacle art. The six pickup effects use faceted jewel medallions with high-contrast glyphs, staying within the original single-surface mesh budget. The main branch's premium marble, speed-responsive wake and landing effects are reconciled with the draft art, with no change to physical obstacle motion or item pickup rules.

- **Light and depth:** per-biome key and bounce colors, existing pendants that dim before being culled, and an anchored contact shadow that softens in the air. Twelve sculpted trestle assemblies replace 24 standalone support boxes with one shadow-free instance batch. Road batch count, collisions and race rules are unchanged. Economy has no active pendant lights or dynamic contact shadows.

- **Showroom-to-grid presentation:** circuit-specific menu identities keep one-tap race, setup and duel access native. A composed right-hand camera frames the actual starting grid, with subtle menu-only movement outside Economy. Woodworks clock faces, Glacier ice fins and Forge exhaust housings share the original start-gate surfaces, preserving all six signal lenses, countdown timing and open approach.

- **Visual race milestones:** wider, zone-specific approach paint frames the same computed passages and sweep envelopes in the existing opening mesh. A verified solo finish reveals two soft checkered ribbons on the existing end wall outside Economy; no AI finish, failed run, or retry can inherit it. The recap uses a distinct place badge and color hierarchy for podium, DNF and friend duels without moving the fixed replay actions.

## Release gates

| Gate | Measure on the final integrated revision |
| --- | --- |
| First race | 4 of 5 new players finish Woodworks unguided and can name their replay target. Note wrong turns and missed prompts. |
| Traffic | Same three seeds and layout per biome; compare safe passes, forced rail contact, jams and time to recover. No forced pass when both corridors are blocked. |
| Three visual moments | Review the Woodworks bridge, recovery after the Glacier ice and the Forge piston opening at game camera distance. Compare Economy and Balanced with the existing instancing and warning priority. No decorative occlusion or visual-only false opening. |
| Sharing | Copy and open a real code between two independent installations; compare layout, perk and split targets. Try a typo, tie, replay and DNF. Confirm an exhibition never updates career or ghosts. |
| Android performance | Existing on-device reports: at least 95% of rendered intervals at or below 33.3ms during the 30-marble start and bridge return in Economy on the reference handset, including after 15 min. Record device/OS and untouched comparison build. |
| Distribution | Match package and signer and use a strictly increasing versionCode. Archive the career export externally, upgrade without uninstalling, check career, layouts, medals and controls, and compare the build identity. A green debug APK is not a Play-signed AAB. |

No test on the owner's smartphone is required for preparing or building this candidate. The hardware, signer and first-observation gates remain open until documented with the exact revision.

The emulator upgrade job injects a tap at the visible launch button and checks that Woodworks opens directly with 30 racers and Grip Tape. It also checks that a synthetic duel opens the Android chooser after a successful upgrade, dismisses it without selecting a recipient, and verifies that the four save digests are unchanged.
