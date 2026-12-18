extends RefCounted
## Session-local pacing policy for optional interstitial ads shown at a real
## break (leaving the results screen of a completed solo race).
##
## Pure arithmetic: the bridge asks whether the current break is eligible and
## decides nothing by itself. Counters live for one app session and are never
## persisted, so relaunching the app cannot farm ad breaks, and a race counts
## only after the player actually finished it. Ads remain strictly optional:
## without UMP consent, a native SDK and a configured unit id, the bridge
## fails closed and nothing is displayed.
const EVERY_COMPLETED := 3       ## one candidate break after three finished solo races
const MIN_GAP_SECONDS := 180.0   ## never two interstitials closer than three minutes
const MAX_PER_SESSION := 5       ## hard cap per app launch

var completed_since_eligible := 0
var seconds_since_shown := 9999.0
var shown_this_session := 0

func note_finished_solo_race() -> void:
    if completed_since_eligible < 1000:
        completed_since_eligible += 1

func note_elapsed(seconds: float) -> void:
    if is_finite(seconds) and seconds > 0.0:
        seconds_since_shown = minf(seconds_since_shown+minf(seconds,3600.0),9999.0)

func eligible() -> bool:
    return completed_since_eligible >= EVERY_COMPLETED and \
        seconds_since_shown >= MIN_GAP_SECONDS and shown_this_session < MAX_PER_SESSION

func note_shown() -> void:
    if shown_this_session < MAX_PER_SESSION and completed_since_eligible >= EVERY_COMPLETED:
        shown_this_session += 1
        completed_since_eligible = 0
        seconds_since_shown = 0.0
