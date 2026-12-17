extends RefCounted
## Local competition rules, shared by ghost recordings and offline challenges.
## Bump only for a material change to course physics or racing rules, not for
## an Android build number, graphical quality or an art-only release.
const PHYSICS_REVISION := "hub_caps_v1"

static func duel_revision_tag() -> String:
    return PHYSICS_REVISION.sha256_text().substr(0,8).to_upper()
