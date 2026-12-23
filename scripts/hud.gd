extends CanvasLayer
## Native Godot touch UI. Full game remains playable offline and by keyboard.

const TOUCH_CONTROLS = preload("res://scripts/touch_controls.gd")
const CONSOLE_ICONS := [
    preload("res://assets/ui/race/woodworks.svg"),
    preload("res://assets/ui/race/glacier.svg"),
    preload("res://assets/ui/race/forge.svg")
]
const CONSOLE_RIMS := [Color("#e4bf87"),Color("#a8deef"),Color("#efad83")]
const CONSOLE_BASE := [Color("#20201e"),Color("#111d2a"),Color("#241b22")]

const CAREER_TRANSFER = preload("res://scripts/career_transfer.gd")
const RACE_MOMENTS = preload("res://scripts/race_moments.gd")
const PracticeTiming = preload("res://scripts/practice_timing.gd")
const COURSE_BRIEFING = preload("res://scripts/course_briefing.gd")
const OPENING_OBSTACLES = preload("res://scripts/opening_obstacles.gd")
const PLAYER_LOCATOR = preload("res://scripts/player_locator.gd")
const PROGRESS_RADAR = preload("res://scripts/race_progress_radar.gd")
const RARE_ITEMS = preload("res://scripts/race_items.gd")
const SHORTCUT_ROUTE = preload("res://scripts/shortcut_route.gd")
const COURSE_MECHANICS = preload("res://scripts/course_mechanics.gd")
const RACE_DIRECTOR = preload("res://scripts/race_director.gd")
const RaceFeedback = preload("res://scripts/race_feedback.gd")
const VENT_WARNING_SECONDS := COURSE_MECHANICS.VENT_WARNING_SECONDS
const FINAL_OBSTACLE_WARNING_SECONDS := 1.40
const SURFACE_CUE_TOP := 0.350
const SURFACE_CUE_BOTTOM := 0.396
const PISTON_WARNING_SECONDS := RACE_DIRECTOR.PISTON_WARNING_SECONDS
const FIRST_SHUTTER_ICE_WARNING_SECONDS := 0.34
const FIRST_SHUTTER_MIN_DRY_LEAD := 0.27
const CLEAR_GATE_NEAR_SECONDS := 2.0
const FONT_HEAVY = preload("res://assets/fonts/Rajdhani-Bold.ttf")
const FONT_REGULAR = preload("res://assets/fonts/Rajdhani-Medium.ttf")
const TEXT := Color("#fff1dc")
const DIM := Color("#c8bbb0")
const ORANGE := Color("#ffb449")
const PANEL := Color(0.085, 0.09, 0.115, 0.93)
const CARD := Color(0.13, 0.14, 0.17, 0.97)
const TIME_GAIN := Color("#a7f4d3")
const TIME_LOSS := Color("#ffc18d")
const VISIBLE_TIME_GAP := 0.005
const PERKS := [
    ["Lead Core", "HEAVY & STEADY", "Extra mass to push through traffic."],
    ["Grip Tape", "STICK TO THE TRACK", "Grip the wood and hold your line."],
    ["Bounce Back", "BOUNCE BETTER", "Spring off posts with more energy."],
    ["Aerodynamic", "LOWER DRAG", "Carry more speed through the course."],
    ["Sticky Magnet", "PACK POWER", "Draw nearby rivals into your wake."],
    ["Head Start", "JUMP THE GUN", "Begin a few metres ahead of the pack."]
]

# Local display copy only. PERKS[i][0] remains the canonical race ID.
const PREP_PERK_FR := [
    ["Noyau en plomb","Plus lourd : résiste mieux aux contacts."],
    ["Bande adhérente","Plus d’adhérence pour tenir ta trajectoire."],
    ["Rebond","Rebondis plus fort sur les obstacles."],
    ["Aérodynamique","Moins de résistance pour garder ta vitesse."],
    ["Aimant","Attire les billes proches dans ton sillage."],
    ["Prise d’avance","Pars quelques mètres devant le peloton."]
]
const RACE_CHALLENGE = preload("res://scripts/race_challenge.gd")
const ANDROID_DUEL_SHARE = preload("res://scripts/android_duel_share.gd")
var duel_dialog: ConfirmationDialog
var duel_extra_button: Button
var duel_forget_button: Button
var duel_forget_pending := ""
var duel_forget_revision := 0
var duel_forget_after_ms := 0
var duel_input: LineEdit
var duel_new_code_button: Button
var duel_recent_button: MenuButton
var duel_recent_codes := PackedStringArray()
var duel_clipboard_revision := 0
var duel_caption: Label
var duel_copy_mode := false
const DUEL_CARD := preload("res://scripts/duel_card.gd")
const DUEL_CARD_SAVE := preload("res://scripts/duel_card_save.gd")
var duel_card_button: Button
var duel_card_dialog: ConfirmationDialog
var duel_card_art: TextureRect
var duel_card_status: Label
var _duel_card_code := ""
var _duel_card_revision := 0
var duel_share_button: Button

var game: Node3D
var root: Control
const HUD_SAFE_AREA = preload("res://scripts/hud_safe_area.gd")
var _safe_margins := Vector4.ZERO
var _full_view_controls: Array[Control] = []
const PREMIUM_COLLECTION = preload("res://scripts/temporary_skins.gd")
const SKIN_SHOWROOM = preload("res://scripts/skin_showroom.gd")
var skin_preview: Control
var skin_preview_title: Label
var skin_preview_index := 0
var skin_last_active := -2
var skin_catalogue_cards: Array[Button] = []
var skin_catalogue_tags: Array[Label] = []
var skin_preview_state: Label
var skin_preview_frame: PanelContainer
var menu_layer: Control
var skin_shop_layer: Control
var skin_shop_status: Label
var skin_shop_notice: Label
var skin_ad_button: Button
var skin_purchase_button: Button
var perks_layer: Control
var hud_layer: Control
var player_locator: Control
var results_layer: Control
var pause_layer: Control
var pause_details: Label
var pause_rank: Label
var pause_time: Label
var pause_boost: Label
var pause_progress_caption: Label
var pause_notice_title: Label
var pause_resume_button: Button
var pause_audio_button: Button
var pause_progress: ProgressBar
var pause_obstacle_hint: Label
var lan_layer: Control
var lan_address: LineEdit
var lan_invite: LineEdit
var lan_issued_code: LineEdit
var lan_copy_code: Button
var lan_status: Label
var lan_request_actions: Array[Button] = []
var lan_back_button: Button
var online_lobby_attempt := false
var online_recovery_banner: PanelContainer
var online_recovery_text: Label
var lan_start_button: Button
var lan_leave_button: Button
var pause_button_ref: Button
var replay_button_ref: Button
var next_layout_button: Button
var results_exit_button: Button
const RESULT_TROPHY_WELL = preload("res://shaders/result_trophy_well.gdshader")
const RESULT_TROPHY_IMAGES := [
    "res://assets/ui/result_trophies/podium_woodworks.png",
    "res://assets/ui/result_trophies/podium_glacier.png",
    "res://assets/ui/result_trophies/podium_forge.png",
]
var _result_trophy_textures: Dictionary = {}
var result_trophy_well: Control
var result_trophy_art: TextureRect
var result_trophy_back: ColorRect
var result_poster_caption: VBoxContainer
var result_poster_venue: Label
var result_poster_headline: Label
var result_poster_stars: Label
var _result_layout_revision := 0
var result_overview: Label
var result_context: Label
var result_photo_finish: Label
var result_highlight: Label
var result_highlight_panel: PanelContainer
var result_reveal: Tween
var online_rematch_label: Label
var online_rematch_hint: Label
var result_focus: VBoxContainer
var result_podium: HBoxContainer
var result_podium_cards: Array[PanelContainer] = []
var result_podium_ranks: Array[Label] = []
var result_podium_names: Array[Label] = []
var result_attempt: PanelContainer
var result_attempt_caption: Label
var result_attempt_progress: ProgressBar
var result_next_title: Label
var result_next_hint: Label
var result_map_shortcut: Button
var result_practice_shortcut: Button
var result_focus_actions: HBoxContainer
var result_details_button: Button
var results_scroll: ScrollContainer
var results_card: PanelContainer
var sector_results: VBoxContainer
var sector_result_header: Label
var sector_result_row: HBoxContainer
var sector_result_times: Array[Label] = []
var sector_result_gaps: Array[Label] = []
var sector_result_hint: Button
var sector_retry_comparison: Label
var passage_retry_comparison: Label
var slowest_sector := -1
var sector_map_panel: PanelContainer
var sector_map_title: Label
var sector_map_boundaries: Label
var sector_map_landmarks: Label
var sector_map_back: Button
var recap_map_target := -1
var sector_map: COURSE_BRIEFING
var sector_map_buttons: Array[Button] = []
var online_leave_layer: Control
var online_stay_button: Button
var clock_label: Label
var place_label: Label
var remaining_label: Label
var leaderboard: Label
var boost_label: Label
var speed_label: Label
var ice_status_label: Label
var fps_label: Label
var performance_label: Label
var network_quality_label: Label
var ghost_label: Label
var duel_label: Label
var rival_marker: Label3D
var quality_button: Button
var fps_button: Button
var course_progress: ProgressBar
var race_console_frame: Panel
var race_course_frame: Panel
var race_console_badge: TextureRect
var race_console_captions: Array[Label] = []
var race_console_theme := -1
var race_console_quality := -1

var race_radar: Control
var opening_grid: PanelContainer
var opening_grid_title: Label
var opening_grid_lanes: Control
var opening_grid_gaps: Array[Vector2] = []
var opening_grid_spawn := NAN
var opening_grid_legend: Label
var checkpoint_label: Label
var practice_sector_label: Label
var practice_entry_pending := false
var practice_hint_ready := false
var practice_landmarks: Array[Dictionary] = []
var practice_bounds := Vector2.ZERO
var practice_passage_bounds := Vector2.ZERO
var practice_farthest_z := INF
var hazard_label: Label
var timed_gate_label: Label
var timed_gate_backdrop: Panel
var rare_item_label: Label
var biome_lane_label: Label
var shortcut_label: Label
var driving_cue_backgrounds: Dictionary[Label,Panel] = {}
# Cache only typography measurements; the cue visibility still follows the
# live hazard state. Avoid repeatedly shaping the same text on Android.
var driving_cue_measure_cache: Dictionary[Label,String] = {}
var locator_sample_time := 0.0
var race_ui_fr := TranslationServer.get_locale().begins_with("fr")
var cue_phrase_matcher: RegEx
var translated_cues: Dictionary[String,String] = {}
var urgent_driving_style: StyleBoxFlat
var ordinary_driving_style: StyleBoxFlat
var driving_focused := false
var urgent_steer_side := 0
var route_emblem := 0
var route_emblem_style: StyleBoxFlat
var route_unit_matcher: RegEx
var route_unit_cache: Dictionary[String,String] = {}

# Translate the HUD's authored cue vocabulary, not arbitrary names or
# authoritative identifiers. Longer phrases are matched as units.
const RACE_CUE_FR := {
    "DODGE! GO LEFT":"ÉVITE À GAUCHE", "DODGE! GO RIGHT":"ÉVITE À DROITE",
    "MAIN TRACK":"PISTE PRINCIPALE", "MAIN BUSY":"PISTE OCCUPÉE",
    "NARROW, BOOST BONUS":"ÉTROIT, BONUS TURBO", "JUMP ON DECK":"SAUT PLUS LOIN",
    "MORE GRIP LEFT":"PLUS D’ADHÉRENCE À GAUCHE", "MORE GRIP RIGHT":"PLUS D’ADHÉRENCE À DROITE",
    "MORE GRIP CENTER":"PLUS D’ADHÉRENCE AU CENTRE",
    "ICE LEFT":"GLACE À GAUCHE", "ICE RIGHT":"GLACE À DROITE",
    "BRIDGE BUSY":"PONT OCCUPÉ", "BOTH BUSY":"DEUX VOIES OCCUPÉES",
    "MERGE LEFT":"REVIENS À GAUCHE", "MERGE RIGHT":"REVIENS À DROITE",
    "MAIN PACK":"GROUPE SUR LA PISTE", "FOLLOW CURVE":"SUIS LE VIRAGE",
    "HOLD CENTER":"GARDE LE CENTRE", "AIM LEFT":"VISE À GAUCHE", "AIM RIGHT":"VISE À DROITE",
    "CHECK TRAFFIC":"PRUDENCE, BILLES", "TRAFFIC":"BILLES DEVANT",
    "LINE UP JUMP":"ALIGNE LE SAUT", "LAND CENTER":"ATTERRIS AU CENTRE",
    "WATCH LANDING":"ATTENTION À LA RÉCEPTION", "TOO HIGH":"TROP HAUT",
    "EST. COOL":"ACCALMIE PRÉVUE", "EST. HOT":"CHALEUR PRÉVUE",
    "EST. OPEN":"OUVERTURE PRÉVUE", "EST. BLOCKED":"BLOCAGE PRÉVU",
    "BRIDGE TRAFFIC LEFT":"BILLES SUR LE PONT À GAUCHE",
    "BRIDGE TRAFFIC RIGHT":"BILLES SUR LE PONT À DROITE",
    "DODGE! CHECK GAP":"ÉVITE LE BRAS", "DODGE! AIM CENTER":"VISE LE CENTRE !",
    "DODGE! LOOK FOR GAP":"ÉVITE ! REPÈRE L’OUVERTURE",
    "THEN AIM CENTER":"PUIS AU CENTRE", "AIM CENTER":"VISE LE CENTRE",
    "MERGE RIGHT NOW":"REVIENS À DROITE !", "MERGE LEFT NOW":"REVIENS À GAUCHE !",
    "STEER GENTLY":"GUIDE EN DOUCEUR", "SAVE BOOST":"GARDE LE TURBO",
    "HOLD LINE":"GARDE TA LIGNE", "LINE CLEAR":"VOIE LIBRE",
    "ENTRY TRAFFIC":"PASSAGE ENCOMBRÉ", "MINT GAP":"PASSAGE LIBRE",
    "AFTER SHUTTER":"APRÈS LA HERSE", "AFTER MERGE":"APRÈS LA JONCTION",
    "AFTER PISTON":"APRÈS LE PISTON", "EDGE BLOCK":"BLOC LATÉRAL",
    "PADDLE SWEEP":"PALETTE MOBILE", "GATE POST":"POTEAU", "PEG":"PLOT",
    "AFTER BRIDGE":"APRÈS LE PONT", "AFTER ICE":"APRÈS LA GLACE",
    "ON ICE":"SUR GLACE", "ICE SHUTTER":"HERSE", "FORGE PISTON":"PISTON",
    "BRIDGE TRAFFIC":"BILLES SUR LE PONT", "BRIDGE PACK":"GROUPE SUR LE PONT",
    "BRIDGE LEFT":"PONT À GAUCHE", "BRIDGE RIGHT":"PONT À DROITE",
    "GAP LEFT":"PASSAGE À GAUCHE", "GAP RIGHT":"PASSAGE À DROITE",
    "GRIP CENTER":"ADHÉRENCE AU CENTRE", "KEEP LEFT":"RESTE À GAUCHE",
    "KEEP RIGHT":"RESTE À DROITE", "SWEEP ARM":"BRAS MOBILE", "SWEEPING ARM":"BRAS MOBILE",
    "INSTANT TURBO DIAMOND":"DIAMANT TURBO", "MAIN TRAFFIC":"VOIE PRINCIPALE OCCUPÉE",
    "LEFT":"GAUCHE", "RIGHT":"DROITE", "CENTER":"CENTRE", "AHEAD":"DEVANT",
    "CHARGING":"EN CHARGE", "LIVE":"ACTIF", "NOW":"MAINTENANT",
    "OPEN":"LIBRE", "BLOCKED":"BARRÉ", "DODGE":"ÉVITE", "DODGE!":"ÉVITE !",
    "GRIP":"ADHÉRENCE", "SHUTTER":"HERSE", "ICE":"GLACE", "VENT":"BOUCHE",
    "GATE":"PORTE", "RARE":"RARE", "HOLD":"TIENS", "BOOST":"TURBO", "EDGE":"BORD"
}

const RARE_EFFECT_FR := {
    "turbo":"TURBO","spring":"SUPER SAUT","pulse":"ONDE DE CHOC",
    "stabilizer":"STABILISATEUR","slingshot":"ASPIRATION","aegis":"BOUCLIER"
}

const QUALIFICATION_TRACK_LABELS := ["Woodworks","Glacier","Forge"]

func _qualification_goal(target: Dictionary) -> String:
    return _race_words("TOP %d TO UNLOCK %s","TOP %d POUR DÉBLOQUER %s") % [
        int(target["target"]),QUALIFICATION_TRACK_LABELS[int(target["destination"])].to_upper()]

func _qualification_gap(target: Dictionary) -> String:
    var best := int(target["best"])
    var gap := int(target["gap"])
    if best <= 0 or gap <= 0:
        return ""
    var caption := _race_words("Best: #%d. Gain %d place.","Record : #%d. Gagne %d place.") if gap == 1 else (
        _race_words("Best: #%d. Gain %d places.","Record : #%d. Gagne %d places."))
    return caption % [best,gap]

func _race_words(en: String, fr: String) -> String:
    return fr if race_ui_fr else en

func _localize_live_cue(text: String) -> String:
    if not race_ui_fr or text.is_empty():
        return text
    if translated_cues.has(text):
        return translated_cues[text]
    if cue_phrase_matcher == null:
        cue_phrase_matcher = RegEx.new()
        var phrases := RACE_CUE_FR.keys()
        phrases.sort_custom(func(a: String, b: String) -> bool: return a.length() > b.length())
        for i in phrases.size():
            phrases[i] = str(phrases[i]).replace(".","\\.")
        cue_phrase_matcher.compile("(?<![A-Z])(?:"+ "|".join(PackedStringArray(phrases))+")(?![A-Z])")
    var chunks := PackedStringArray()
    var cursor := 0
    for hit: RegExMatch in cue_phrase_matcher.search_all(text):
        chunks.append(text.substr(cursor,hit.get_start()-cursor))
        chunks.append(RACE_CUE_FR[hit.get_string()])
        cursor = hit.get_end()
    var translated := text
    if not chunks.is_empty():
        chunks.append(text.substr(cursor))
        translated = "".join(chunks)
    # Dynamic forecast distances can generate unbounded keys. Keep only a
    # modest working set so held prompts do not repeatedly tokenize.
    if translated_cues.size() >= 96:
        translated_cues.clear()
    translated_cues[text] = translated
    return translated

func _localize_route_units(text: String) -> String:
    if route_unit_cache.has(text):
        return route_unit_cache[text]
    if route_unit_matcher == null:
        route_unit_matcher = RegEx.new()
        route_unit_matcher.compile("([0-9]+(?:[.][0-9]+)?)([ms])(?![A-Za-z])")
    var cursor := 0
    var segments := PackedStringArray()
    for hit: RegExMatch in route_unit_matcher.search_all(text):
        segments.append(text.substr(cursor,hit.get_start()-cursor))
        segments.append(hit.get_string(1).replace(".",",")+" "+hit.get_string(2))
        cursor = hit.get_end()
    segments.append(text.substr(cursor))
    var localized := "".join(segments)
    if route_unit_cache.size() >= 96:
        route_unit_cache.clear()
    route_unit_cache[text] = localized
    return localized
var bridge_approach_active := false
var woodworks_guide_label: Label
var woodworks_guide_seen := false
var woodworks_guide_active := false
var woodworks_steered := false
var woodworks_boosted := false
var position_feedback: Label
var race_moment_label: Label
var race_notification_backdrop: Panel
var speed_stripes: Array[ColorRect] = []
var speed_stripe_opacity := 0.0
var speed_streak_material: ShaderMaterial
var speed_streak_sent_pace := -1.0
var speed_streak_sent_shape := -1.0
var speed_streak_sent_room := -2
var speed_streak_phase := 0.0
var speed_streak_shape := 0.0
var moment_remaining := 0.0
var moment_priority := 0
var final_danger_active := false
var return_arm_warning := false
var overtake_count := 0
var overtake_chain_seconds := 0.0
var last_seen_rank := -1
var rank_toast_seconds := 0.0
var toast_remaining := 0.0
const START_CARD_TINTS := [Color("#efc387"),Color("#a8e7ff"),Color("#ffb491")]
const START_CARD_TITLES := ["WOODWORKS","SWITCHBACK","GAUNTLET"]
var countdown_label: Label
var start_card_title: Label
var start_card_ticks: Control
var start_card_style: StyleBoxFlat
var start_card_count := 0
var start_card_go := false
var quiet_driving_hud := false
var start_card_ink := Color("#efc387")
var selected_name := ""
var select_buttons: Array[Button] = []
var selected_description: Label
var start_button: Button
var label_timer := 0.0
var touch_controls: Control
var sensitivity_button: Button
var hand_button: Button
var track_buttons: Array[Button] = []
var track_images: Array[TextureRect] = []
var track_card_labels: Array[Label] = []
var track_card_states: Array[Label] = []
var track_card_backdrops: Array[ColorRect] = []
var track_card_copy: Array[VBoxContainer] = []
var track_card_scrims: Array[ColorRect] = []
var track_card_names: Array[Label] = []
const TRACK_CARD_SCRIM = preload("res://shaders/circuit_card_scrim.gdshader")
const TRACK_CARD_IMAGES := [
    "res://assets/textures/circuit_woodworks.webp",
    "res://assets/textures/circuit_switchback.webp",
    "res://assets/textures/circuit_gauntlet.webp"]
const TRACK_CARD_COLORS := [Color("#efbd76"),Color("#98dceb"),Color("#f08e6d")]
var menu_race_button: Button
var menu_quick_race: Button
var menu_quick_race_info: Label
var menu_brand: PanelContainer
var menu_foil_material: ShaderMaterial
var menu_world_tag: Label
var menu_world_flavor: Label
const MENU_WORLD_ACCENTS := [Color("#ffcc83"),Color("#98e9ff"),Color("#ffa478")]
const MENU_WORLD_BACKS := [Color("#352423"),Color("#132d40"),Color("#392228")]
const MENU_WORLD_FLAVORS := ["TIMBER WORKSHOP","GLACIER PASS","EMBER FORGE"]
const MENU_WORLD_FLAVORS_FR := ["ATELIER DU BOIS","COL GLACÉ","FORGE ARDENTE"]

var menu_controls_hint: Label
var career_label: Label
var mastery_label: Label
var style_button: Button
var perk_scroll: ScrollContainer
var perk_panel: PanelContainer
var course_briefing
var briefing_title: Label
var course_strategy_label: Label
var briefing_notes: Label
var next_course_button: Button
var backup_layer: Control
var audio_settings_dialog: Control
var course_preparation: Control
var course_preparation_detail: Label
var course_preparation_opener: Control
var course_preparation_revision := 0
var audio_done_button: Button
var audio_settings_opener: Button
var menu_audio_button: Button
var audio_master_button: Button
var audio_music_slider: HSlider
var audio_effects_slider: HSlider
var audio_settings_status: Label
var audio_preview_button: Button
var audio_session_button: Button
var audio_preview_player: AudioStreamPlayer
var audio_pending_save := false
var backup_status: Label
var backup_input: TextEdit
var backup_confirm_button: Button
var backup_previous_button: Button
var pending_backup_code := ""
var backup_clipboard_revision := 0
var result_header: Label
var result_banner: PanelContainer
var result_badge: PanelContainer
var result_medal: Label
var result_rec_analysis: PanelContainer

var performance_actions: HBoxContainer
var copy_performance: Button
var compare_performance: Button
var performance_text := ""
var performance_copy_request := 0
var performance_report_dialog: Control
var performance_report_input: TextEdit
var sensitivity_index := 1
var left_handed := false
var reduced_motion := false
var reduced_motion_button: Button
var pause_motion_button: Button
const SENSITIVITIES := [0.70,1.0,1.35]

func attach_game(owner_game: Node3D) -> void:
    game = owner_game
    process_mode = Node.PROCESS_MODE_ALWAYS
    root = Control.new()
    root.name = "HUDRoot"
    root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(root)
    _build_menu()
    _build_skin_shop()
    _build_perks()
    _build_race_hud()
    _build_results()
    _build_duel_dialog()
    _build_pause_menu()
    _build_online_lobby()
    _build_online_leave_dialog()
    _build_backup_dialog()
    # This modal must cover both the main and paused-race menus.
    _build_audio_settings()
    _build_course_preparation()
    game.net.lobby_changed.connect(_lan_status_update)
    game.net.session_closed.connect(_online_session_closed)
    get_window().focus_exited.connect(_release_after_focus_loss)
    get_window().go_back_requested.connect(_system_back)
    _load_controls_config()
    if OS.has_feature("android"):
        get_window().size_changed.connect(_refresh_android_safe_area.call_deferred)
        get_window().focus_entered.connect(_refresh_android_safe_area.call_deferred)
        # Insets can arrive after the resize signal or change with system bars
        # while the render window keeps its size. No work on other platforms.
        var safe_refresh := Timer.new()
        safe_refresh.wait_time = 0.75
        safe_refresh.autostart = true
        safe_refresh.timeout.connect(_refresh_android_safe_area)
        add_child(safe_refresh)
        _refresh_android_safe_area.call_deferred()

func _refresh_android_safe_area() -> void:
    _apply_safe_area(Rect2(DisplayServer.get_display_safe_area()))

func _apply_safe_area(safe: Rect2) -> void:
    var view := get_window()
    var margins := HUD_SAFE_AREA.logical_margins(view.get_visible_rect(),safe,
        view.get_final_transform())
    if margins == _safe_margins:
        return
    _safe_margins = margins
    # A rotated or resized touch region cannot inherit a prior gesture.
    if is_instance_valid(touch_controls) and hud_layer.visible:
        touch_controls.release_all()
    _set_safe_offsets(root,margins)
    for control in _full_view_controls:
        if is_instance_valid(control):
            _set_safe_offsets(control,-margins)

func _keep_full_view(control: Control) -> void:
    _full_view_controls.append(control)
    _set_safe_offsets(control,-_safe_margins)

func _set_safe_offsets(control: Control, margins: Vector4) -> void:
    control.offset_left = margins.x
    control.offset_top = margins.y
    control.offset_right = -margins.z
    control.offset_bottom = -margins.w

func _surface(bg: Color, border: Color = Color(1,1,1,0.09), radius: int = 12) -> StyleBoxFlat:
    var style = StyleBoxFlat.new()
    style.bg_color = bg
    style.set_corner_radius_all(radius)
    style.border_color = border
    style.set_border_width_all(1)
    style.content_margin_left = 13
    style.content_margin_right = 13
    style.content_margin_top = 10
    style.content_margin_bottom = 10
    return style

func _text(value: String, size: int = 21, color: Color = TEXT) -> Label:
    var label = Label.new()
    label.text = value
    label.add_theme_font_override("font", FONT_HEAVY if size >= 23 else FONT_REGULAR)
    label.add_theme_font_size_override("font_size", size)
    label.add_theme_color_override("font_color", color)
    label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    return label

func _action(value: String, fill: Color = Color("#343947"), font_color: Color = TEXT, click_sound := true) -> Button:
    var button = Button.new()
    button.text = value
    button.custom_minimum_size = Vector2(0, 51)
    button.add_theme_font_override("font", FONT_HEAVY)
    button.add_theme_font_size_override("font_size", 23)
    button.add_theme_color_override("font_color", font_color)
    button.add_theme_color_override("font_hover_color", font_color)
    button.add_theme_color_override("font_pressed_color", font_color)
    # Distinct interactive states and a restrained inset highlight give the
    # mobile menu physical depth without blur or postprocessing passes.
    var normal_style := _surface(fill,fill.lightened(0.22),11)
    normal_style.border_width_bottom = 3
    normal_style.shadow_color = Color("#060c13",0.32)
    normal_style.shadow_size = 2
    var hover_style := _surface(fill.lightened(0.11),fill.lightened(0.36),11)
    hover_style.border_width_bottom = 3
    var pressed_style := _surface(fill.darkened(0.16),fill.lightened(0.12),11)
    pressed_style.border_width_top = 3
    pressed_style.border_width_bottom = 1
    button.add_theme_stylebox_override("normal",normal_style)
    button.add_theme_stylebox_override("hover",hover_style)
    button.add_theme_stylebox_override("pressed",pressed_style)
    button.add_theme_stylebox_override("disabled",_surface(fill.darkened(0.32)))
    button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
    if click_sound:
        button.pressed.connect(func(): game.audio.ui_click())
    return button

func _shade() -> ColorRect:
    var shade = ColorRect.new()
    shade.color = Color(0.035,0.025,0.030,0.60)
    shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    shade.mouse_filter = Control.MOUSE_FILTER_STOP
    _keep_full_view(shade)
    return shade

func _column(gap: int = 12) -> VBoxContainer:
    var col = VBoxContainer.new()
    col.add_theme_constant_override("separation", gap)
    return col

func _panel() -> PanelContainer:
    var panel = PanelContainer.new()
    var card := _surface(Color("#101b28",0.96),Color("#66869b",0.42),16)
    card.border_width_top = 2
    card.shadow_color = Color("#050a10",0.42)
    card.shadow_size = 5
    panel.add_theme_stylebox_override("panel",card)
    return panel

func _build_menu() -> void:
    menu_layer = Control.new()
    menu_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root.add_child(menu_layer)
    var dark = ColorRect.new()
    dark.color = Color("#07101b",0.33)
    dark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var stage_grade := ShaderMaterial.new()
    stage_grade.shader = preload("res://shaders/menu_stage_scrim.gdshader")
    dark.material = stage_grade
    menu_layer.add_child(dark)
    online_recovery_banner = PanelContainer.new()
    online_recovery_banner.name = "OnlineRecoveryNotice"
    online_recovery_banner.anchor_left = 0.075
    online_recovery_banner.anchor_right = 0.925
    online_recovery_banner.anchor_top = 0.024
    online_recovery_banner.anchor_bottom = 0.093
    online_recovery_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var recovery_style := _surface(Color("#211b24",0.97),Color("#ffb480"),9)
    recovery_style.border_width_left = 5
    recovery_style.content_margin_top = 5
    recovery_style.content_margin_bottom = 5
    online_recovery_banner.add_theme_stylebox_override("panel",recovery_style)
    online_recovery_text = _text("",18,Color("#fff3e7"))
    online_recovery_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    online_recovery_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    online_recovery_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
    online_recovery_text.autowrap_mode = TextServer.AUTOWRAP_OFF
    online_recovery_text.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
    online_recovery_banner.add_child(online_recovery_text)
    online_recovery_banner.hide()
    menu_layer.add_child(online_recovery_banner)
    var panel = _panel()
    panel.anchor_left = 0.032
    panel.anchor_top = 0.115
    panel.anchor_right = 0.45
    panel.anchor_bottom = 0.735
    menu_layer.add_child(panel)
    var col = _column(9)
    panel.add_child(col)
    # Screen-printed, circuit-tinted identity plate. The world preview
    # outside this panel remains live; nothing here steals gestures.
    menu_brand = PanelContainer.new()
    menu_brand.name = "CircuitIdentityPlate"
    menu_brand.mouse_filter = Control.MOUSE_FILTER_IGNORE
    col.add_child(menu_brand)
    # Covers the existing plate but stays out of the layout and hit tests.
    var stamped := ColorRect.new()
    stamped.name = "CircuitFoil"
    stamped.mouse_filter = Control.MOUSE_FILTER_IGNORE
    menu_foil_material = ShaderMaterial.new()
    menu_foil_material.shader = preload("res://shaders/menu_identity_foil.gdshader")
    stamped.material = menu_foil_material
    # The outer insert follows the plate margins; its decorative child
    # stays outside the text flow and does not change the plate minimum.
    var insert := Control.new()
    insert.mouse_filter = Control.MOUSE_FILTER_IGNORE
    menu_brand.add_child(insert)
    insert.add_child(stamped)
    stamped.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    var brand_column := _column(2)
    brand_column.mouse_filter = Control.MOUSE_FILTER_IGNORE
    menu_brand.add_child(brand_column)
    var edition := _text("LOST TRACKS  /  30-MARBLE RACING",16,ORANGE)
    edition.name = "MarbleRaceEdition"
    edition.mouse_filter = Control.MOUSE_FILTER_IGNORE
    brand_column.add_child(edition)
    var title := _text("MARBLE RACE",58,Color("#fff6e8"))
    title.name = "MarbleRaceWordmark"
    title.mouse_filter = Control.MOUSE_FILTER_IGNORE
    title.add_theme_color_override("font_shadow_color",Color("#080b15",0.9))
    title.add_theme_constant_override("shadow_offset_x",2)
    title.add_theme_constant_override("shadow_offset_y",3)
    brand_column.add_child(title)
    var tag_row := HBoxContainer.new()
    tag_row.add_theme_constant_override("separation",8)
    tag_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
    brand_column.add_child(tag_row)
    menu_world_tag = _text("",18)
    menu_world_tag.name = "MenuCircuitIdentity"
    menu_world_tag.autowrap_mode = TextServer.AUTOWRAP_OFF
    menu_world_tag.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    menu_world_tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
    tag_row.add_child(menu_world_tag)
    menu_world_flavor = _text("",16,Color("#dbe8f6"))
    menu_world_flavor.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    menu_world_flavor.autowrap_mode = TextServer.AUTOWRAP_OFF
    menu_world_flavor.mouse_filter = Control.MOUSE_FILTER_IGNORE
    tag_row.add_child(menu_world_flavor)
    col.add_child(_text(_race_words("3 worlds  ·  9 layouts  ·  Master the shortcuts",
        "3 univers  ·  9 tracés  ·  Maîtrise les raccourcis"),18,DIM))
    var start_row := HBoxContainer.new()
    start_row.add_theme_constant_override("separation",8)
    menu_quick_race = _action(_race_words("RACE NOW","COURIR"),ORANGE,Color("#2a1b13"))
    menu_quick_race.name = "QuickRaceFromMenu"
    menu_quick_race.custom_minimum_size.y = 64
    menu_quick_race.add_theme_font_size_override("font_size",25)
    menu_quick_race.add_theme_constant_override("h_separation",10)
    menu_quick_race.add_theme_constant_override("icon_max_width",23)
    var launch_icon := Image.new()
    if launch_icon.load_svg_from_string(
        '<svg xmlns="http://www.w3.org/2000/svg" width="23" height="23" viewBox="0 0 23 23"><path fill="#20191e" d="M7 3l13 8.5L7 20zM2 5h3v13H2z"/></svg>') == OK:
        menu_quick_race.icon = ImageTexture.create_from_image(launch_icon)
    menu_quick_race.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    menu_quick_race.pressed.connect(_quick_solo_race)
    start_row.add_child(menu_quick_race)
    menu_race_button = _action(_race_words("SETUP","PRÉPARER"),Color("#414955"))
    menu_race_button.name = "SelectedCircuitRace"
    menu_race_button.custom_minimum_size.y = 64
    menu_race_button.add_theme_font_size_override("font_size",17)
    menu_race_button.pressed.connect(show_perks)
    start_row.add_child(menu_race_button)
    var duel := _action(_race_words("DUEL CODE","CODE DUEL"),Color("#375d63"))
    duel.name = "OpenFriendDuel"
    duel.add_theme_font_size_override("font_size",17)
    duel.pressed.connect(_open_duel_dialog.bind(false))
    start_row.add_child(duel)
    col.add_child(start_row)
    menu_quick_race_info = _text("",16,DIM)
    menu_quick_race_info.name = "QuickRaceCircuitAndPerk"
    col.add_child(menu_quick_race_info)
    var wifi := _action(_race_words("INTERNET MULTIPLAYER  →","MULTIJOUEUR EN LIGNE  →"),Color("#375d63"))
    wifi.name = "WifiMultiplayer"
    wifi.custom_minimum_size.y = 47
    wifi.add_theme_font_size_override("font_size",20)
    wifi.pressed.connect(show_online_lobby)
    col.add_child(wifi)
    menu_controls_hint = _text("",16,DIM)
    menu_controls_hint.name = "CurrentTouchLayoutHint"
    col.add_child(menu_controls_hint)
    _refresh_menu_controls_hint()
    menu_audio_button = _action(_audio_menu_caption(),Color("#292e39"))
    menu_audio_button.name = "SoundPreference"
    menu_audio_button.accessibility_name = menu_audio_button.text
    menu_audio_button.custom_minimum_size.y = 42
    menu_audio_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    menu_audio_button.add_theme_font_size_override("font_size",17)
    menu_audio_button.pressed.connect(_show_audio_settings.bind(menu_audio_button))
    var feedback_row := HBoxContainer.new()
    feedback_row.add_theme_constant_override("separation",8)
    feedback_row.add_child(menu_audio_button)
    var haptics := _action(_setting_toggle("VIBRATION","VIBRATION",game.audio.haptics_enabled),Color("#292e39"))
    haptics.accessibility_name = haptics.text
    haptics.name = "VibrationPreference"
    haptics.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    haptics.custom_minimum_size.y = 42
    haptics.add_theme_font_size_override("font_size",17)
    haptics.pressed.connect(func():
        _set_setting_caption(haptics,_setting_toggle("VIBRATION","VIBRATION",game.audio.toggle_haptics())))
    feedback_row.add_child(haptics)
    reduced_motion_button = _action(_motion_preference_text(),Color("#292e39"))
    reduced_motion_button.name = "ReducedMotionPreference"
    reduced_motion_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    reduced_motion_button.custom_minimum_size.y = 42
    reduced_motion_button.add_theme_font_size_override("font_size",17)
    reduced_motion_button.tooltip_text = _calm_camera_hint()
    reduced_motion_button.accessibility_name = reduced_motion_button.text
    reduced_motion_button.pressed.connect(_toggle_reduced_motion)
    feedback_row.add_child(reduced_motion_button)
    col.add_child(feedback_row)
    _build_track_picker()
    var options := GridContainer.new()
    options.name = "MenuOptions"
    options.columns = 3
    options.anchor_left = 0.475
    options.anchor_right = 0.972
    options.anchor_top = 0.825
    options.anchor_bottom = 0.982
    options.add_theme_constant_override("h_separation",10)
    options.add_theme_constant_override("v_separation",8)
    menu_layer.add_child(options)

    var skins_button := _action(_race_words("EXCLUSIVE SKINS  ✦","BILLES EXCLUSIVES  ✦"),Color("#513c75"))
    skins_button.name = "ExclusiveTemporarySkins"
    skins_button.pressed.connect(show_skin_shop)
    var backup_button := _action(_race_words("SAVE / RESTORE  ↗","SAUVEGARDE  ↗"),Color("#42535a"))
    backup_button.name = "SaveRestore"
    backup_button.pressed.connect(show_backup_dialog)

    var option_fill := Color(0.13,0.18,0.22,0.86)
    sensitivity_button = _action(_steering_caption(),option_fill)
    sensitivity_button.name = "SteeringPreference"
    sensitivity_button.pressed.connect(_sensitivity_pressed)
    hand_button = _action(_hand_caption(),option_fill)
    hand_button.name = "HandednessPreference"
    hand_button.pressed.connect(_hand_pressed)
    quality_button = _action(_quality_caption(),option_fill)
    quality_button.name = "GraphicsPreference"
    quality_button.pressed.connect(func():
        game.set_graphics_quality((game.graphics_setting+1)%4)
        _set_setting_caption(quality_button,_quality_caption())
    )
    fps_button = _action(_setting_toggle("FPS DISPLAY","AFFICHER FPS",game.show_fps),option_fill)
    fps_button.name = "FrameRatePreference"
    fps_button.pressed.connect(func():
        _set_setting_caption(fps_button,_setting_toggle("FPS DISPLAY","AFFICHER FPS",game.toggle_fps_overlay()))
    )
    for button: Button in [skins_button,backup_button,sensitivity_button,
            hand_button,quality_button,fps_button]:
        button.accessibility_name = button.text
        button.add_theme_font_size_override("font_size",17)
        button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        button.size_flags_vertical = Control.SIZE_EXPAND_FILL
        options.add_child(button)

func _refresh_menu_identity() -> void:
    var track := clampi(int(game.selected_track),0,MENU_WORLD_ACCENTS.size()-1)
    var accent: Color = MENU_WORLD_ACCENTS[track]
    var back: Color = MENU_WORLD_BACKS[track]
    var plate := _surface(back,accent.darkened(0.35),12)
    plate.border_width_left = 5
    plate.content_margin_left = 15
    plate.content_margin_right = 13
    plate.content_margin_top = 8
    plate.content_margin_bottom = 9
    menu_brand.add_theme_stylebox_override("panel",plate)
    menu_foil_material.set_shader_parameter("metal",accent)
    menu_foil_material.set_shader_parameter("ink",back)
    menu_foil_material.set_shader_parameter("circuit",track)
    menu_world_tag.text = "%02d  /  %s" % [track+1,game.TRACK_NAMES[track]]
    menu_world_tag.add_theme_color_override("font_color",accent)
    menu_world_flavor.text = MENU_WORLD_FLAVORS_FR[track] if race_ui_fr else MENU_WORLD_FLAVORS[track]
    var variants: Array[Color] = [accent,accent.lightened(0.16),accent.darkened(0.15)]
    var states := ["normal","hover","pressed"]
    for i in range(states.size()):
        var face := _surface(variants[i],variants[i].lightened(0.25),11)
        face.content_margin_left = 11
        face.content_margin_right = 11
        face.border_width_bottom = 4 if i != 2 else 1
        face.border_width_top = 1 if i != 2 else 4
        face.shadow_color = Color("#17101a",0.44)
        face.shadow_size = 3 if i != 2 else 0
        menu_quick_race.add_theme_stylebox_override(states[i],face)
    var focus := _surface(Color.TRANSPARENT,Color("#fffdf4"),11)
    focus.set_border_width_all(3)
    menu_quick_race.add_theme_stylebox_override("focus",focus)

func _style_duel_dialog(dialog: ConfirmationDialog) -> void:
    var inherited := dialog.get_theme_stylebox("panel","AcceptDialog")
    if inherited is StyleBoxFlat:
        var panel := inherited.duplicate() as StyleBoxFlat
        panel.bg_color = Color("#13202f")
        panel.border_color = Color("#628797")
        dialog.add_theme_stylebox_override("panel",panel)

func _audio_menu_caption() -> String:
    if game.audio.enabled:
        return _race_words("AUDIO","AUDIO")
    return _race_words("AUDIO: MUTED","AUDIO : MUET")

func _build_audio_settings() -> void:
    # Keep Android and desktop on one in-game input surface. Embedded
    # windows can resize or route Back differently across render backends.
    audio_settings_dialog = Control.new()
    audio_settings_dialog.name = "AudioSettingsDialog"
    audio_settings_dialog.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root.add_child(audio_settings_dialog)
    audio_settings_dialog.add_child(_shade())
    var panel := _panel()
    panel.anchor_left = 0.5
    panel.anchor_right = 0.5
    panel.anchor_top = 0.5
    panel.anchor_bottom = 0.5
    panel.offset_left = -241
    panel.offset_right = 241
    panel.offset_top = -191
    panel.offset_bottom = 191
    audio_settings_dialog.add_child(panel)
    var content := _column(6)
    panel.add_child(content)
    var title := _text(_race_words("AUDIO MIX","RÉGLAGES AUDIO"),28,ORANGE)
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title.autowrap_mode = TextServer.AUTOWRAP_OFF
    content.add_child(title)
    audio_master_button = _action(_setting_toggle("ALL SOUND","TOUT LE SON",game.audio.enabled),
        Color("#42615f"))
    audio_master_button.name = "AudioMasterPreference"
    audio_master_button.custom_minimum_size.y = 48
    audio_master_button.pressed.connect(func():
        game.audio.toggle_sound(false)
        audio_pending_save = true
        _refresh_audio_controls()
    )
    content.add_child(audio_master_button)
    audio_music_slider = _audio_slider(content,"MusicVolume",_race_words("Music","Musique"),
        int(game.audio.music_percent))
    audio_effects_slider = _audio_slider(content,"EffectsVolume",_race_words("Game sounds","Sons du jeu"),
        int(game.audio.effects_percent))
    audio_settings_status = _text(_race_words(
        "Game sounds include impacts and danger alerts.",
        "Les sons du jeu incluent les chocs et les alertes."),16,DIM)
    audio_settings_status.autowrap_mode = TextServer.AUTOWRAP_OFF
    audio_settings_status.custom_minimum_size.y = 34
    content.add_child(audio_settings_status)
    audio_preview_button = _action(_race_words("PLAY A DANGER ALERT","ÉCOUTER UNE ALERTE"),
        Color("#353f57"),TEXT,false)
    audio_preview_button.name = "AudioAlertPreview"
    audio_preview_button.custom_minimum_size.y = 42
    audio_preview_button.accessibility_name = audio_preview_button.text
    audio_preview_player = AudioStreamPlayer.new()
    audio_preview_player.name = "SettingsAlertPreviewPlayer"
    audio_preview_player.bus = game.audio.EFFECTS_BUS
    audio_preview_player.volume_db = -14.0
    audio_preview_player.process_mode = Node.PROCESS_MODE_ALWAYS
    audio_settings_dialog.add_child(audio_preview_player)
    audio_preview_button.pressed.connect(_preview_audio_alert)
    content.add_child(audio_preview_button)
    var actions := HBoxContainer.new()
    content.add_child(actions)
    audio_session_button = _action(_race_words("SESSION ONLY","POUR CETTE SESSION"),Color("#353f57"))
    audio_session_button.name = "AudioSessionOnly"
    audio_session_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    audio_session_button.accessibility_name = audio_session_button.text
    audio_session_button.pressed.connect(_dismiss_audio_settings)
    actions.add_child(audio_session_button)
    audio_session_button.hide()
    audio_done_button = _action(_race_words("DONE","TERMINÉ"),Color("#42615f"))
    audio_done_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    audio_done_button.name = "CloseAudioSettings"
    audio_done_button.accessibility_name = audio_done_button.text
    audio_done_button.pressed.connect(_close_audio_settings)
    actions.add_child(audio_done_button)
    audio_settings_dialog.hide()

func _audio_settings_focus_order() -> void:
    var controls: Array[Control] = [audio_master_button,audio_music_slider,audio_effects_slider]
    if not audio_preview_button.disabled:
        controls.append(audio_preview_button)
    if audio_session_button.visible:
        controls.append(audio_session_button)
    controls.append(audio_done_button)
    for i in range(controls.size()):
        controls[i].focus_next = controls[i].get_path_to(controls[(i+1)%controls.size()])
        controls[i].focus_previous = controls[i].get_path_to(controls[posmod(i-1,controls.size())])

func _preview_audio_alert() -> void:
    if not audio_settings_dialog.visible or audio_preview_button.disabled:
        return
    audio_preview_player.stop()
    audio_preview_player.stream = game.audio.settings_alert_sample()
    audio_preview_player.play()

func _audio_slider(content: VBoxContainer, slider_name: String, caption: String, value: int) -> HSlider:
    var headline := _text("%s : %d%%" % [caption,value],19)
    headline.autowrap_mode = TextServer.AUTOWRAP_OFF
    content.add_child(headline)
    var slider := HSlider.new()
    slider.name = slider_name
    slider.min_value = 0.0
    slider.max_value = 100.0
    slider.step = 5.0
    slider.value = value
    slider.custom_minimum_size.y = 49
    slider.accessibility_name = caption
    slider.value_changed.connect(func(level: float):
        headline.text = "%s : %d%%" % [caption,int(level)]
        game.audio.set_audio_levels(int(audio_music_slider.value),int(audio_effects_slider.value))
        audio_pending_save = true
        _refresh_audio_controls()
    )
    content.add_child(slider)
    return slider

func _refresh_audio_controls() -> void:
    _set_setting_caption(audio_master_button,
        _setting_toggle("ALL SOUND","TOUT LE SON",game.audio.enabled))
    _set_setting_caption(menu_audio_button,_audio_menu_caption())
    _set_setting_caption(pause_audio_button,_audio_menu_caption())
    audio_preview_button.disabled = not game.audio.enabled or game.audio.effects_percent <= 0
    if audio_preview_button.disabled:
        audio_preview_player.stop()
    _audio_settings_focus_order()

func _show_audio_settings(opener: Button) -> void:
    if not opener.is_visible_in_tree() or audio_settings_dialog.visible:
        return
    audio_settings_opener = opener
    audio_session_button.hide()
    audio_done_button.text = _race_words("DONE","TERMINÉ")
    audio_done_button.accessibility_name = audio_done_button.text
    _refresh_audio_controls()
    audio_settings_status.text = _race_words(
        "Game sounds include impacts and danger alerts.",
        "Les sons du jeu incluent les chocs et les alertes.")
    audio_settings_dialog.show()
    audio_master_button.grab_focus()

func _close_audio_settings() -> void:
    if audio_pending_save and game.audio.save_audio_levels() != OK:
        audio_settings_status.text = _race_words("Audio not saved. Retry or keep it for this session.",
            "Son non enregistré. Réessaie ou garde-le pour cette session.")
        audio_session_button.show()
        audio_done_button.text = _race_words("RETRY","RÉESSAYER")
        audio_done_button.accessibility_name = audio_done_button.text
        _audio_settings_focus_order()
        audio_done_button.grab_focus()
        return
    audio_pending_save = false
    _dismiss_audio_settings()

func _back_audio_settings() -> void:
    # Back saves as usual. If a failure was already presented, it works
    # as a way out rather than trapping the player in the same modal.
    if audio_session_button.visible:
        _dismiss_audio_settings()
    else:
        _close_audio_settings()

func _dismiss_audio_settings() -> void:
    audio_preview_player.stop()
    audio_settings_dialog.hide()
    if is_instance_valid(audio_settings_opener) and audio_settings_opener.is_visible_in_tree():
        audio_settings_opener.grab_focus()
    audio_settings_opener = null

func _build_duel_dialog() -> void:
    duel_dialog = ConfirmationDialog.new()
    duel_dialog.title = _race_words("Friend time challenge","Défi chrono entre amis")
    _style_duel_dialog(duel_dialog)
    duel_dialog.dialog_hide_on_ok = false
    duel_dialog.confirmed.connect(_duel_confirm)
    duel_dialog.get_cancel_button().text = _race_words("CLOSE","FERMER")
    duel_dialog.get_cancel_button().custom_minimum_size = Vector2(90,44)
    duel_dialog.get_ok_button().custom_minimum_size = Vector2(132,44)
    duel_extra_button = duel_dialog.add_button(_race_words("PASTE","COLLER"),true,"duel_extra")
    duel_extra_button.custom_minimum_size = Vector2(102,44)
    duel_card_button = duel_dialog.add_button(_race_words("IMAGE CARD","CARTE PNG"),false,"duel_card")
    duel_card_button.name = "OpenDuelImageCard"
    duel_card_button.custom_minimum_size = Vector2(102,44)
    duel_card_button.hide()
    duel_forget_button = duel_dialog.add_button(_race_words("FORGET","OUBLIER"),false,"duel_forget")
    duel_forget_button.custom_minimum_size = Vector2(90,44)
    duel_dialog.custom_action.connect(func(action: StringName):
        if action == &"duel_extra":
            _duel_extra()
        elif action == &"duel_card":
            _open_duel_card()
        elif action == &"duel_forget":
            _confirm_forget_duel())
    duel_dialog.visibility_changed.connect(func():
        if not duel_dialog.visible:
            duel_clipboard_revision += 1
            _cancel_forget_duel())
    add_child(duel_dialog)
    var content := _column(10)
    content.custom_minimum_size = Vector2(480,122)
    duel_dialog.add_child(content)
    duel_caption = _text("",17,DIM)
    duel_caption.autowrap_mode = TextServer.AUTOWRAP_OFF
    content.add_child(duel_caption)
    duel_input = LineEdit.new()
    duel_input.name = "FriendDuelCode"
    duel_input.max_length = 480
    duel_input.placeholder_text = _race_words("Paste a duel code","Colle un code duel")
    duel_input.custom_minimum_size.y = 44
    duel_input.text_changed.connect(_refresh_duel_preview)
    duel_input.text_submitted.connect(func(_value: String): _duel_confirm())
    var input_row := HBoxContainer.new()
    input_row.add_theme_constant_override("separation",8)
    content.add_child(input_row)
    duel_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    input_row.add_child(duel_input)
    duel_new_code_button = _action(_race_words("NEW CODE","NOUVEAU CODE"))
    duel_new_code_button.name = "NewDuelInput"
    duel_new_code_button.add_theme_font_size_override("font_size",17)
    duel_new_code_button.custom_minimum_size = Vector2(115,44)
    duel_new_code_button.tooltip_text = _race_words("Clear this field only. Keep the saved duel.",
        "Vide seulement le champ, sans effacer le duel enregistré.")
    duel_new_code_button.accessibility_name = duel_new_code_button.tooltip_text
    duel_new_code_button.pressed.connect(func():
        if duel_copy_mode or not duel_dialog.visible:
            return
        duel_input.clear()
        _refresh_duel_preview("")
        duel_input.grab_focus())
    input_row.add_child(duel_new_code_button)
    duel_recent_button = MenuButton.new()
    duel_recent_button.name = "RecentFriendDuels"
    duel_recent_button.text = _race_words("RECENT DUELS ▾","DUELS RÉCENTS ▾")
    duel_recent_button.flat = false
    duel_recent_button.custom_minimum_size.y = 44
    duel_recent_button.tooltip_text = _race_words("Open one of your eight most recent duels.",
        "Ouvre l’un de tes huit derniers duels.")
    duel_recent_button.add_theme_stylebox_override("normal",_surface(
        Color("#1c3043"),Color("#48617a"),8))
    duel_recent_button.add_theme_stylebox_override("hover",_surface(
        Color("#29455d"),Color("#7fa2b8"),8))
    duel_recent_button.add_theme_stylebox_override("pressed",_surface(
        Color("#29455d"),Color("#d5a35f"),8))
    var recent_popup := duel_recent_button.get_popup()
    recent_popup.add_theme_stylebox_override("panel",_surface(
        Color("#142230"),Color("#56758a"),8))
    recent_popup.add_theme_stylebox_override("hover",_surface(
        Color("#2a4256"),Color("#536e82"),4))
    recent_popup.add_theme_color_override("font_color",Color("#edf3ff"))
    recent_popup.add_theme_color_override("font_hover_color",Color("#fff3d4"))
    recent_popup.id_pressed.connect(_select_recent_duel)
    duel_recent_button.hide()
    content.add_child(duel_recent_button)
    _build_duel_card_dialog()

func _select_recent_duel(index: int) -> void:
    if duel_copy_mode or not duel_dialog.visible or index < 0 or index >= duel_recent_codes.size():
        return
    duel_input.text = duel_recent_codes[index]
    _refresh_duel_preview(duel_input.text)

func _refresh_recent_duels() -> void:
    duel_recent_codes = game.friend_duel_slot.recent_codes()
    duel_recent_button.visible = not duel_copy_mode and duel_recent_codes.size() > 1
    if not duel_recent_button.visible:
        return
    var popup := duel_recent_button.get_popup()
    popup.clear()
    for i in duel_recent_codes.size():
        var token := duel_recent_codes[i]
        var target := RACE_CHALLENGE.parse(token)
        if target.is_empty():
            continue
        var compatibility := str(target.get("compatibility",""))
        var label := _race_words("%s / L%d","%s / T%d") % [
            game.TRACK_NAMES[int(target["track"])],int(target["layout"])+1]
        if compatibility == "current":
            var times: PackedInt32Array = target["targets"]
            label += _race_words(" · %.3f s to beat"," · %.3f s à battre") % (float(times[-1])/1000.0)
            var personal: int = game.friend_duel_slot.remembered_best(token)
            if personal > 0:
                label += _race_words(" · PB %.3f s"," · Record %.3f s") % (float(personal)/1000.0)
        elif compatibility == "legacy":
            label += _race_words(" · Practice only"," · Entraînement seul")
        else:
            label += _race_words(" · Other version"," · Autre version")
        label += " · " + _prep_perk_name(RACE_CHALLENGE.PERKS.find(target["perk"]))
        popup.add_item(label,i)

func _cancel_forget_duel() -> void:
    if duel_forget_pending.is_empty():
        return
    duel_forget_pending = ""
    duel_forget_revision += 1
    duel_forget_button.text = _race_words("FORGET","OUBLIER")
    duel_forget_button.disabled = false

func _confirm_forget_duel() -> void:
    if not duel_dialog.visible or duel_copy_mode or not duel_forget_button.visible:
        return
    var canonical := RACE_CHALLENGE.extract_code(duel_input.text)
    if canonical.is_empty() or not duel_recent_codes.has(canonical):
        _refresh_duel_preview(duel_input.text)
        return
    if duel_forget_pending != canonical:
        duel_forget_pending = canonical
        duel_forget_revision += 1
        var revision := duel_forget_revision
        duel_forget_after_ms = Time.get_ticks_msec()+350
        duel_forget_button.text = _race_words("DELETE","EFFACER")
        duel_forget_button.disabled = true
        duel_caption.text = _race_words("Delete this duel and its best time?\nChoose Delete, or Close to keep it.",
            "Effacer ce duel et son record ?\nChoisis Effacer, ou Fermer pour le garder.")
        # A double tap on Forget must never become permission to delete.
        while revision == duel_forget_revision and Time.get_ticks_msec() < duel_forget_after_ms:
            await get_tree().create_timer(0.10).timeout
        if revision == duel_forget_revision and duel_dialog.visible:
            duel_forget_button.disabled = false
        return
    if duel_forget_button.disabled or Time.get_ticks_msec() < duel_forget_after_ms:
        return
    _cancel_forget_duel()
    if game.friend_duel_slot.forget(canonical):
        duel_input.text = game.friend_duel_slot.code
        _refresh_duel_preview(duel_input.text)
    else:
        duel_caption.text = _race_words("Could not remove this duel. Try again.",
            "Ce duel n’a pas pu être effacé. Réessaie.")

func _build_duel_card_dialog() -> void:
    duel_card_dialog = ConfirmationDialog.new()
    duel_card_dialog.name = "DuelImageCard"
    duel_card_dialog.title = _race_words("Offline duel card","Carte de duel hors ligne")
    _style_duel_dialog(duel_card_dialog)
    duel_card_dialog.dialog_hide_on_ok = false
    duel_card_dialog.ok_button_text = _race_words("SAVE PNG","ENREGISTRER")
    duel_card_dialog.get_ok_button().custom_minimum_size = Vector2(112,44)
    duel_card_dialog.get_ok_button().disabled = true
    duel_card_dialog.get_cancel_button().text = _race_words("BACK","RETOUR")
    duel_card_dialog.get_cancel_button().custom_minimum_size = Vector2(98,44)
    duel_card_dialog.confirmed.connect(_save_duel_card)
    add_child(duel_card_dialog)
    var row := HBoxContainer.new()
    row.custom_minimum_size = Vector2(480,380)
    row.add_theme_constant_override("separation",19)
    duel_card_dialog.add_child(row)
    duel_card_art = TextureRect.new()
    duel_card_art.name = "DuelCardPreview"
    duel_card_art.custom_minimum_size = Vector2(214,380)
    duel_card_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    duel_card_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    duel_card_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
    row.add_child(duel_card_art)
    var information := _column(12)
    information.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    information.custom_minimum_size.x = 244
    information.alignment = BoxContainer.ALIGNMENT_CENTER
    row.add_child(information)
    var title := _text(_race_words("CHALLENGE CARD","CARTE DE DÉFI"),25)
    title.autowrap_mode = TextServer.AUTOWRAP_OFF
    information.add_child(title)
    var how := _text(_race_words(
        "Save a vertical 1080 × 1920 PNG.\nScan with the phone’s QR reader,\nthen paste the code in Marble Race.",
        "Enregistre le PNG 1080 × 1920.\nLis le QR avec ton téléphone,\npuis colle le code dans Marble Race."),17,DIM)
    how.autowrap_mode = TextServer.AUTOWRAP_OFF
    information.add_child(how)
    duel_card_status = _text("",17,Color("#a8e8d8"))
    duel_card_status.autowrap_mode = TextServer.AUTOWRAP_OFF
    duel_card_status.clip_text = true
    duel_card_status.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
    duel_card_status.name = "DuelCardStatus"
    information.add_child(duel_card_status)
    duel_card_dialog.visibility_changed.connect(func():
        if not duel_card_dialog.visible:
            var previous := _duel_card_code
            _duel_card_revision += 1
            _duel_card_code = ""
            duel_card_art.texture = null
            if not previous.is_empty():
                _return_to_duel_invite.call_deferred(previous)
    )

func _return_to_duel_invite(code: String) -> void:
    if code == game.friend_challenge_code() and not duel_dialog.visible and (
        not duel_card_dialog.visible and results_layer.visible):
        _open_duel_dialog(true)

func _open_duel_card() -> void:
    if not duel_dialog.visible or not duel_copy_mode or duel_card_dialog.visible:
        return
    var canonical := RACE_CHALLENGE.extract_code(duel_input.text)
    if canonical.is_empty() or canonical != game.friend_challenge_code():
        return
    _duel_card_revision += 1
    var revision := _duel_card_revision
    _duel_card_code = canonical
    duel_card_status.text = _race_words("Preparing preview…","Préparation de l’aperçu…")
    duel_card_dialog.get_ok_button().disabled = true
    # Godot allows only one exclusive child window. Exchange them instead
    # of putting the card behind/over the invite's still-exclusive popup.
    duel_dialog.hide()
    duel_card_dialog.popup_centered(Vector2i(520,442))
    var image := await DUEL_CARD.render(self,canonical,false,
        TranslationServer.get_locale().begins_with("fr"))
    if revision != _duel_card_revision or not duel_card_dialog.visible:
        return
    if image == null:
        duel_card_status.text = _race_words("Image unavailable.\nYou can still copy the invite.",
            "Image indisponible.\nTu peux copier l’invitation.")
        return
    duel_card_art.texture = ImageTexture.create_from_image(image)
    duel_card_status.text = _race_words("Ready to save.\nNothing has been sent.",
        "Prêt à enregistrer.\nRien n’a été envoyé.")
    duel_card_dialog.get_ok_button().disabled = false

func _save_duel_card() -> void:
    if not duel_card_dialog.visible or duel_card_dialog.get_ok_button().disabled or (
        _duel_card_code.is_empty() or _duel_card_code != game.friend_challenge_code()):
        return
    duel_card_dialog.get_ok_button().disabled = true
    duel_card_status.text = _race_words("Preparing PNG…","Préparation du PNG…")
    var revision := _duel_card_revision
    var canonical := _duel_card_code
    var image := await DUEL_CARD.render(self,canonical,true,
        TranslationServer.get_locale().begins_with("fr"))
    if revision != _duel_card_revision or not duel_card_dialog.visible:
        return
    var saved := DUEL_CARD_SAVE.save(image,canonical)
    if saved.is_empty():
        duel_card_status.text = _race_words("Could not save the image.\nYou can still copy the invite.",
            "Échec de l’enregistrement.\nTu peux copier l’invitation.")
        duel_card_dialog.get_ok_button().disabled = false
    else:
        duel_card_status.text = _race_words("Saved in Pictures / Marble Race.",
            "Enregistré dans Images / Marble Race.")
        duel_card_status.tooltip_text = str(saved["folder"])

func _open_duel_dialog(copy_mode: bool) -> void:
    var code: String = game.friend_challenge_code() if copy_mode else game.friend_duel_slot.code
    if copy_mode and code.is_empty():
        return
    duel_clipboard_revision += 1
    duel_copy_mode = copy_mode
    duel_input.editable = not copy_mode
    duel_input.text = code
    duel_dialog.ok_button_text = _race_words("COPY INVITE","COPIER L’INVITATION") if copy_mode else (
        _race_words("RACE THIS DUEL","LANCER LE DUEL"))
    duel_extra_button.text = _race_words("SHARE…","PARTAGER…") if copy_mode else _race_words("PASTE","COLLER")
    duel_extra_button.visible = (ANDROID_DUEL_SHARE.is_supported() if copy_mode
        else DisplayServer.has_feature(DisplayServer.FEATURE_CLIPBOARD))
    _refresh_duel_preview(code)
    duel_dialog.popup_centered(Vector2i(528,190))
    if not OS.has_feature("android") or copy_mode:
        duel_input.grab_focus()
    if copy_mode:
        duel_input.select_all()

func _refresh_duel_preview(value: String) -> void:
    _cancel_forget_duel()
    _refresh_recent_duels()
    var code := RACE_CHALLENGE.extract_code(value)
    var target := RACE_CHALLENGE.parse(code)
    var last_duel: bool = not duel_copy_mode and not code.is_empty() and code == game.friend_duel_slot.code
    var remembered := not duel_copy_mode and duel_recent_codes.has(code)
    duel_forget_button.visible = remembered
    duel_new_code_button.visible = not duel_copy_mode and not value.is_empty()
    var compatibility := str(target.get("compatibility",""))
    var current := compatibility == "current"
    var legacy := compatibility == "legacy"
    duel_card_button.visible = duel_copy_mode and current and (
        code == game.friend_challenge_code() and DisplayServer.get_name() != "headless")
    duel_dialog.get_ok_button().disabled = not current and (duel_copy_mode or not legacy)
    if not duel_copy_mode:
        if legacy:
            duel_dialog.ok_button_text = _race_words("PRACTICE","S’ENTRAÎNER")
        else:
            duel_dialog.ok_button_text = _race_words("REPLAY DUEL","REJOUER LE DUEL") if remembered else (
                _race_words("RACE THIS DUEL","LANCER LE DUEL"))
    if target.is_empty():
        duel_caption.text = (_race_words("Paste a friend's challenge. Your career stays unchanged.",
            "Colle le défi d’un ami. Ta carrière ne change pas.") if value.is_empty() else (
                _race_words("Code invalid.\nPaste one complete duel code or invitation.",
                    "Code invalide.\nColle un code duel complet ou une invitation.")))
        return
    if not current:
        if legacy:
            duel_caption.text = _race_words("%s / LAYOUT %d · %s\nOlder MR1 code: practice only.\nNo comparison or record.",
                "%s / TRACÉ %d · %s\nAncien code MR1 : entraînement seul.\nNi comparaison ni record.") % [
                    game.TRACK_NAMES[int(target["track"])],int(target["layout"])+1,
                    _prep_perk_name(RACE_CHALLENGE.PERKS.find(target["perk"]))]
        else:
            duel_caption.text = _race_words("This MR2 uses different race rules.\nAsk for a new code from this game version.",
                "Ce code MR2 utilise d’autres règles.\nDemande un nouveau code de cette version.")
        return
    var targets: PackedInt32Array = target["targets"]
    var note := _race_words("SEND THIS CODE TO A FRIEND","ENVOIE CE CODE À UN AMI") if duel_copy_mode else (
        _race_words("LAST DUEL","DERNIER DUEL") if last_duel else _race_words("OFFLINE DUEL","DUEL HORS LIGNE"))
    duel_caption.text = _race_words("%s  /  LAYOUT %d\nTIME TO BEAT: %.3fs  •  %s\n%s",
        "%s  /  TRACÉ %d\nTEMPS À BATTRE : %.3f s  •  %s\n%s") % [
        game.TRACK_NAMES[int(target["track"])],int(target["layout"])+1,
        float(targets[3])/1000.0,_prep_perk_name(RACE_CHALLENGE.PERKS.find(target["perk"])).to_upper(),note]
    var best: int = game.friend_duel_slot.remembered_best(code) if remembered else 0
    if best > 0:
        duel_caption.text += _race_words("  •  YOUR BEST %.3fs","  •  TON RECORD %.3f s") % (
            float(best)/1000.0)

func _duel_invitation(code: String) -> String:
    var target := RACE_CHALLENGE.parse(code)
    if target.get("compatibility","") != "current":
        return ""
    return RACE_CHALLENGE.invitation(code,game.TRACK_NAMES[int(target["track"])],
        TranslationServer.get_locale().begins_with("fr"))

func _duel_extra() -> void:
    if not duel_dialog.visible:
        return
    if duel_copy_mode:
        var message := _duel_invitation(RACE_CHALLENGE.extract_code(duel_input.text))
        if not ANDROID_DUEL_SHARE.open_chooser(message):
            duel_caption.text = _race_words("Sharing unavailable. Use COPY INVITE.",
                "Partage indisponible. Copie plutôt l’invitation.")
        return
    if not DisplayServer.has_feature(DisplayServer.FEATURE_CLIPBOARD):
        return
    var code := RACE_CHALLENGE.extract_code(DisplayServer.clipboard_get())
    if code.is_empty():
        duel_caption.text = _race_words("No valid duel in the clipboard.\nCopy a single invitation.",
            "Aucun duel valide dans le presse-papiers.\nCopie une seule invitation.")
        return
    duel_input.text = code
    _refresh_duel_preview(code)

func _duel_confirm() -> void:
    if not duel_dialog.visible or duel_dialog.get_ok_button().disabled:
        return
    var code := RACE_CHALLENGE.extract_code(duel_input.text)
    if code.is_empty():
        return
    var decoded := RACE_CHALLENGE.parse(code)
    var compatibility := str(decoded.get("compatibility",""))
    if duel_copy_mode:
        if compatibility == "current" and code == game.friend_challenge_code():
            _copy_duel_invite(code)
        return
    if compatibility not in ["current","legacy"]:
        return
    if game.start_friend_challenge(code):
        duel_dialog.hide()
    else:
        duel_caption.text = _race_words("Could not open or save this duel. Try again.",
            "Impossible d’ouvrir ou d’enregistrer ce duel. Réessaie.")

func _is_current_duel_copy(revision: int, code: String) -> bool:
    return revision == duel_clipboard_revision and duel_dialog.visible and duel_copy_mode and (
        code == RACE_CHALLENGE.extract_code(duel_input.text) and code == game.friend_challenge_code())

func _copy_duel_invite(code: String) -> void:
    var message := _duel_invitation(code)
    duel_clipboard_revision += 1
    var revision := duel_clipboard_revision
    var confirm := duel_dialog.get_ok_button()
    confirm.disabled = true
    if not message.is_empty() and DisplayServer.has_feature(DisplayServer.FEATURE_CLIPBOARD):
        DisplayServer.clipboard_set(message)
        # Android commits the clipboard write on its UI thread. A successful
        # immediate read is allowed, but a delayed write is also normal.
        var attempts := 4 if OS.has_feature("android") else 0
        if attempts > 0:
            duel_caption.text += _race_words("\nCOPYING…","\nCOPIE EN COURS…")
        for attempt in range(attempts+1):
            if attempt > 0:
                await get_tree().create_timer(0.15).timeout
            if not _is_current_duel_copy(revision,code):
                return
            if DisplayServer.clipboard_get() == message:
                _refresh_duel_preview(code)
                duel_caption.text += _race_words("\nINVITE COPIED","\nINVITATION COPIÉE")
                return
    if not _is_current_duel_copy(revision,code):
        return
    confirm.disabled = false
    duel_input.grab_focus()
    duel_input.select_all()
    duel_caption.text = _race_words("Clipboard not confirmed.\nSelect and copy the code manually.",
        "Copie non confirmée.\nSélectionne et copie le code manuellement.")

func _build_backup_dialog() -> void:
    # Large-touch-target modal for Android without storage permissions.
    backup_layer = Control.new()
    backup_layer.name = "CareerSaveRestoreDialog"
    backup_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root.add_child(backup_layer)
    backup_layer.add_child(_shade())
    var panel := _panel()
    panel.anchor_left = 0.15
    panel.anchor_right = 0.85
    panel.anchor_top = 0.075
    panel.anchor_bottom = 0.925
    backup_layer.add_child(panel)
    var col := _column(9)
    panel.add_child(col)
    var title := _text(_race_words("KEEP YOUR PROGRESS","GARDE TA PROGRESSION"),32,ORANGE)
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    col.add_child(title)
    var explainer := _text(_race_words(
        "Save your code in another app before uninstalling. A copy in the clipboard is not enough.\n"+
        "The code covers career progress and marble styles, not ghosts or settings.",
        "Garde ton code dans une autre application avant de désinstaller. Le presse-papiers seul ne suffit pas.\n"+
        "Le code contient la carrière et les apparences, pas les fantômes ni les réglages."),16,DIM)
    explainer.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    explainer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    col.add_child(explainer)
    backup_status = _text("",17,Color("#d1edd8"))
    backup_status.name = "TransferStatus"
    backup_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    backup_status.custom_minimum_size.y = 45
    col.add_child(backup_status)
    var tools_row := HBoxContainer.new()
    tools_row.add_theme_constant_override("separation",10)
    col.add_child(tools_row)
    var copy := _action(_race_words("1. COPY CAREER CODE","1. COPIER MON CODE"),Color("#527264"))
    copy.name = "CopyCareerCode"
    copy.custom_minimum_size.y = 53
    copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    copy.pressed.connect(_copy_backup_code)
    tools_row.add_child(copy)
    backup_previous_button = _action(_race_words("UNDO PREVIOUS IMPORT","ANNULER LE DERNIER IMPORT"),Color("#51596b"))
    backup_previous_button.name = "PreviewLastCareer"
    backup_previous_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    backup_previous_button.add_theme_font_size_override("font_size",17)
    backup_previous_button.custom_minimum_size.y = 53
    backup_previous_button.pressed.connect(_preview_previous_import)
    tools_row.add_child(backup_previous_button)
    backup_input = TextEdit.new()
    backup_input.name = "BackupPasteField"
    backup_input.placeholder_text = _race_words("Paste the exported MARBLE-CAREER-V1 code here",
        "Colle ici ton code MARBLE-CAREER-V1")
    backup_input.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
    backup_input.custom_minimum_size.y = 115
    backup_input.size_flags_vertical = Control.SIZE_EXPAND_FILL
    backup_input.add_theme_font_size_override("font_size",15)
    backup_input.text_changed.connect(_backup_entry_changed)
    col.add_child(backup_input)
    var preview := _action(_race_words("2. CHECK CODE BEFORE RESTORE","2. VÉRIFIER LE CODE"),Color("#45616f"))
    preview.name = "CheckCareerCode"
    preview.custom_minimum_size.y = 49
    preview.pressed.connect(_check_backup_code)
    col.add_child(preview)
    backup_confirm_button = _action(_race_words("3. CONFIRM REPLACE MY CAREER",
        "3. CONFIRMER LE REMPLACEMENT"),Color("#7a5145"))
    backup_confirm_button.name = "ConfirmRestoreCareer"
    backup_confirm_button.custom_minimum_size.y = 49
    backup_confirm_button.disabled = true
    backup_confirm_button.pressed.connect(_confirm_restore_backup)
    col.add_child(backup_confirm_button)
    var cancel := _action(_race_words("BACK TO MAIN MENU","RETOUR AU MENU"),Color("#323b49"))
    cancel.name = "CloseCareerTransfer"
    cancel.custom_minimum_size.y = 48
    cancel.pressed.connect(show_menu)
    col.add_child(cancel)
    backup_layer.visible = false

func show_backup_dialog() -> void:
    if game.net.is_active():
        return
    _hide_all()
    backup_layer.visible = true
    backup_previous_button.disabled = not FileAccess.file_exists(
        game.career.save_path+".before_import")
    backup_clipboard_revision += 1
    pending_backup_code = ""
    backup_confirm_button.disabled = true
    backup_input.text = ""
    backup_status.text = _race_words("CURRENT: %d RACES, %d FINISHES, %d / 9 MASTERY.",
        "CARRIÈRE ACTUELLE : %d COURSES, %d ARRIVÉES, %d / 9 OBJECTIFS.") % [
        game.career.starts,game.career.finishes,game.career.mastery_count()]

func _backup_entry_changed() -> void:
    backup_clipboard_revision += 1
    if pending_backup_code.is_empty() or backup_input.text.strip_edges() == pending_backup_code:
        return
    pending_backup_code = ""
    backup_confirm_button.disabled = true
    backup_status.text = _race_words("Code changed. Check it again before restoring.",
        "Le code a changé. Vérifie-le à nouveau avant de restaurer.")

func _copy_backup_code() -> void:
    pending_backup_code = ""
    backup_confirm_button.disabled = true
    backup_clipboard_revision += 1
    var revision := backup_clipboard_revision
    var data: Dictionary = CAREER_TRANSFER.export_career(game.career)
    if not bool(data.get("ok",false)):
        backup_status.text = _race_words(str(data.get("error","Export failed.")),
            "Impossible de produire un code de sauvegarde. Ne désinstalle pas le jeu.")
        return
    var code: String = str(data["code"])
    if DisplayServer.has_feature(DisplayServer.FEATURE_CLIPBOARD):
        DisplayServer.clipboard_set(code)
        var attempts := 4 if OS.has_feature("android") else 0
        for attempt in range(attempts+1):
            if attempt > 0:
                await get_tree().create_timer(0.15).timeout
            if revision != backup_clipboard_revision or not backup_layer.is_visible_in_tree():
                return
            if DisplayServer.clipboard_get() == code:
                backup_status.text = _race_words(
                    "CODE COPIED. Paste it in another app before uninstalling.",
                    "CODE COPIÉ. Colle-le dans une autre application avant de désinstaller.")
                return
    if revision != backup_clipboard_revision or not backup_layer.is_visible_in_tree():
        return
    backup_input.text = code
    backup_input.grab_focus()
    backup_input.select_all()
    backup_status.text = _race_words(
        "Copy not confirmed. Select and copy the code into another app before uninstalling.",
        "Copie non confirmée. Copie ce code dans une autre application avant de désinstaller.")

func _preview_previous_import() -> void:
    backup_clipboard_revision += 1
    var saved: Dictionary = CAREER_TRANSFER.preview_previous_career(game.career)
    if not bool(saved.get("ok",false)):
        backup_confirm_button.disabled = true
        pending_backup_code = ""
        backup_status.text = _race_words(str(saved.get("error","Previous save unavailable.")),
            "Aucune sauvegarde précédente utilisable.")
        return
    backup_input.text = str(saved["code"])
    _check_backup_code()

func _check_backup_code() -> void:
    backup_clipboard_revision += 1
    pending_backup_code = ""
    backup_confirm_button.disabled = true
    var code: String = backup_input.text.strip_edges()
    if code.is_empty() and DisplayServer.has_feature(DisplayServer.FEATURE_CLIPBOARD):
        code = DisplayServer.clipboard_get().strip_edges()
    var data: Dictionary = CAREER_TRANSFER.preview_code(code)
    if not bool(data.get("ok",false)):
        backup_status.text = _race_words(str(data.get("error","Invalid backup.")),
            "Code invalide. Colle le code de sauvegarde complet.")
        return
    # Always show the exact code under review, even for an implicit paste.
    backup_input.text = code
    pending_backup_code = code
    backup_status.text = _race_words(
        "BACKUP: %d RACES / %d FINISHES / %d STAMPS / %d REP\n"+
        "CURRENT: %d RACES. Confirm only if this is your intended save.",
        "SAUVEGARDE : %d COURSES / %d ARRIVÉES / %d OBJECTIFS / %d RÉP.\n"+
        "ACTUELLE : %d COURSES. Confirme seulement si c’est bien la sauvegarde voulue.") % [
            data["starts"],data["finishes"],data["mastery"],data["league"],
            game.career.starts]
    backup_confirm_button.disabled = false

func _confirm_restore_backup() -> void:
    if pending_backup_code.is_empty() or backup_confirm_button.disabled or not backup_layer.is_visible_in_tree():
        return
    # Guard the actual input in addition to the TextEdit signal: programmatic
    # changes and queued button presses cannot restore a stale preview.
    if backup_input.text.strip_edges() != pending_backup_code:
        _backup_entry_changed()
        return
    var result: Dictionary = CAREER_TRANSFER.restore_career(
        game.career,pending_backup_code)
    pending_backup_code = ""
    backup_confirm_button.disabled = true
    if not bool(result.get("ok",false)):
        backup_status.text = _race_words(str(result.get("error","Restore failed.")),
            "Restauration refusée pour protéger ta sauvegarde actuelle.")
        return
    backup_previous_button.disabled = false
    # The restored career may have fewer circuits unlocked.
    # Rebuild the main menu with a valid course, not a stale locked preview.
    if not game.career.is_unlocked(game.selected_track):
        game.set_track(0)
    backup_status.text = _race_words(
        "RESTORED: %d RACES / %d FINISHES / %d STAMPS.\n"+
        "Your previous career remains as a local rollback copy.",
        "RESTAURÉ : %d COURSES / %d ARRIVÉES / %d OBJECTIFS.\n"+
        "Ta carrière précédente reste disponible sur cet appareil.") % [
            result["starts"],result["finishes"],result["mastery"]]
    _refresh_career_menu()

func _track_card_line(value: String, font_size: int, color: Color = TEXT) -> Label:
    var line := _text(value,font_size,color)
    line.autowrap_mode = TextServer.AUTOWRAP_OFF
    line.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
    line.mouse_filter = Control.MOUSE_FILTER_IGNORE
    return line

func _build_track_picker() -> void:
    var panel := _panel()
    panel.name = "CircuitPicker"
    panel.anchor_left = 0.565
    panel.anchor_right = 0.972
    panel.anchor_top = 0.115
    panel.anchor_bottom = 0.685
    menu_layer.add_child(panel)
    var col := _column(6)
    panel.add_child(col)
    col.add_child(_track_card_line(_race_words("CHOOSE YOUR CIRCUIT","CHOISIS TON CIRCUIT"),23,ORANGE))
    var scrim_material := ShaderMaterial.new()
    scrim_material.shader = TRACK_CARD_SCRIM
    for i in range(game.TRACK_NAMES.size()):
        var tint: Color = TRACK_CARD_COLORS[i]
        var button := _action("",Color("#203142"))
        button.name = "CircuitCard%d" % (i+1)
        button.clip_contents = true
        button.custom_minimum_size.y = 76
        button.pressed.connect(_select_track.bind(i))
        col.add_child(button)
        track_buttons.append(button)
        var backdrop := ColorRect.new()
        backdrop.color = tint.darkened(0.7)
        backdrop.anchor_right = 0.38
        backdrop.anchor_bottom = 1.0
        backdrop.offset_left = 3
        backdrop.offset_top = 3
        backdrop.offset_bottom = -3
        backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
        button.add_child(backdrop)
        track_card_backdrops.append(backdrop)
        var photo := TextureRect.new()
        photo.name = "CircuitPhoto"
        photo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
        photo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
        photo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
        photo.mouse_filter = Control.MOUSE_FILTER_IGNORE
        if ResourceLoader.exists(TRACK_CARD_IMAGES[i],"Texture2D"):
            photo.texture = load(TRACK_CARD_IMAGES[i]) as Texture2D
        backdrop.add_child(photo)
        track_images.append(photo)
        var scrim := ColorRect.new()
        scrim.name = "CircuitPhotoScrim"
        scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
        scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
        scrim.material = scrim_material
        scrim.hide()
        backdrop.add_child(scrim)
        track_card_scrims.append(scrim)
        var number_plate := PanelContainer.new()
        number_plate.add_theme_stylebox_override("panel",_surface(Color("#111a27",0.9),Color(tint,0.70),5))
        number_plate.position = Vector2(6,5)
        number_plate.custom_minimum_size = Vector2(31,22)
        number_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
        backdrop.add_child(number_plate)
        var number_style := number_plate.get_theme_stylebox("panel") as StyleBoxFlat
        number_style.content_margin_left = 6
        number_style.content_margin_right = 6
        number_style.content_margin_top = 1
        number_style.content_margin_bottom = 1
        var number := _track_card_line("%02d" % (i+1),16,tint)
        number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        number.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
        number_plate.add_child(number)
        var copy := _column(0)
        copy.mouse_filter = Control.MOUSE_FILTER_IGNORE
        copy.anchor_left = 0.38
        copy.anchor_right = 1.0
        copy.anchor_bottom = 1.0
        copy.offset_left = 10
        copy.offset_right = -8
        copy.alignment = BoxContainer.ALIGNMENT_CENTER
        button.add_child(copy)
        track_card_copy.append(copy)
        var state := _track_card_line("",16,tint)
        copy.add_child(state)
        track_card_states.append(state)
        var track_name := _track_card_line(str(game.TRACK_NAMES[i]),24)
        copy.add_child(track_name)
        track_card_names.append(track_name)
        var stats := _track_card_line("",16,Color("#bfced9"))
        copy.add_child(stats)
        track_card_labels.append(stats)
    career_label = _track_card_line("",14,DIM)
    col.add_child(career_label)
    _refresh_career_menu()

func _select_track(index: int) -> void:
    if game.set_track(index):
        _refresh_career_menu()

func _refresh_career_menu() -> void:
    if not is_instance_valid(career_label):
        return
    for i in range(track_buttons.size()):
        var available: bool = game.career.is_unlocked(i)
        var best: int = game.career.track_best[i]
        var stars: int = game.career.stars[i]
        var selected: bool = i == game.selected_track and available
        var accent: Color = TRACK_CARD_COLORS[i]
        var button := track_buttons[i]
        # Exactly one wide photo. Keep locked routes compact and tappable
        # without introducing a scroll, a new asset or a render-to-texture.
        button.custom_minimum_size.y = 152 if selected else 76
        track_card_backdrops[i].anchor_right = 1.0 if selected else 0.38
        track_card_backdrops[i].offset_right = -3.0 if selected else 0.0
        track_card_copy[i].anchor_left = 0.0 if selected else 0.38
        track_card_copy[i].offset_left = 16.0 if selected else 10.0
        track_card_copy[i].anchor_top = 0.38 if selected else 0.0
        track_card_copy[i].offset_top = 0.0
        track_card_copy[i].offset_bottom = -8.0 if selected else 0.0
        track_card_names[i].add_theme_font_size_override("font_size",29 if selected else 24)
        track_card_scrims[i].visible = selected
        var stats := ""
        var lock_explanation := ""
        if available:
            stats = _race_words("%d/3 LAYOUTS","%d/3 TRACÉS") % game.career.layouts_completed(i)
            if best > 0:
                stats += "  ·  #%d  %.1fs  %s" % [best,game.career.track_time[i],"★".repeat(stars)]
        else:
            stats = _race_words("TOP %d ON %s","TOP %d SUR %s") % [game.career.TARGETS[i-1],game.TRACK_NAMES[i-1]]
            if i == game.career.unlocked:
                var qualification: Dictionary = game.career.next_qualification()
                if not qualification.is_empty() and int(qualification["gap"]) > 0:
                    lock_explanation = stats+" · "+_qualification_gap(qualification)
                    stats = _race_words("TOP %d  ·  BEST #%d","TOP %d  ·  RECORD #%d") % [
                        int(qualification["target"]),int(qualification["best"])]
        track_card_states[i].text = _race_words("✓  SELECTED","✓  SÉLECTIONNÉ") if selected else (
            _race_words("AVAILABLE","DISPONIBLE") if available else _race_words("LOCKED","VERROUILLÉ"))
        track_card_states[i].add_theme_color_override("font_color",accent if available else Color("#abb9c4"))
        track_card_labels[i].text = stats
        track_images[i].modulate = Color.WHITE if selected else (Color("#dce8f0") if available else Color("#8696a5"))
        button.tooltip_text = "%s — %s: %s" % [
            game.TRACK_NAMES[i],track_card_states[i].text,stats if lock_explanation.is_empty() else lock_explanation]
        button.accessibility_name = button.tooltip_text
        button.disabled = not available
        var fill := Color("#172536")
        var border := accent if selected else Color(accent,0.34)
        var normal := _surface(fill.lerp(accent,0.12 if selected else 0.04),border,7)
        normal.border_width_right = 3 if selected else 1
        button.add_theme_stylebox_override("normal",normal)
        button.add_theme_stylebox_override("hover",_surface(fill.lerp(accent,0.18),accent,7))
        button.add_theme_stylebox_override("pressed",_surface(fill.lerp(accent,0.09),accent,7))
        button.add_theme_stylebox_override("disabled",_surface(Color("#111c29"),Color("#3a4855"),7))
        var keyboard_focus := _surface(Color.TRANSPARENT,TEXT,7)
        keyboard_focus.set_border_width_all(2)
        button.add_theme_stylebox_override("focus",keyboard_focus)
    if is_instance_valid(menu_quick_race):
        _refresh_menu_identity()
        menu_quick_race.text = _race_words("FIRST RACE","PREMIÈRE COURSE") if (
            game.career.starts == 0) else _race_words("RACE NOW","COURIR")
        menu_quick_race_info.text = _race_words("%s  •  LAYOUT %d/3  •  %s",
            "%s  •  TRACÉ %d/3  •  %s") % [
            game.track_title(),game.race_variation+1,_quick_perk().to_upper()]
    career_label.text = _race_words("RACES %d   WINS %d   FINISHES %d","COURSES %d   VICTOIRES %d   ARRIVÉES %d") % [
        game.career.starts,game.career.victories,game.career.finishes]
    career_label.text += _race_words("\nMASTERY  %d/9  ·  MARBLE STYLES  %d/5","\nOBJECTIFS  %d/9  ·  STYLES  %d/5") % [
        game.career.mastery_count(),game.career.unlocked_style_count()]
    career_label.text += _race_words("\nLEAGUE  %s  ·  LAYOUTS %d/9","\nLIGUE  %s  ·  TRACÉS %d/9") % [
        game.career.league_progress_label(),game.career.layouts_completed()]
    career_label.text += _race_words("\nPRECISION  %d / 9 SKILL STARS  ·  %d PERFECT RUNS","\nPRÉCISION  %d/9  ·  %d COURSES PARFAITES") % [
        game.career.precision_best[0]+game.career.precision_best[1]+(
            game.career.precision_best[2]),game.career.precision_perfect_runs]

func _build_online_lobby() -> void:
    lan_layer = Control.new()
    lan_layer.name = "WorldOnlineLobby"
    lan_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root.add_child(lan_layer)
    lan_layer.add_child(_shade())

    var panel := _panel()
    panel.anchor_left = 0.235
    panel.anchor_right = 0.765
    panel.anchor_top = 0.055
    panel.anchor_bottom = 0.945
    lan_layer.add_child(panel)
    var col := _column(7)
    panel.add_child(col)

    var title := _text(_race_words("MARBLE RACE ONLINE","MARBLE RACE EN LIGNE"),34,ORANGE)
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    col.add_child(title)
    var desc := _text(_race_words("Online races · 2–4 players · Rounds start automatically",
        "Courses en ligne · 2 à 4 joueurs · Départ automatique"),16,DIM)
    desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    col.add_child(desc)

    lan_status = _text(_race_words("Choose matchmaking or join with an invitation code.",
        "Lance un match rapide ou rejoins un salon avec un code."),17,TEXT)
    lan_status.name = "OnlineConnectionStatus"
    lan_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    lan_status.custom_minimum_size.y = 64
    lan_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    col.add_child(lan_status)

    var server_row := HBoxContainer.new()
    server_row.add_theme_constant_override("separation",8)
    col.add_child(server_row)
    lan_address = LineEdit.new()
    lan_address.name = "ServerUrl"
    lan_address.placeholder_text = _race_words("Server URL: wss://your-game-server.example",
        "Adresse du serveur : wss://exemple.fr")
    lan_address.text = game.net.online_url()
    lan_address.custom_minimum_size.y = 45
    lan_address.add_theme_font_override("font",FONT_REGULAR)
    lan_address.add_theme_font_size_override("font_size",18)
    lan_address.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    server_row.add_child(lan_address)
    var restore_server := _action(_race_words("DEFAULT","PAR DÉFAUT"),Color("#343c46"))
    restore_server.name = "RestoreServerUrl"
    restore_server.custom_minimum_size = Vector2(140,45)
    restore_server.tooltip_text = _race_words("Restore the game's default server address",
        "Rétablir l’adresse du serveur fournie avec le jeu")
    restore_server.pressed.connect(_restore_default_online_server)
    server_row.add_child(restore_server)

    var quick := _action(_race_words("QUICK MATCH — FIND PLAYERS","MATCH RAPIDE"),ORANGE,Color("#281b12"))
    quick.name = "OnlineQuickMatch"
    quick.custom_minimum_size.y = 49
    quick.pressed.connect(func(): _start_online_connection("public"))
    col.add_child(quick)

    var private_create := _action(_race_words("CREATE PRIVATE ROOM","CRÉER UN SALON PRIVÉ"),Color("#41656b"))
    private_create.name = "OnlineCreatePrivate"
    private_create.custom_minimum_size.y = 47
    private_create.pressed.connect(func(): _start_online_connection("private_create"))
    col.add_child(private_create)

    var invite_row := HBoxContainer.new()
    invite_row.add_theme_constant_override("separation",8)
    col.add_child(invite_row)
    lan_invite = LineEdit.new()
    lan_invite.name = "InviteCode"
    lan_invite.placeholder_text = _race_words("6-character invitation code","Code d’invitation à 6 caractères")
    lan_invite.max_length = 6
    lan_invite.custom_minimum_size.y = 44
    lan_invite.add_theme_font_override("font",FONT_REGULAR)
    lan_invite.add_theme_font_size_override("font_size",18)
    lan_invite.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    invite_row.add_child(lan_invite)
    lan_issued_code = LineEdit.new()
    lan_issued_code.name = "IssuedRoomCode"
    lan_issued_code.accessibility_name = _race_words("Code for your private room","Code de ton salon privé")
    lan_issued_code.editable = false
    lan_issued_code.alignment = HORIZONTAL_ALIGNMENT_CENTER
    lan_issued_code.add_theme_font_override("font",FONT_HEAVY)
    lan_issued_code.add_theme_font_size_override("font_size",22)
    lan_issued_code.custom_minimum_size.y = 44
    lan_issued_code.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    lan_issued_code.hide()
    invite_row.add_child(lan_issued_code)
    lan_copy_code = _action(_race_words("COPY CODE","COPIER LE CODE"),Color("#375d63"))
    lan_copy_code.name = "CopyPrivateRoomCode"
    lan_copy_code.add_theme_font_size_override("font_size",17)
    lan_copy_code.custom_minimum_size.y = 44
    lan_copy_code.hide()
    lan_copy_code.pressed.connect(_copy_issued_lobby_code)
    invite_row.add_child(lan_copy_code)

    var join_private := _action(_race_words("JOIN PRIVATE ROOM","REJOINDRE LE SALON PRIVÉ"),Color("#42636a"))
    join_private.name = "OnlineJoinPrivate"
    join_private.custom_minimum_size.y = 47
    join_private.pressed.connect(func(): _start_online_connection("private_join"))
    col.add_child(join_private)
    lan_request_actions.assign([restore_server,quick,private_create,join_private])

    var navigation := HBoxContainer.new()
    navigation.add_theme_constant_override("separation",8)
    col.add_child(navigation)
    lan_back_button = _action(_race_words("MAIN MENU","MENU PRINCIPAL"),Color("#343c46"))
    lan_back_button.name = "DisconnectOnline"
    lan_back_button.custom_minimum_size.y = 47
    lan_back_button.add_theme_font_size_override("font_size",18)
    lan_back_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    lan_back_button.pressed.connect(_leave_multiplayer)
    navigation.add_child(lan_back_button)
    var solo := _action(_race_words("PLAY SOLO NOW","COURIR EN SOLO"),Color("#41656b"))
    solo.name = "OnlinePlaySolo"
    solo.custom_minimum_size.y = 47
    solo.add_theme_font_size_override("font_size",18)
    solo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    solo.pressed.connect(_play_solo_from_online_lobby)
    navigation.add_child(solo)
    lan_layer.visible = false

func _start_online_connection(mode: String) -> void:
    if not lan_layer.is_visible_in_tree() or game.race_state != "MENU" or game.net.is_active():
        return
    var endpoint := lan_address.text.strip_edges()
    var failure: String = game.net.connect_server(endpoint,mode,lan_invite.text)
    online_lobby_attempt = failure.is_empty()
    if not failure.is_empty():
        _lan_status_update(failure)

func _refresh_lobby_controls() -> void:
    var active: bool = game.net.is_active()
    for action: Button in lan_request_actions:
        action.disabled = active
    lan_address.editable = not active
    lan_invite.editable = not active
    var issued: String = game.net.room_code if active else ""
    var has_code: bool = game.net.role == "client" and game.net.room_mode == "private" and (
        game.net._valid_room_code(issued))
    lan_invite.visible = not has_code
    lan_issued_code.visible = has_code
    lan_copy_code.visible = has_code
    var display_code := issued if has_code else ""
    if lan_issued_code.text != display_code:
        lan_issued_code.text = display_code
        lan_copy_code.text = _race_words("COPY CODE","COPIER LE CODE") if (
            DisplayServer.has_feature(DisplayServer.FEATURE_CLIPBOARD)) else (
            _race_words("SELECT CODE","SÉLECTIONNER"))
    lan_back_button.text = _race_words("CANCEL","ANNULER") if active else (
        _race_words("MAIN MENU","MENU PRINCIPAL"))

func _copy_issued_lobby_code() -> void:
    if not lan_copy_code.is_visible_in_tree() or game.net.role != "client" or (
        game.net.room_mode != "private"):
        return
    var code: String = game.net.room_code
    if code != lan_issued_code.text or not game.net._valid_room_code(code):
        return
    if DisplayServer.has_feature(DisplayServer.FEATURE_CLIPBOARD):
        DisplayServer.clipboard_set(code)
        if DisplayServer.clipboard_get() == code:
            lan_copy_code.text = _race_words("COPIED","COPIÉ")
            return
    lan_issued_code.grab_focus()
    lan_issued_code.select_all()
    lan_copy_code.text = _race_words("SELECT CODE","SÉLECTIONNER")

func _play_solo_from_online_lobby() -> void:
    if not lan_layer.is_visible_in_tree() or game.race_state != "MENU":
        return
    _leave_multiplayer()
    # Leave restores the pre-room solo selection, including its layout.
    # Start using the real menu path rather than starting inside a room.
    _quick_solo_race()

func _restore_default_online_server() -> void:
    if game.net.is_active():
        _lan_status_update("Return to main menu and disconnect first")
        return
    if game.net.restore_online_url() != OK:
        _lan_status_update(_race_words("Could not reset the stored server. No connection was made.",
            "Impossible de réinitialiser le serveur enregistré. Aucune connexion lancée."))
        return
    lan_address.text = game.net.bundled_online_url()
    _lan_status_update(_race_words("Default server restored. Choose a match when ready.",
        "Serveur par défaut rétabli. Lance un match quand tu es prêt."))

func _lan_status_update(message: String) -> void:
    if is_instance_valid(lan_status):
        lan_status.text = _online_status_text(message)
        _refresh_lobby_controls()
    if results_layer.is_visible_in_tree():
        update_online_rematch()

func _online_status_text(message: String) -> String:
    if message.is_empty():
        return _race_words("Disconnected. Choose a new match.",
            "Déconnecté. Tu peux lancer un nouveau match.")
    if message == "Cannot reach the online server":
        return _race_words("Cannot reach the server. Check your connection or restore the default address.",
            "Serveur inaccessible. Vérifie ta connexion ou rétablis l’adresse par défaut.")
    if message == "Connection timed out. Check the server address and Internet access.":
        return _race_words(message,"Le serveur ne répond pas. Vérifie l’adresse et la connexion, puis réessaie.")
    if message == "The server did not admit you to a room. Retry matchmaking.":
        return _race_words(message,"Aucun salon n’a été attribué. Relance la recherche de joueurs.")
    if message in ["Internet server disconnected","Connection to the race was lost. Try another match."]:
        return _race_words("Connection lost. Choose Quick Match to try again.",
            "Connexion perdue. Lance un match rapide pour réessayer.")
    if message == "The room stopped responding. Return online to try again.":
        return _race_words(message,"Le salon ne répond plus. Relance la recherche pour réessayer.")
    if message == "The next race stopped responding. Return online to try again.":
        return _race_words(message,"La prochaine course ne répond plus. Reviens en ligne pour réessayer.")
    if message == "Disconnected on backgrounding":
        return _race_words("Leaving the app closed the room. Open a new match to play online.",
            "La mise en arrière-plan a fermé le salon. Relance une course en ligne.")
    if not race_ui_fr:
        return message.left(192)
    match message:
        "Enter a six-character invite code":
            return "Saisis un code d’invitation à six caractères."
        "No private room with this code", "Private code incorrect or room unavailable":
            return "Salon privé introuvable. Vérifie le code ou demande-en un nouveau."
        "Room full or race already running", "Lobby full":
            return "Salon complet ou course déjà en cours. Essaie un autre salon."
        "A public race is waiting; try Quick Match":
            return "Une course publique attend des joueurs. Essaie Match rapide."
        "Use a secure wss:// public server URL", "Invalid server address", "Enter the full server hostname":
            return "Saisis l’adresse complète du serveur sécurisé (wss://…)."
        "Return to main menu and disconnect first":
            return "Déconnecte-toi et reviens au menu avant de relancer une recherche."
        "SERVER CONNECTED. REQUESTING ROOM...":
            return "Serveur connecté. Attribution du salon…"
        "Public Quick Match or private invite code. Internet required.":
            return "Match rapide ou salon privé. Une connexion Internet est nécessaire."
        "ONLINE MATCH STARTED":
            return "Course en ligne lancée."
    if message.begins_with("CONNECTING TO SERVER"):
        return "Connexion en cours. Le serveur peut avoir besoin de temps pour démarrer."
    if message.contains("ONLINE PLAYERS"):
        var prefix: String = "CODE "+game.net.room_code+"  •  " if not game.net.room_code.is_empty() else ""
        return "%s%d / 4 JOUEURS  •  %s" % [prefix,game.net.room_player_count,
            "DÉPART BIENTÔT" if game.net.room_player_count >= 2 else "EN ATTENTE D’UN AUTRE JOUEUR"]
    if message.begins_with("PRIVATE ROOM:") and not game.net.room_code.is_empty():
        return "SALON PRIVÉ  •  CODE "+game.net.room_code
    if message == "PUBLIC MATCH FOUND":
        return "SALON PUBLIC TROUVÉ"
    if message.begins_with("WebSocket connection error"):
        return "Connexion au serveur impossible. Vérifie l’adresse et réessaie."
    return message.left(192)

func _online_session_closed(message: String) -> void:
    var return_to_lobby: bool = online_lobby_attempt and not message.is_empty() and (
        message != "Disconnected on backgrounding" and game.race_state == "MENU" and not game.net.is_active())
    online_lobby_attempt = false
    if return_to_lobby:
        # The network layer has already restored solo state. Before the
        # first race, put the error beside the unchanged invite and URL.
        show_online_lobby()
        _lan_status_update(message)
        return
    _lan_status_update(message)
    # The network layer has already returned an interrupted race to the
    # actual main menu. Do not lose the reason in the hidden online lobby.
    if message.is_empty() or not menu_layer.is_visible_in_tree() or game.race_state != "MENU":
        return
    online_recovery_text.text = _race_words(
        "BACK TO SOLO  •  Connection ended. Open Multiplayer to join another race.",
        "RETOUR EN SOLO  •  Connexion terminée. Ouvre Multijoueur pour rejouer.")
    if message == "Disconnected on backgrounding":
        online_recovery_text.text = _race_words(
            "BACK TO SOLO  •  Leaving the app closed the room.",
            "RETOUR EN SOLO  •  La mise en arrière-plan a fermé le salon.")
    elif message in ["Internet server disconnected","Connection to the race was lost. Try another match."]:
        online_recovery_text.text = _race_words(
            "BACK TO SOLO  •  Race interrupted. Open Multiplayer to try again.",
            "RETOUR EN SOLO  •  Course interrompue. Réessaie en multijoueur.")
    elif message == "The next race stopped responding. Return online to try again.":
        online_recovery_text.text = _race_words(
            "BACK TO SOLO  •  Next race unavailable. Open Multiplayer to try again.",
            "RETOUR EN SOLO  •  Prochaine course indisponible. Réessaie en multijoueur.")
    online_recovery_banner.show()

func update_online_rematch() -> void:
    if game.net.role != "client":
        online_rematch_hint.hide()
        online_rematch_label.hide()
        return
    var seconds := ceili(game.net.results_seconds)
    if game.net.room_player_count < 2:
        online_rematch_label.text = _race_words("WAITING FOR ANOTHER PLAYER","EN ATTENTE D’UN AUTRE JOUEUR")
        if not game.net.room_code.is_empty():
            online_rematch_label.text += "  •  CODE "+game.net.room_code
    elif seconds > 0:
        online_rematch_label.text = _race_words("NEXT RACE IN %ds","PROCHAINE COURSE DANS %d s") % seconds
    else:
        online_rematch_label.text = _race_words("STARTING NEXT RACE…","LANCEMENT DE LA PROCHAINE COURSE…")
    online_rematch_hint.show()
    online_rematch_label.show()

func show_online_lobby() -> void:
    _hide_all()
    lan_layer.visible = true
    if not game.net.is_active():
        _lan_status_update("Public Quick Match or private invite code. Internet required.")

func _leave_multiplayer() -> void:
    online_lobby_attempt = false
    if game.net.is_active():
        game.net.leave_room()
    game.return_to_menu()

func _build_skin_shop() -> void:
    skin_shop_layer = Control.new()
    skin_shop_layer.name = "ExclusiveSkinCollection"
    skin_shop_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root.add_child(skin_shop_layer)
    skin_shop_layer.add_child(_shade())
    var panel := _panel()
    panel.anchor_left = 0.14
    panel.anchor_right = 0.86
    panel.anchor_top = 0.065
    panel.anchor_bottom = 0.935
    skin_shop_layer.add_child(panel)
    var col := _column(9)
    panel.add_child(col)
    var heading := _text("THE EXCLUSIVE COLLECTION",32,ORANGE)
    heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    col.add_child(heading)
    skin_shop_status = _text("No temporary skin active",20,Color("#b9f8e5"))
    skin_shop_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    col.add_child(skin_shop_status)
    var scroller := ScrollContainer.new()
    scroller.name = "TenSkinCatalogueScroll"
    scroller.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    scroller.size_flags_vertical = Control.SIZE_EXPAND_FILL
    scroller.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    scroller.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
    col.add_child(scroller)
    var list := _column(5)
    list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    scroller.add_child(list)
    var rules := _text(
        "Every draw: 10% per skin. A reroll may repeat a skin. New unlock replaces the previous skin and time. Cosmetic only.",16,DIM)
    rules.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    list.add_child(rules)
    var exhibition := HBoxContainer.new()
    exhibition.add_theme_constant_override("separation",12)
    list.add_child(exhibition)
    skin_preview_frame = PanelContainer.new()
    skin_preview_frame.name = "SkinDisplayCase"
    skin_preview_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
    exhibition.add_child(skin_preview_frame)
    var stand := _column(5)
    stand.custom_minimum_size.x = 262
    skin_preview_frame.add_child(stand)
    var spotlight := _text("LIVE DISPLAY  /  MATERIAL LAB",15,Color("#bfdbeb"))
    spotlight.autowrap_mode = TextServer.AUTOWRAP_OFF
    spotlight.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    stand.add_child(spotlight)
    skin_preview = SKIN_SHOWROOM.new()
    skin_preview.name = "LiveSkinPreview"
    stand.add_child(skin_preview)
    var navigation := HBoxContainer.new()
    navigation.add_theme_constant_override("separation",6)
    stand.add_child(navigation)
    var previous := _action("‹",Color("#343b47"))
    previous.custom_minimum_size = Vector2(48,46)
    previous.pressed.connect(func(): _select_skin_preview(skin_preview_index-1))
    navigation.add_child(previous)
    skin_preview_title = _text("",17,TEXT)
    skin_preview_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    skin_preview_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    skin_preview_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    navigation.add_child(skin_preview_title)
    var next := _action("›",Color("#343b47"))
    next.custom_minimum_size = Vector2(48,46)
    next.pressed.connect(func(): _select_skin_preview(skin_preview_index+1))
    navigation.add_child(next)
    skin_preview_state = _text("",15,DIM)
    skin_preview_state.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    stand.add_child(skin_preview_state)
    var preview_note := _text("PREVIEW ONLY  /  BROWSE FREELY",14,DIM)
    preview_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    stand.add_child(preview_note)

    var grid := GridContainer.new()
    grid.name = "SkinCatalogueCards"
    grid.columns = 2
    grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    grid.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
    grid.add_theme_constant_override("h_separation",7)
    grid.add_theme_constant_override("v_separation",7)
    exhibition.add_child(grid)
    for index in range(PREMIUM_COLLECTION.SKINS.size()):
        var definition: Dictionary = PREMIUM_COLLECTION.SKINS[index]
        var entry := _action("",Color("#233143"))
        entry.name = "PreviewSkin_%02d" % index
        entry.custom_minimum_size.y = 49
        entry.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        entry.pressed.connect(_select_skin_preview.bind(index))
        grid.add_child(entry)

        var inner := HBoxContainer.new()
        inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
        inner.add_theme_constant_override("separation",5)
        entry.add_child(inner)
        inner.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
        inner.offset_left = 9
        inner.offset_right = -9
        var number := _text("%02d" % (index+1),17,Color(str(definition["accent"])))
        number.autowrap_mode = TextServer.AUTOWRAP_OFF
        number.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
        number.mouse_filter = Control.MOUSE_FILTER_IGNORE
        inner.add_child(number)
        var specs := _column(0)
        specs.alignment = BoxContainer.ALIGNMENT_CENTER
        specs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        specs.mouse_filter = Control.MOUSE_FILTER_IGNORE
        inner.add_child(specs)
        var skin_label := _text(str(definition["name"]),19,TEXT)
        skin_label.name = "ExclusiveSkin_%02d" % index
        skin_label.autowrap_mode = TextServer.AUTOWRAP_OFF
        skin_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
        skin_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
        specs.add_child(skin_label)
        var finish := _text("%s  /  10%%" % str(definition["fx"]).to_upper(),13,DIM)
        finish.autowrap_mode = TextServer.AUTOWRAP_OFF
        finish.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
        finish.mouse_filter = Control.MOUSE_FILTER_IGNORE
        specs.add_child(finish)
        var status := _text("",13,DIM)
        status.autowrap_mode = TextServer.AUTOWRAP_OFF
        status.custom_minimum_size.x = 42
        status.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
        status.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
        status.mouse_filter = Control.MOUSE_FILTER_IGNORE
        inner.add_child(status)
        skin_catalogue_cards.append(entry)
        skin_catalogue_tags.append(status)
    var purchase_rules := _text(
        "WATCH A VOLUNTARY REWARDED AD → random skin for 4 hours.\n" +
        "ONE-TIME CONSUMABLE PURCHASE, target price €2 → random skin for " +
        "6 hours. No video. Google Play displays final local price. " +
        "Both offers share the same 10% odds for each of the 10 skins.",
        16,Color("#e9e1c5"))
    purchase_rules.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    list.add_child(purchase_rules)
    var disclosure := _text("RANDOM SKIN • 10% EACH • REPLACES ACTIVE SKIN AND TIME",15,Color("#e9e1c5"))
    disclosure.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    col.add_child(disclosure)
    var actions := HBoxContainer.new()
    actions.add_theme_constant_override("separation",12)
    col.add_child(actions)
    skin_ad_button = _action("WATCH AD  ·  4 H",Color("#3a6b69"))
    skin_ad_button.name = "VoluntaryRewardedAd"
    skin_ad_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    skin_ad_button.add_theme_font_size_override("font_size",18)
    skin_ad_button.pressed.connect(func():
        var started: bool = game.monetization.watch()
        refresh_skin_shop()
        if not started and skin_shop_notice.text.is_empty():
            skin_shop_notice.text = "Video not available. No skin was awarded.")
    actions.add_child(skin_ad_button)
    skin_purchase_button = _action("BUY  €2  ·  6 H",Color("#7a526f"))
    skin_purchase_button.name = "PlayVerifiedSkinPurchase"
    skin_purchase_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    skin_purchase_button.add_theme_font_size_override("font_size",18)
    skin_purchase_button.pressed.connect(func():
        var started: bool = game.monetization.buy()
        refresh_skin_shop()
        if not started and skin_shop_notice.text.is_empty():
            skin_shop_notice.text = "Google Play purchase unavailable. Check purchase status.")
    actions.add_child(skin_purchase_button)
    skin_shop_notice = _text("",14,DIM)
    skin_shop_notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    col.add_child(skin_shop_notice)
    var back := _action("BACK TO MAIN MENU",Color("#343b47"))
    back.custom_minimum_size.y = 42
    back.add_theme_font_size_override("font_size",18)
    back.pressed.connect(show_menu)
    col.add_child(back)
    skin_shop_layer.visible = false
    game.monetization.changed.connect(refresh_skin_shop)
    _select_skin_preview(0)

func _select_skin_preview(index: int) -> void:
    skin_preview_index = posmod(index,PREMIUM_COLLECTION.SKINS.size())
    if not is_instance_valid(skin_preview) or not is_instance_valid(skin_preview_title):
        return
    skin_preview.select_skin(skin_preview_index)
    var definition: Dictionary = PREMIUM_COLLECTION.SKINS[skin_preview_index]
    skin_preview_title.text = "%02d / 10\n%s" % [
        skin_preview_index+1,definition["name"]]
    skin_preview_title.add_theme_color_override("font_color",Color(str(definition["accent"])))
    _paint_skin_catalogue()

func _paint_skin_catalogue() -> void:
    var current: int = game.skins.active_id() if is_instance_valid(game.skins) else -1
    for i in range(skin_catalogue_cards.size()):
        var accent := Color(str(PREMIUM_COLLECTION.SKINS[i]["accent"]))
        var selected := i == skin_preview_index
        var active := i == current
        var base := Color("#172431").lerp(accent,0.12 if selected or active else 0.02)
        var rim := accent if selected or active else Color("#38526b")
        var entry := skin_catalogue_cards[i]
        for state in ["normal","hover","pressed"]:
            var fill := base.lightened(0.10) if state == "hover" else base
            var card := _surface(fill,rim,9)
            card.border_width_left = 3 if selected or active else 1
            card.border_width_bottom = 2
            entry.add_theme_stylebox_override(state,card)
        var focus := _surface(Color.TRANSPARENT,Color("#f5fbff"),9)
        focus.set_border_width_all(2)
        entry.add_theme_stylebox_override("focus",focus)
        skin_catalogue_tags[i].text = "ACTIVE" if active else ("VIEWING" if selected else "LOCKED")
        skin_catalogue_tags[i].add_theme_color_override("font_color",accent if selected or active else DIM)
        entry.tooltip_text = "%s · %s · 10%% chance" % [
            PREMIUM_COLLECTION.SKINS[i]["name"],skin_catalogue_tags[i].text]
    var shown := Color(str(PREMIUM_COLLECTION.SKINS[skin_preview_index]["accent"]))
    var frame_style := _surface(Color("#152230"),shown.darkened(0.31),12)
    frame_style.border_width_top = 3
    frame_style.content_margin_top = 8
    frame_style.content_margin_bottom = 10
    skin_preview_frame.add_theme_stylebox_override("panel",frame_style)
    skin_preview_state.text = ("ACTIVE SKIN" if skin_preview_index == current
        else "LOCKED  /  PREVIEW ONLY")
    skin_preview_state.add_theme_color_override("font_color",shown)

func refresh_skin_shop() -> void:
    if not is_instance_valid(skin_shop_status) or not is_instance_valid(game.skins):
        return
    var index: int = game.skins.active_id()
    if index != skin_last_active:
        skin_last_active = index
        if index >= 0:
            _select_skin_preview(index)
        else:
            _paint_skin_catalogue()
    skin_shop_status.text = (
        "%s  •  %s remaining" % [
            str(PREMIUM_COLLECTION.SKINS[index]["name"]),
            PREMIUM_COLLECTION.format_time(game.skins.remaining())]
        if index >= 0 else "No exclusive skin active")
    if is_instance_valid(skin_ad_button):
        skin_ad_button.disabled = not game.monetization.can_watch()
    if is_instance_valid(skin_purchase_button):
        skin_purchase_button.disabled = not game.monetization.can_buy()
        skin_purchase_button.text = "BUY  %s  ·  6 H" % game.monetization.displayed_price
    if is_instance_valid(skin_shop_notice):
        skin_shop_notice.text = game.monetization.info

func show_skin_shop() -> void:
    _hide_all()
    refresh_skin_shop()
    if skin_last_active >= 0:
        _select_skin_preview(skin_last_active)
    skin_shop_layer.visible = true

func _build_perks() -> void:
    perks_layer = Control.new()
    perks_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root.add_child(perks_layer)
    perks_layer.add_child(_shade())
    perk_panel = _panel()
    perk_panel.name = "PerkSelectionPanel"
    perk_panel.anchor_left = 0.09
    perk_panel.anchor_top = 0.055
    perk_panel.anchor_right = 0.91
    perk_panel.anchor_bottom = 0.945
    perks_layer.add_child(perk_panel)

    # The route and the two navigation actions stay visible. Scroll the
    # selectable perks and optional solo progression, never the main map.
    var shell := _column(6)
    perk_panel.add_child(shell)
    briefing_title = _text("",31,ORANGE)
    briefing_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    shell.add_child(briefing_title)
    course_strategy_label = _text("",23,TEXT)
    course_strategy_label.name = "RealCourseStrategy"
    course_strategy_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    shell.add_child(course_strategy_label)
    course_briefing = COURSE_BRIEFING.new()
    course_briefing.name = "PhysicalCourseBriefingMap"
    course_briefing.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    shell.add_child(course_briefing)
    perk_scroll = ScrollContainer.new()
    perk_scroll.name = "PerkSelectionScroll"
    perk_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    perk_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    perk_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    perk_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
    perk_scroll.follow_focus = true
    shell.add_child(perk_scroll)

    var col := _column(8)
    col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    perk_scroll.add_child(col)
    col.add_child(_text(_race_words("RACE PERK","ATOUT DE COURSE"),20,TEXT))
    var grid := GridContainer.new()
    grid.name = "SixSelectablePerks"
    grid.columns = 3
    grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    grid.add_theme_constant_override("h_separation",8)
    grid.add_theme_constant_override("v_separation",8)
    col.add_child(grid)
    for index in range(PERKS.size()):
        var item := _action(_prep_perk_name(index).to_upper(),CARD)
        item.name = "RacePrepPerk%d" % index
        item.custom_minimum_size.y = 63
        item.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        item.add_theme_font_size_override("font_size",20)
        item.pressed.connect(_choose_perk.bind(PERKS[index][0]))
        grid.add_child(item)
        select_buttons.append(item)
    selected_description = _text("",19,TEXT)
    selected_description.hide()
    selected_description.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    col.add_child(selected_description)
    briefing_notes = _text("",18,DIM)
    briefing_notes.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    col.add_child(briefing_notes)
    mastery_label = _text("",18,DIM)
    mastery_label.name = "MasteryChallenges"
    mastery_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    col.add_child(mastery_label)
    style_button = _action("MARBLE STYLE: COPPER",Color("#35475a"))
    style_button.name = "UnlockedMarbleStyles"
    style_button.add_theme_font_size_override("font_size",17)
    style_button.custom_minimum_size.y = 41
    style_button.pressed.connect(_cycle_marble_style)
    col.add_child(style_button)

    var footer := HBoxContainer.new()
    footer.name = "FixedPerkActions"
    footer.add_theme_constant_override("separation",13)
    shell.add_child(footer)
    var back := _action(_race_words("← BACK","← RETOUR"),Color("#404650"))
    back.name = "RacePrepBack"
    back.custom_minimum_size = Vector2(180,70)
    back.pressed.connect(show_menu)
    footer.add_child(back)
    start_button = _action(_race_words("START RACE  →","DÉMARRER  →"),ORANGE,Color("#2a1b13"))
    start_button.name = "StartRaceAlwaysAccessible"
    start_button.custom_minimum_size.y = 70
    start_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    start_button.disabled = true
    start_button.pressed.connect(_start_prepared_solo_race)
    footer.add_child(start_button)

func _prep_perk_name(index: int) -> String:
    return PREP_PERK_FR[index][0] if race_ui_fr else PERKS[index][0]

func _refresh_mastery_preview() -> void:
    var track: int = game.selected_track
    if is_instance_valid(mastery_label):
        if race_ui_fr:
            var medals := ["NON CLASSÉ","BRONZE","ARGENT","OR"]
            var precision: int = clampi(game.career.precision_best[track],0,3)
            var marks: PackedStringArray = []
            var goals: Array[String] = ["Arrivée","Passage propre","Raccourci"]
            for i in range(goals.size()):
                marks.append(goals[i]+" "+("✓" if game.career.has_mastery(track,i) else "○"))
            var tiers: Array[String] = ["Débutant","Challenger","Confirmé","Élite","Légende"]
            mastery_label.text = "%s\nMÉDAILLE DE PRÉCISION : %s (%d/3 PORTES)\nLIGUE : %s • %d RÉP." % [
                "  •  ".join(marks),medals[precision],precision,
                tiers[clampi(game.career.league_tier(),0,4)],game.career.league_points]
        else:
            mastery_label.text = "MASTER %s:  %s\nPRECISION MEDAL: %s  (%d/3 GATES)\nLEAGUE: %s" % [
                game.track_title(),game.career.mastery_summary(track),
                game.career.precision_medal(track),game.career.precision_best[track],
                game.career.league_progress_label()]
    if is_instance_valid(style_button):
        var count: int = game.career.unlocked_style_count()
        var style_name: String = game.career.style_name()
        if race_ui_fr:
            var names := {"COPPER":"CUIVRE","AZURE":"AZUR","SOLAR":"SOLAIRE",
                "AMETHYST":"AMÉTHYSTE","PRISM":"PRISME"}
            style_name = names.get(style_name,style_name)
        style_button.text = _race_words("MARBLE: %s   •   %d / 5 STYLES   ↻",
            "BILLE : %s   •   %d / 5 STYLES   ↻") % [style_name,count]
        if count == 1:
            style_button.text = _race_words("MARBLE: COPPER   •   AZURE AT 2 MASTERY STAMPS",
                "BILLE : CUIVRE   •   AZUR APRÈS 2 OBJECTIFS")
        style_button.disabled = count <= 1

func _cycle_marble_style() -> void:
    game.career.cycle_style()
    _refresh_mastery_preview()

func _choose_perk(value: String) -> void:
    selected_name = value
    for i in range(PERKS.size()):
        var active: bool = PERKS[i][0] == value
        var face := _surface(Color("#795329") if active else CARD,
            ORANGE if active else Color(1,1,1,0.08),12)
        select_buttons[i].add_theme_stylebox_override("normal",face)
        select_buttons[i].text = ("✓  " if active else "")+_prep_perk_name(i).to_upper()
        if active:
            selected_description.text = PREP_PERK_FR[i][1] if race_ui_fr else PERKS[i][2]
            selected_description.show()
            start_button.text = _race_words("START RACE  •  %s  →","DÉMARRER  •  %s  →") % _prep_perk_name(i).to_upper()
    start_button.disabled = false

func _small_panel_text(initial: String, size: int, anchor: Rect2, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
    # The race telemetry uses its own compact instrument treatment rather
    # than the large opaque menu cards. Flat panels are a single UI draw
    # each; no blur, nested viewports or per-frame theme allocations.
    var panel := PanelContainer.new()
    panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
    panel.anchor_left = anchor.position.x
    panel.anchor_top = anchor.position.y
    panel.anchor_right = anchor.end.x
    panel.anchor_bottom = anchor.end.y
    var is_primary := initial == "00:00.00" or initial == "#—"
    var is_course := initial.begins_with("WOODWORKS")
    var accent := Color("#f7c77f") if is_primary else (
        Color("#8bdacb") if is_course else Color("#7d9aaa"))
    var surface := StyleBoxFlat.new()
    surface.bg_color = Color("#101b28",0.90 if is_primary else 0.82)
    surface.border_color = Color(accent,0.78 if is_primary else 0.35)
    surface.set_border_width_all(1)
    surface.border_width_left = 3 if is_primary else 1
    surface.set_corner_radius_all(8)
    surface.content_margin_left = 11
    surface.content_margin_right = 9
    surface.content_margin_top = 3
    surface.content_margin_bottom = 3
    panel.add_theme_stylebox_override("panel",surface)
    hud_layer.add_child(panel)
    var label := _text(initial,size)
    label.mouse_filter = Control.MOUSE_FILTER_IGNORE
    label.add_theme_color_override("font_color",Color("#fff4de") if is_primary else TEXT)
    if is_primary:
        label.add_theme_font_override("font",FONT_HEAVY)
    label.horizontal_alignment = align
    label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    panel.add_child(label)
    return label

func _progress_bar(fill_color: Color) -> ProgressBar:
    var bar := ProgressBar.new()
    bar.min_value = 0.0
    bar.max_value = 100.0
    bar.value = 0.0
    bar.show_percentage = false
    var bg := StyleBoxFlat.new()
    bg.bg_color = Color("#101b28")
    bg.border_color = Color("#5b798b",0.72)
    bg.set_border_width_all(1)
    bg.set_corner_radius_all(5)
    var fill := StyleBoxFlat.new()
    fill.bg_color = fill_color
    fill.set_corner_radius_all(5)
    bar.add_theme_stylebox_override("background",bg)
    bar.add_theme_stylebox_override("fill",fill)
    bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
    return bar

func _rect_anchors(item: Control, rect: Rect2) -> void:
    item.anchor_left = rect.position.x
    item.anchor_right = rect.end.x
    item.anchor_top = rect.position.y
    item.anchor_bottom = rect.end.y

func _race_console_panel(box: Rect2, node_name: String) -> Panel:
    var panel := Panel.new()
    panel.name = node_name
    panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _rect_anchors(panel,box)
    hud_layer.add_child(panel)
    return panel

func _make_console_caption(value: String, box: Rect2) -> void:
    var label := _text(value,14)
    label.mouse_filter = Control.MOUSE_FILTER_IGNORE
    label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    label.add_theme_font_override("font",FONT_HEAVY)
    _rect_anchors(label,box)
    hud_layer.add_child(label)
    race_console_captions.append(label)

func _bare_instrument(label: Label, rect: Rect2, alignment: HorizontalAlignment) -> void:
    var panel := label.get_parent() as PanelContainer
    _rect_anchors(panel,rect)
    panel.add_theme_stylebox_override("panel",StyleBoxEmpty.new())
    label.horizontal_alignment = alignment
    label.size_flags_vertical = Control.SIZE_EXPAND_FILL
    var font_size := label.get_theme_font_size("font_size")
    label.custom_minimum_size.y = ceilf(label.get_theme_font("font").get_height(font_size))+1.0
    label.autowrap_mode = TextServer.AUTOWRAP_OFF
    label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS

func _console_surface(base: Color, rim: Color, accent_edge := true) -> StyleBoxFlat:
    var plate := _surface(Color(base,0.87),Color(rim,0.50),10)
    plate.set_border_width_all(1)
    if accent_edge:
        plate.border_width_top = 2
    plate.shadow_color = Color(0.0,0.0,0.0,0.30)
    plate.shadow_size = 3
    plate.shadow_offset = Vector2(0,2)
    return plate

func refresh_race_console() -> void:
    if not is_instance_valid(race_console_frame) or not is_instance_valid(touch_controls):
        return
    var theme := clampi(int(game.selected_track),0,2)
    var quality := int(game.graphics_quality)
    if race_console_theme != theme:
        race_console_theme = theme
        var accent: Color = CONSOLE_RIMS[theme]
        var base: Color = CONSOLE_BASE[theme]
        race_console_frame.add_theme_stylebox_override("panel",_console_surface(base,accent))
        race_course_frame.add_theme_stylebox_override("panel",_console_surface(base,accent))
        race_console_badge.texture = CONSOLE_ICONS[theme]
        race_console_badge.modulate = accent
        for caption in race_console_captions:
            caption.add_theme_color_override("font_color",accent)
        var standings := _console_surface(base,accent)
        standings.content_margin_left = 13.0
        standings.content_margin_right = 9.0
        standings.content_margin_top = 8.0
        standings.content_margin_bottom = 6.0
        leaderboard.get_parent().add_theme_stylebox_override("panel",standings)
        var fill := StyleBoxFlat.new()
        fill.bg_color = accent
        fill.set_corner_radius_all(3)
        course_progress.add_theme_stylebox_override("fill",fill)
        race_radar.set_course_tint(accent)
    if race_console_quality != quality or touch_controls.visual_theme != theme:
        race_console_quality = quality
        touch_controls.set_visual_theme(theme,quality)

func _build_race_hud() -> void:
    hud_layer = Control.new()
    hud_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root.add_child(hud_layer)
    player_locator = PLAYER_LOCATOR.new()
    player_locator.name = "LocalMarbleLocator"
    hud_layer.add_child(player_locator)
    player_locator.configure(game)
    # unproject_position gives full viewport coordinates, not HUD-local ones.
    _keep_full_view(player_locator)

    # Give the timer top billing and tuck position/speed into one chassis.
    # This leaves the centre of the race open, with no new touch target.
    race_console_frame = _race_console_panel(Rect2(0.016,0.025,0.203,0.174),"RaceConsoleFrame")
    race_course_frame = _race_console_panel(Rect2(0.335,0.020,0.330,0.128),"RaceCourseFrame")
    _make_console_caption(_race_words("RACE TIME","CHRONO"),Rect2(0.028,0.032,0.179,0.026))
    _make_console_caption("POSITION",Rect2(0.024,0.115,0.074,0.024))
    _make_console_caption(_race_words("SPEED","VITESSE"),Rect2(0.103,0.115,0.107,0.024))
    race_console_badge = TextureRect.new()
    race_console_badge.name = "CircuitBadge"
    race_console_badge.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    race_console_badge.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    race_console_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _rect_anchors(race_console_badge,Rect2(0.344,0.032,0.025,0.043))
    hud_layer.add_child(race_console_badge)
    clock_label = _small_panel_text("00:00.00",30,Rect2(0.027,0.053,0.181,0.059))
    place_label = _small_panel_text("#—",22,Rect2(0.022,0.136,0.079,0.055))
    speed_label = _small_panel_text("00 KM/H",16,Rect2(0.102,0.136,0.108,0.055))
    remaining_label = _small_panel_text("WOODWORKS",20,Rect2(0.373,0.029,0.279,0.055),HORIZONTAL_ALIGNMENT_CENTER)
    for label: Label in [clock_label,place_label,speed_label,remaining_label]:
        label.add_theme_font_override("font",FONT_HEAVY)
        label.add_theme_color_override("font_color",Color("#fff6e8"))
    _bare_instrument(clock_label,Rect2(0.027,0.053,0.181,0.059),HORIZONTAL_ALIGNMENT_CENTER)
    _bare_instrument(place_label,Rect2(0.022,0.136,0.079,0.055),HORIZONTAL_ALIGNMENT_CENTER)
    _bare_instrument(speed_label,Rect2(0.102,0.136,0.108,0.055),HORIZONTAL_ALIGNMENT_CENTER)
    _bare_instrument(remaining_label,Rect2(0.373,0.029,0.279,0.055),HORIZONTAL_ALIGNMENT_CENTER)
    # Keep surface feedback outside the narrow speed meter and central
    # driving cues. It describes motion, never a steering instruction.
    ice_status_label = _small_panel_text("",20,Rect2(0.018,0.218,0.216,0.051))
    ice_status_label.name = "IceHandlingStatus"
    ice_status_label.autowrap_mode = TextServer.AUTOWRAP_OFF
    ice_status_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
    ice_status_label.get_parent().mouse_filter = Control.MOUSE_FILTER_IGNORE
    ice_status_label.get_parent().hide()
    leaderboard = _small_panel_text(_race_words("LEADERBOARD","CLASSEMENT"),17,Rect2(0.799,0.025,0.186,0.178))
    leaderboard.vertical_alignment = VERTICAL_ALIGNMENT_TOP
    leaderboard.size_flags_vertical = Control.SIZE_EXPAND_FILL
    leaderboard.custom_minimum_size.y = 96.0
    leaderboard.autowrap_mode = TextServer.AUTOWRAP_OFF
    leaderboard.add_theme_constant_override("line_spacing",3)
    leaderboard.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
    network_quality_label = _small_panel_text("NET: CONNECTING",14,Rect2(0.79,0.32,0.195,0.060))
    network_quality_label.get_parent().visible = false
    ghost_label = _small_panel_text("",14,Rect2(0.02,0.31,0.265,0.051))
    ghost_label.name = "PersonalBestGhostPace"
    ghost_label.get_parent().visible = false
    duel_label = _text("",19,Color("#c4f2e7"))
    duel_label.name = "ClosestPhysicalRival"
    duel_label.anchor_left = 0.32
    duel_label.anchor_right = 0.68
    duel_label.anchor_top = 0.249
    duel_label.anchor_bottom = 0.294
    duel_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    duel_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    duel_label.add_theme_color_override("font_outline_color",Color("#121820"))
    duel_label.add_theme_constant_override("outline_size",5)
    duel_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
    duel_label.visible = false
    hud_layer.add_child(duel_label)
    rival_marker = Label3D.new()
    rival_marker.name = "LocalRivalMarker"
    rival_marker.text = "◇"
    rival_marker.font_size = 46
    rival_marker.pixel_size = 0.014
    rival_marker.outline_size = 14
    rival_marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    rival_marker.modulate = Color("#83e6ff")
    rival_marker.hide()
    add_child(rival_marker)
    fps_label = _small_panel_text("FPS --",16,Rect2(0.865,0.43,0.119,0.060))
    fps_label.get_parent().visible = game.show_fps
    # Keep both diagnostic labels in one row above the Camera/Pause hit areas.
    performance_label = _small_panel_text(
        _race_words("SAMPLING FRAMES...","MESURE DES IMAGES…"),
        13,Rect2(0.540,0.43,0.313,0.060))
    performance_label.name = "PhonePerformanceTelemetry"
    performance_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
    performance_label.get_parent().mouse_filter = Control.MOUSE_FILTER_IGNORE
    performance_label.get_parent().visible = game.show_fps
    course_progress = _progress_bar(Color("#e9ac5d"))
    course_progress.name = "CourseProgress"
    _rect_anchors(course_progress,Rect2(0.349,0.097,0.302,0.018))
    hud_layer.add_child(course_progress)
    race_radar = PROGRESS_RADAR.new()
    race_radar.name = "ThirtyMarbleRadar"
    _rect_anchors(race_radar,Rect2(0.349,0.123,0.302,0.016))
    race_radar.configure(game)
    hud_layer.add_child(race_radar)
    hazard_label = _text("",21,Color("#ffd39c"))
    hazard_label.name = "UpcomingHazard"
    hazard_label.anchor_left = 0.32
    hazard_label.anchor_right = 0.68
    hazard_label.anchor_top = 0.150
    hazard_label.anchor_bottom = 0.203
    hazard_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    hazard_label.visible = false
    hud_layer.add_child(hazard_label)
    shortcut_label = _text("",21,Color("#f9d79a"))
    shortcut_label.name = "ForkAndMergePreview"
    shortcut_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    shortcut_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    shortcut_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
    shortcut_label.anchor_left = 0.26
    shortcut_label.anchor_right = 0.74
    shortcut_label.anchor_top = 0.207
    shortcut_label.anchor_bottom = 0.243
    shortcut_label.visible = false
    hud_layer.add_child(shortcut_label)
    # Dedicated kinetic-hazard predictor: the regular banner may still need
    # to warn about a closer edge shutter in the same physical section.
    timed_gate_backdrop = Panel.new()
    timed_gate_backdrop.name = "UrgentObstacleBackdrop"
    timed_gate_backdrop.anchor_left = 0.237
    timed_gate_backdrop.anchor_right = 0.763
    timed_gate_backdrop.anchor_top = 0.296
    timed_gate_backdrop.anchor_bottom = 0.344
    timed_gate_backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var danger_style := _surface(Color("#2b1b24",0.94),
        Color("#ff9a75",0.86),8)
    danger_style.border_width_left = 4
    ordinary_driving_style = danger_style
    urgent_driving_style = danger_style.duplicate() as StyleBoxFlat
    urgent_driving_style.bg_color = Color("#291921",0.98)
    urgent_driving_style.border_color = Color("#ffdeae")
    urgent_driving_style.border_width_left = 7
    timed_gate_backdrop.add_theme_stylebox_override("panel",ordinary_driving_style)
    timed_gate_backdrop.hide()
    hud_layer.add_child(timed_gate_backdrop)
    timed_gate_backdrop.draw.connect(_draw_imminent_warning)
    timed_gate_label = _text("",19,Color("#f6d49b"))
    timed_gate_label.name = "PredictedTimedGate"
    timed_gate_label.anchor_left = 0.237
    timed_gate_label.anchor_right = 0.763
    timed_gate_label.anchor_top = 0.297
    timed_gate_label.anchor_bottom = 0.343
    timed_gate_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    timed_gate_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    timed_gate_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
    timed_gate_label.visible = false
    hud_layer.add_child(timed_gate_label)
    # Keep optional pickups beside the standings so they never cover the
    # central steering cues. The slot also clears the online status panel.
    rare_item_label = _text("",17,Color("#b5eeff"))
    rare_item_label.name = "UpcomingHumanPowerup"
    rare_item_label.anchor_left = 0.735
    rare_item_label.anchor_right = 0.985
    rare_item_label.anchor_top = 0.220
    rare_item_label.anchor_bottom = 0.270
    rare_item_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    rare_item_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    rare_item_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
    rare_item_label.visible = false
    hud_layer.add_child(rare_item_label)
    biome_lane_label = _text("",17,Color("#b5eeff"))
    biome_lane_label.name = "SurfaceLanePreview"
    biome_lane_label.anchor_left = 0.285
    biome_lane_label.anchor_right = 0.715
    biome_lane_label.anchor_top = SURFACE_CUE_TOP
    biome_lane_label.anchor_bottom = SURFACE_CUE_BOTTOM
    biome_lane_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    biome_lane_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    biome_lane_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
    biome_lane_label.hide()
    hud_layer.add_child(biome_lane_label)
    var cue_surface := _surface(Color("#151d28"),Color("#586579"),7)
    for cue: Label in [hazard_label,shortcut_label,timed_gate_label,rare_item_label,biome_lane_label]:
        cue.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
        cue.mouse_filter = Control.MOUSE_FILTER_IGNORE
        cue.add_theme_font_override("font",FONT_HEAVY)
        cue.add_theme_color_override("font_outline_color",Color("#10151e"))
        cue.add_theme_constant_override("outline_size",2)
        var background := Panel.new()
        background.name = "ContrastBackground"
        background.mouse_filter = Control.MOUSE_FILTER_IGNORE
        background.show_behind_parent = true
        background.add_theme_stylebox_override("panel",cue_surface)
        background.hide()
        cue.add_child(background)
        driving_cue_backgrounds[cue] = background
        cue.resized.connect(_refresh_driving_cue_background.bind(cue))
    route_emblem_style = _surface(Color("#171f2b"),Color("#8795a5"),5)
    driving_cue_backgrounds[shortcut_label].draw.connect(_draw_route_emblem)
    # Performance feedback shares a single card beside the driving view.
    race_notification_backdrop = Panel.new()
    race_notification_backdrop.name = "RaceNotification"
    race_notification_backdrop.anchor_left = 0.016
    race_notification_backdrop.anchor_right = 0.268
    race_notification_backdrop.anchor_top = 0.367
    race_notification_backdrop.anchor_bottom = 0.474
    race_notification_backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var notification_style := _surface(Color("#101b28",0.91),
        Color("#f2c684",0.75),9)
    notification_style.border_width_left = 3
    race_notification_backdrop.add_theme_stylebox_override("panel",notification_style)
    race_notification_backdrop.hide()
    hud_layer.add_child(race_notification_backdrop)
    position_feedback = _text("",22,Color("#a7f0d8"))
    position_feedback.name = "RankFeedback"
    race_moment_label = _text("",23,Color("#aaf2e5"))
    race_moment_label.name = "LiveRaceMoment"
    checkpoint_label = _text("",22,ORANGE)
    checkpoint_label.name = "SectorAndPickupFeedback"
    practice_sector_label = _text("",22,TIME_LOSS)
    practice_sector_label.name = "PracticeSectorApproach"
    for label: Label in [position_feedback,race_moment_label,checkpoint_label,practice_sector_label]:
        label.mouse_filter = Control.MOUSE_FILTER_IGNORE
        label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
        label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
        label.offset_left = 10.0
        label.offset_right = -10.0
        label.hide()
        race_notification_backdrop.add_child(label)
    woodworks_guide_label = _small_panel_text("",19,
        Rect2(0.328,0.88,0.344,0.047),HORIZONTAL_ALIGNMENT_CENTER)
    woodworks_guide_label.name = "WoodworksDrivingGuide"
    woodworks_guide_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var guide_panel := woodworks_guide_label.get_parent() as PanelContainer
    guide_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var guide_style := _surface(Color("#19232f"),Color("#dbb478"),8)
    guide_style.content_margin_top = 3
    guide_style.content_margin_bottom = 3
    guide_panel.add_theme_stylebox_override("panel",guide_style)
    guide_panel.hide()
    # Four noninteractive screen streaks cost only four UI rectangles,
    # keep joystick/boost touch targets clear, and disappear in ECONOMY.
    speed_streak_material = ShaderMaterial.new()
    speed_streak_sent_pace = -1.0
    speed_streak_sent_shape = -1.0
    speed_streak_sent_room = -2
    speed_streak_material.shader = preload("res://shaders/speed_streak.gdshader")
    var streak_x := [0.095,0.165,0.817,0.887]
    for i in range(streak_x.size()):
        var streak := ColorRect.new()
        streak.name = "MotionStreak_%d" % i
        streak.anchor_left = float(streak_x[i])
        streak.anchor_right = float(streak_x[i])+0.018
        streak.anchor_top = 0.35+float(i%2)*0.07
        streak.anchor_bottom = 0.63+float(i%2)*0.07
        streak.color = Color(0.65,0.88,1.0,0.0)
        streak.material = speed_streak_material
        streak.mouse_filter = Control.MOUSE_FILTER_IGNORE
        streak.visible = false
        hud_layer.add_child(streak)
        # Keep animated decoration beneath projected racing information,
        # including cues that legitimately reach the side of the viewport.
        hud_layer.move_child(streak,player_locator.get_index())
        speed_stripes.append(streak)
    _build_start_card()
    _build_opening_grid()
    # Floating left joystick + independent right-side boost. Full screen touch
    # pointer IDs protect against releases of unrelated fingers.
    touch_controls = TOUCH_CONTROLS.new()
    touch_controls.name = "MultitouchJoystickAndBoost"
    hud_layer.add_child(touch_controls)
    touch_controls.configure(game)
    refresh_race_console()
    touch_controls.direction_changed.connect(func(v: float):
        game.touch_steer(v,touch_controls.joystick_finger >= 0 or not is_zero_approx(v))
    )
    touch_controls.boost_changed.connect(func(v: bool): game.touch_boost(v))
    boost_label = _text("DRAFT", 17, Color("#a4f4e5"))
    boost_label.hide()
    boost_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
    boost_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    boost_label.anchor_top = 0.625
    boost_label.anchor_bottom = 0.666
    hud_layer.add_child(boost_label)
    var cam_button = _action(_race_words("CAMERA","CAMÉRA"), Color("#353944"))
    cam_button.name = "RaceCamera"
    cam_button.accessibility_name = _race_words("Change race camera","Changer la caméra de course")
    cam_button.anchor_left = 0.790
    cam_button.anchor_right = 0.900
    cam_button.anchor_top = 0.502
    cam_button.anchor_bottom = 0.618
    cam_button.pressed.connect(func(): game.cycle_camera())
    hud_layer.add_child(cam_button)
    var pause_button = _action("Ⅱ", Color("#353944"))
    pause_button.name = "RacePause"
    pause_button.accessibility_name = _race_words("Pause race","Mettre la course en pause")
    pause_button.anchor_left = 0.920
    pause_button.anchor_right = 0.982
    pause_button.anchor_top = 0.502
    pause_button.anchor_bottom = 0.618
    pause_button.pressed.connect(_toggle_pause)
    hud_layer.add_child(pause_button)
    pause_button_ref = pause_button
    touch_controls.protect_hud_actions(cam_button,pause_button)

func _build_start_card() -> void:
    # A compact, quiet side instrument. Its numeral and three shutters
    # communicate the stage without relying on color or covering the pack.
    var card := Panel.new()
    card.name = "GridSignalCard"
    card.anchor_left = 0.016
    card.anchor_right = 0.195
    card.anchor_top = 0.282
    card.anchor_bottom = 0.361
    card.mouse_filter = Control.MOUSE_FILTER_IGNORE
    start_card_style = _surface(Color("#121c28",0.97),Color("#daa774"),8)
    start_card_style.border_width_left = 3
    card.add_theme_stylebox_override("panel",start_card_style)
    hud_layer.add_child(card)

    start_card_title = _text("",13,Color("#efc387"))
    start_card_title.name = "GridCircuit"
    start_card_title.autowrap_mode = TextServer.AUTOWRAP_OFF
    start_card_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
    start_card_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
    start_card_title.anchor_right = 0.56
    start_card_title.offset_left = 12.0
    start_card_title.offset_top = 8.0
    start_card_title.add_theme_font_override("font",FONT_HEAVY)
    card.add_child(start_card_title)

    start_card_ticks = Control.new()
    start_card_ticks.name = "GridSignalShutters"
    start_card_ticks.anchor_right = 0.56
    start_card_ticks.anchor_top = 1.0
    start_card_ticks.anchor_bottom = 1.0
    start_card_ticks.offset_left = 12.0
    start_card_ticks.offset_top = -18.0
    start_card_ticks.offset_bottom = -8.0
    start_card_ticks.mouse_filter = Control.MOUSE_FILTER_IGNORE
    start_card_ticks.draw.connect(_draw_start_card_ticks)
    start_card_ticks.resized.connect(start_card_ticks.queue_redraw)
    card.add_child(start_card_ticks)

    countdown_label = _text("",32,Color("#fff3e4"))
    countdown_label.name = "StartSignal"
    countdown_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
    countdown_label.autowrap_mode = TextServer.AUTOWRAP_OFF
    countdown_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
    countdown_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    countdown_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    countdown_label.anchor_left = 0.57
    countdown_label.anchor_right = 1.0
    countdown_label.anchor_bottom = 1.0
    countdown_label.offset_right = -5.0
    card.add_child(countdown_label)
    card.hide()

func _draw_start_card_ticks() -> void:
    var area := start_card_ticks
    var spacing := 4.0
    var width := maxf((area.size.x-2.0*spacing)/3.0,1.0)
    var inactive := Color("#3d4a57")
    var active := Color("#9cf2cb") if start_card_go else start_card_ink
    for i in range(3):
        var x := float(i)*(width+spacing)
        var rect := Rect2(x,1.0,width,7.0)
        area.draw_rect(rect,inactive)
        if i < start_card_count:
            area.draw_rect(rect,active)
            area.draw_line(Vector2(x+2,1),Vector2(x+width-2,1),
                active.lightened(0.35),1.0)

func _build_opening_grid() -> void:
    opening_grid = _panel()
    opening_grid.name = "GridOpeningPreview"
    opening_grid.anchor_left = 0.335
    opening_grid.anchor_right = 0.665
    opening_grid.anchor_top = 0.109
    opening_grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
    hud_layer.add_child(opening_grid)
    var content := _column(4)
    content.mouse_filter = Control.MOUSE_FILTER_IGNORE
    opening_grid.add_child(content)
    opening_grid_title = _text("",21,TEXT)
    opening_grid_title.autowrap_mode = TextServer.AUTOWRAP_OFF
    opening_grid_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
    opening_grid_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    opening_grid_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
    content.add_child(opening_grid_title)
    opening_grid_lanes = Control.new()
    opening_grid_lanes.custom_minimum_size.y = 19.0
    opening_grid_lanes.mouse_filter = Control.MOUSE_FILTER_IGNORE
    content.add_child(opening_grid_lanes)
    opening_grid_lanes.draw.connect(_draw_opening_grid)
    opening_grid_lanes.resized.connect(opening_grid_lanes.queue_redraw)
    opening_grid_legend = _text("",17,TIME_GAIN)
    opening_grid_legend.autowrap_mode = TextServer.AUTOWRAP_OFF
    opening_grid_legend.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
    opening_grid_legend.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    opening_grid_legend.mouse_filter = Control.MOUSE_FILTER_IGNORE
    content.add_child(opening_grid_legend)
    opening_grid.hide()

func _draw_opening_grid() -> void:
    var lanes := opening_grid_lanes
    var bar := Rect2(Vector2(10.0,0.0),lanes.size-Vector2(20.0,0.0))
    lanes.draw_rect(bar,Color("#805b41"))
    var half_width := OPENING_OBSTACLES.ROAD_HALF_WIDTH-OPENING_OBSTACLES.CLEARANCE
    for gap in opening_grid_gaps:
        var pixels := (gap+Vector2.ONE*half_width)*bar.size.x/(2.0*half_width)
        var slot := Rect2(bar.position.x+pixels.x,0.0,pixels.y-pixels.x,bar.size.y)
        lanes.draw_rect(slot,Color("#3f7269"))
        var center := slot.get_center()
        var flank := minf(6.0,slot.size.x*0.23)
        var tip := center-Vector2(0.0,4.0)
        lanes.draw_line(center+Vector2(-flank,3.0),tip,TIME_GAIN,2.0,true)
        lanes.draw_line(tip,center+Vector2(flank,3.0),TIME_GAIN,2.0,true)
    lanes.draw_rect(bar,Color("#c9a175"),false,1.0)
    # A white dot is the player's lateral start position, not a lane
    # recommendation. Keep it below the gap chevrons.
    if is_finite(opening_grid_spawn):
        var x := bar.position.x+(opening_grid_spawn+half_width)*bar.size.x/(2.0*half_width)
        var at := Vector2(clampf(x,bar.position.x+5.0,bar.end.x-5.0),bar.end.y-3.0)
        lanes.draw_circle(at,5.0,Color("#161d26"),true,-1.0,true)
        lanes.draw_circle(at,3.3,Color("#fff6e2"),true,-1.0,true)

func _show_opening_grid() -> void:
    var art: MeshInstance3D = game.opening_obstacle_art
    remaining_label.text = _race_words("%s  •  LAYOUT %d / 3","%s  •  TRACÉ %d / 3") % [
        game.track_title(),game.built_variation+1]
    if not is_instance_valid(art) or art.entry_gaps.is_empty():
        return
    opening_grid_gaps = art.entry_gaps
    opening_grid_spawn = NAN
    if woodworks_guide_active and is_instance_valid(game.player):
        var lateral := art.to_local(game.player.global_position).x
        if is_finite(lateral):
            var half_width := OPENING_OBSTACLES.ROAD_HALF_WIDTH-OPENING_OBSTACLES.CLEARANCE
            opening_grid_spawn = clampf(lateral,-half_width,half_width)
    opening_grid_legend.text = (_race_words("WHITE DOT: YOU  •  AIM FOR A CHEVRON","POINT BLANC : TOI  •  VISE UN CHEVRON")
        if is_finite(opening_grid_spawn) else _race_words("AIM FOR A MINT GAP","VISE UNE OUVERTURE VERTE"))
    var distance := maxi(0,ceili(game.race_start_z-art.entry_z))
    var pattern: String = art.layout_name
    if race_ui_fr:
        pattern = {
            "SLALOM BLOCKS":"SLALOM ENTRE LES BLOCS",
            "PEG ROWS":"RANGÉES DE PICOTS",
            "POSTS & PADDLE":"POTEAUX ET PALETTE"
        }.get(pattern,"PREMIERS OBSTACLES")
    opening_grid_title.text = _race_words("%s  •  ENTRY %d m","%s  •  À %d m") % [pattern,distance]
    remaining_label.add_theme_color_override("font_color",COURSE_BRIEFING.TRACK_COLORS[game.selected_track])
    opening_grid_lanes.queue_redraw()
    opening_grid.show()
    course_progress.hide()
    race_radar.hide()

func _hide_opening_grid() -> void:
    opening_grid.hide()
    opening_grid_spawn = NAN
    course_progress.show()
    race_radar.show()
    remaining_label.add_theme_color_override("font_color",TEXT)

func _setting_toggle(english: String, french: String, enabled: bool) -> String:
    return _race_words(english+": "+("ON" if enabled else "OFF"),
        french+" : "+("OUI" if enabled else "NON"))

func _set_setting_caption(button: Button, caption: String) -> void:
    button.text = caption
    button.accessibility_name = caption

func _steering_caption() -> String:
    return _race_words("STEERING: "+["SOFT","NORMAL","SHARP"][sensitivity_index],
        "DIRECTION : "+["DOUCE","NORMALE","VIVE"][sensitivity_index])

func _hand_caption() -> String:
    return _race_words("LAYOUT: LEFT-HAND","COMMANDES : GAUCHER") if left_handed else (
        _race_words("LAYOUT: RIGHT-HAND","COMMANDES : DROITIER"))

func _quality_caption() -> String:
    if not race_ui_fr:
        return "GRAPHICS: "+game.graphics_mode_label()
    var names := ["ÉCONOMIE","ÉQUILIBRÉ","ULTRA"]
    if game.graphics_setting == 3:
        return "QUALITÉ : AUTO ("+["ÉCO.","ÉQUIL.","ULTRA"][game.graphics_quality]+")"
    return "QUALITÉ : "+names[game.graphics_setting]

func _refresh_menu_controls_hint() -> void:
    if is_instance_valid(menu_controls_hint):
        menu_controls_hint.text = (_race_words("Right thumb: steer   /   Left thumb: boost",
            "Pouce droit : diriger   /   Pouce gauche : turbo") if left_handed else
            _race_words("Left thumb: steer   /   Right thumb: boost",
                "Pouce gauche : diriger   /   Pouce droit : turbo"))

func _motion_preference_text() -> String:
    if reduced_motion:
        return _race_words("CAMERA: CALM","CAMÉRA : STABLE")
    return _race_words("CAMERA: DYNAMIC","CAMÉRA : DYNAMIQUE")

func _calm_camera_hint() -> String:
    return _race_words(
        "Steadier chase view without zoom or pans toward rivals",
        "Vue de poursuite plus stable, sans zoom ni recadrage vers les rivaux")

func _refresh_motion_preference() -> void:
    var content := _motion_preference_text()
    if is_instance_valid(reduced_motion_button):
        reduced_motion_button.text = content
        reduced_motion_button.accessibility_name = content
    if is_instance_valid(pause_motion_button):
        pause_motion_button.text = content
        pause_motion_button.accessibility_name = content

func _toggle_reduced_motion() -> void:
    reduced_motion = not reduced_motion
    _refresh_motion_preference()
    _save_controls_config()

func _load_controls_config() -> void:
    var settings := ConfigFile.new()
    if settings.load("user://marble_settings.cfg") == OK:
        sensitivity_index = clampi(int(settings.get_value("controls","sensitivity",1)),0,2)
        left_handed = bool(settings.get_value("controls","left_handed",false))
        reduced_motion = bool(settings.get_value("controls","reduced_motion",false))
        woodworks_guide_seen = bool(settings.get_value("controls","woodworks_guide_seen",false))
    _refresh_motion_preference()
    touch_controls.sensitivity = SENSITIVITIES[sensitivity_index]
    touch_controls.left_handed = left_handed
    _set_setting_caption(sensitivity_button,_steering_caption())
    _set_setting_caption(hand_button,_hand_caption())
    _refresh_menu_controls_hint()

func _save_controls_config() -> void:
    var settings := ConfigFile.new()
    settings.load("user://marble_settings.cfg")
    settings.set_value("controls","sensitivity",sensitivity_index)
    settings.set_value("controls","left_handed",left_handed)
    settings.set_value("controls","reduced_motion",reduced_motion)
    settings.set_value("controls","woodworks_guide_seen",woodworks_guide_seen)
    settings.save("user://marble_settings.cfg")

func _sensitivity_pressed() -> void:
    sensitivity_index = (sensitivity_index+1)%3
    touch_controls.sensitivity = SENSITIVITIES[sensitivity_index]
    _set_setting_caption(sensitivity_button,_steering_caption())
    _save_controls_config()

func _hand_pressed() -> void:
    left_handed = not left_handed
    touch_controls.release_all()
    touch_controls.left_handed = left_handed
    _set_setting_caption(hand_button,_hand_caption())
    _refresh_menu_controls_hint()
    _save_controls_config()

func _pause_metric(parent: HBoxContainer, label: String, name_id: String) -> Label:
    var tile := PanelContainer.new()
    tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    var style := _surface(Color("#192738"),Color("#48617a",0.58),8)
    style.content_margin_top = 7
    style.content_margin_bottom = 7
    tile.add_theme_stylebox_override("panel",style)
    parent.add_child(tile)
    var col := _column(0)
    tile.add_child(col)
    var caption := _text(label,15,Color("#c1d0df"))
    caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    col.add_child(caption)
    var value := _text("",27,Color("#fff6e8"))
    value.name = name_id
    value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    col.add_child(value)
    return value

func _build_pause_menu() -> void:
    pause_layer = Control.new()
    pause_layer.name = "RacePauseMenu"
    pause_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    pause_layer.mouse_filter = Control.MOUSE_FILTER_STOP
    root.add_child(pause_layer)
    pause_layer.add_child(_shade())

    var panel := _panel()
    panel.name = "PauseDashboard"
    panel.anchor_left = 0.235
    panel.anchor_right = 0.765
    panel.anchor_top = 0.12
    panel.anchor_bottom = 0.88
    pause_layer.add_child(panel)
    var card := _surface(Color("#101a28",0.98),Color("#8c684e"),14)
    card.border_width_top = 3
    card.content_margin_left = 22
    card.content_margin_right = 22
    card.content_margin_top = 18
    card.content_margin_bottom = 18
    panel.add_theme_stylebox_override("panel",card)

    var col := _column(10)
    panel.add_child(col)
    var heading_row := HBoxContainer.new()
    heading_row.add_theme_constant_override("separation",10)
    col.add_child(heading_row)
    var header := _text(_race_words("RACE PAUSED","COURSE EN PAUSE"),31,ORANGE)
    header.name = "PauseHeading"
    header.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    heading_row.add_child(header)
    pause_audio_button = _action(_audio_menu_caption(),Color("#292e39"))
    pause_audio_button.name = "PauseAudioPreference"
    pause_audio_button.custom_minimum_size = Vector2(94,50)
    pause_audio_button.add_theme_font_size_override("font_size",17)
    pause_audio_button.tooltip_text = _race_words(
        "Adjust music and game sounds without leaving this race",
        "Règle la musique et les sons sans quitter la course")
    pause_audio_button.accessibility_name = pause_audio_button.text
    pause_audio_button.pressed.connect(_show_audio_settings.bind(pause_audio_button))
    heading_row.add_child(pause_audio_button)
    pause_motion_button = _action(_motion_preference_text(),Color("#292e39"))
    pause_motion_button.name = "PauseCameraPreference"
    pause_motion_button.custom_minimum_size = Vector2(188,50)
    pause_motion_button.add_theme_font_size_override("font_size",17)
    pause_motion_button.tooltip_text = _calm_camera_hint()
    pause_motion_button.accessibility_name = pause_motion_button.text
    pause_motion_button.pressed.connect(_toggle_reduced_motion)
    heading_row.add_child(pause_motion_button)
    pause_details = _text("",18,Color("#d5e0ed"))
    pause_details.name = "PauseDetails"
    col.add_child(pause_details)

    var metrics := HBoxContainer.new()
    metrics.add_theme_constant_override("separation",8)
    col.add_child(metrics)
    pause_rank = _pause_metric(metrics,"POSITION","PausedRank")
    pause_time = _pause_metric(metrics,_race_words("ELAPSED","TEMPS"),"PausedElapsed")
    pause_boost = _pause_metric(metrics,_race_words("BOOST","TURBO"),"PausedBoost")
    var progress := _column(4)
    col.add_child(progress)
    pause_progress_caption = _text("",16,Color("#c1d0df"))
    pause_progress_caption.name = "PausedCourseProgressCaption"
    progress.add_child(pause_progress_caption)
    pause_progress = _progress_bar(Color("#f3b45d"))
    pause_progress.name = "PausedRaceProgress"
    pause_progress.custom_minimum_size.y = 9
    progress.add_child(pause_progress)

    var notice := PanelContainer.new()
    var notice_style := _surface(Color("#202a36"),Color("#887258",0.60),8)
    notice_style.border_width_left = 3
    notice_style.content_margin_top = 8
    notice_style.content_margin_bottom = 8
    notice.add_theme_stylebox_override("panel",notice_style)
    col.add_child(notice)
    var copy := _column(2)
    notice.add_child(copy)
    pause_notice_title = _text("",17,Color("#ffc984"))
    pause_notice_title.name = "PausedNoticeHeading"
    copy.add_child(pause_notice_title)
    pause_obstacle_hint = _text("",18,TEXT)
    pause_obstacle_hint.name = "PausedHazardHint"
    copy.add_child(pause_obstacle_hint)

    var spacer := Control.new()
    spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
    spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
    col.add_child(spacer)

    pause_resume_button = _action(_race_words("RESUME RACE","REPRENDRE"),ORANGE,Color("#261b10"))
    pause_resume_button.name = "Resume"
    pause_resume_button.custom_minimum_size.y = 72
    pause_resume_button.pressed.connect(resume_race)
    col.add_child(pause_resume_button)
    var secondary := HBoxContainer.new()
    secondary.add_theme_constant_override("separation",9)
    col.add_child(secondary)
    var restart := _action(_race_words("RETRY THIS LAYOUT","REJOUER CE TRACÉ"),Color("#384b59"))
    restart.name = "Restart"
    restart.custom_minimum_size.y = 64
    restart.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    restart.add_theme_font_size_override("font_size",19)
    restart.pressed.connect(_restart_from_pause)
    secondary.add_child(restart)

    var exit := _action(_race_words("MAIN MENU","MENU PRINCIPAL"),Color("#2b3544"))
    exit.name = "Exit"
    exit.custom_minimum_size.y = 64
    exit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    exit.add_theme_font_size_override("font_size",19)
    exit.pressed.connect(_leave_from_pause)
    secondary.add_child(exit)
    pause_layer.visible = false

func _pause_snapshot() -> void:
    # Pure presentation readout. Race pause / touch release order is not
    # coupled to layout, duration formatting, or the ahead-of-racer notice.
    var has_player := is_instance_valid(game.player)
    var at: Vector3 = game.player.global_position if has_player else Vector3.ZERO
    var percentage := int(clampf(-at.z/absf(game.FINISH_Z)*100.0,0.0,100.0)) if has_player else 0
    var seconds := int(game.player_elapsed_time())
    var perk: String = game.selected_perk
    for i in range(PERKS.size()):
        if PERKS[i][0] == perk:
            perk = _prep_perk_name(i)
            break
    pause_details.text = "%s  ·  %s  ·  %s" % [game.track_title(),
        _race_words("LAYOUT %d / 3","TRACÉ %d / 3") % (game.built_variation+1),perk.to_upper()]
    var rank: int = game.player_rank() if has_player else -1
    pause_rank.text = "%d / %d" % [rank,game.MARBLE_COUNT] if rank > 0 else "—"
    pause_time.text = "%02d:%02d" % [seconds/60,seconds%60]
    pause_boost.text = "%d%%" % int(game.boost_energy*100.0)
    pause_progress_caption.text = _race_words("COURSE PROGRESS  ·  %d%%",
        "PROGRESSION  ·  %d%%") % percentage
    pause_progress.value = percentage

    var route: Dictionary = {}
    var upcoming: Dictionary = {}
    if has_player:
        if is_instance_valid(game.shortcut_route):
            route = game.shortcut_route.shortcut_hint(at,bridge_approach_active)
        var downstream_limit: float = SHORTCUT_ROUTE.EXIT_Z if route.get("mode","") == "merge" else INF
        upcoming = game.upcoming_hazard(at.z,downstream_limit)
    _pause_notice(route,upcoming)

func _pause_notice(route: Dictionary, upcoming: Dictionary) -> void:
    if game.race_state == "COUNTDOWN":
        pause_notice_title.text = _race_words("AT THE START","AU DÉPART")
        pause_obstacle_hint.text = _race_words("Aim for a gap in the pack before using boost.",
            "Vise un passage libre dans le peloton avant d’utiliser le turbo.")
        return
    if route.get("mode","") == "merge" and int(route["distance"]) <= 25:
        var right: bool = route.get("side","") == "RIGHT"
        pause_notice_title.text = _race_words("BRIDGE MERGE %s  ·  %d m","RETOUR EN PISTE %s  ·  %d m") % [
            _race_words("RIGHT","À DROITE") if right else _race_words("LEFT","À GAUCHE"),int(route["distance"])]
        pause_obstacle_hint.text = _race_words("Follow the bridge edge and leave room for traffic.",
            "Suis la voie du pont et laisse de la place aux autres billes.")
        return
    if upcoming.is_empty():
        pause_notice_title.text = _race_words("ON RESUME","À LA REPRISE")
        pause_obstacle_hint.text = _race_words("Set your line before you boost.",
            "Place ta bille avant d’utiliser le turbo.")
        return
    var key: String = upcoming.get("kind","EDGE")
    var names := {"SWEEPING ARM":_race_words("SWEEPING ARM","BRAS MOBILE"),
        "ICE SHUTTER":_race_words("ICE SHUTTER","HERSE DE GLACE"),
        "FORGE PISTON":_race_words("FORGE PISTON","PISTON DE LA FORGE"),
        "EDGE":_race_words("EDGE OBSTACLE","OBSTACLE DE BORD")}
    var heading: String = names.get(key,_race_words("OBSTACLE AHEAD","OBSTACLE EN VUE"))
    var is_timed := upcoming.has("index")
    var side := ""
    # A moving gate can switch sides before arrival. Only fixed obstacles
    # get an approach side here; no paused snapshot promises a safe lane.
    if not is_timed:
        var flank: String = upcoming.get("side","")
        if flank == "RIGHT":
            side = _race_words(" RIGHT"," À DROITE")
        elif flank == "LEFT":
            side = _race_words(" LEFT"," À GAUCHE")
    pause_notice_title.text = "%s%s  ·  %d m" % [heading,side,int(upcoming.get("distance",0))]
    pause_obstacle_hint.text = _race_words("Watch its movement before using boost.",
        "Observe son mouvement avant d’utiliser le turbo.") if is_timed else _race_words(
        "Leave room between your marble and the marked edge.",
        "Laisse de l’espace entre ta bille et le bord signalé.")

func pause_race() -> void:
    if not is_instance_valid(game):
        return
    if game.net.is_active():
        return # Multiplayer sessions cannot freeze the authoritative server.
    if game.race_state not in ["RACING","COUNTDOWN"] or get_tree().paused:
        return
    # Release individual pointers before stopping physics, so boost cannot latch.
    touch_controls.release_all()
    game.clear_driver_inputs()
    _pause_snapshot()
    _set_setting_caption(pause_audio_button,_audio_menu_caption())
    rival_marker.hide()
    pause_layer.visible = true
    game.suspend_frame_sampling()
    get_tree().paused = true

func resume_race() -> void:
    if not is_instance_valid(pause_layer):
        return
    pause_layer.visible = false
    get_tree().paused = false
    touch_controls.release_all()

func _restart_from_pause() -> void:
    resume_race()
    game.retry_current_layout(game.practice_sector)

func _leave_from_pause() -> void:
    resume_race()
    game.return_to_menu()

func _toggle_pause() -> void:
    if game.net.is_active():
        if online_leave_layer.visible:
            _close_online_leave()
        elif game.race_state in ["RACING", "COUNTDOWN"]:
            touch_controls.release_all()
            game.clear_driver_inputs()
            touch_controls.enabled = false
            online_leave_layer.show()
            online_stay_button.grab_focus()
        return
    if get_tree().paused and pause_layer.visible:
        resume_race()
    else:
        pause_race()

func _unhandled_input(event: InputEvent) -> void:
    if audio_settings_dialog.visible:
        if event.is_action_pressed("ui_cancel"):
            _back_audio_settings()
        # P resumes a paused race elsewhere, never underneath this modal.
        if event.is_action_pressed("ui_cancel") or (
                event is InputEventKey and event.keycode == KEY_P):
            get_viewport().set_input_as_handled()
        return
    if event.is_action_pressed("ui_cancel") and sector_map_panel.is_visible_in_tree():
        _close_sector_map()
        get_viewport().set_input_as_handled()
        return
    if (event.is_action_pressed("ui_cancel") or (
        event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_P
    )) and (game.race_state in ["RACING","COUNTDOWN"]):
        _toggle_pause()
        get_viewport().set_input_as_handled()

func _input(event: InputEvent) -> void:
    if is_instance_valid(course_preparation) and course_preparation.visible:
        if event.is_action_pressed("ui_cancel"):
            _cancel_course_preparation()
        get_viewport().set_input_as_handled()

func _system_back() -> void:
    # Android Back is navigation, not a command to discard the current race.
    # Dismiss the topmost overlay before inspecting the gameplay state.
    if course_preparation.visible:
        _cancel_course_preparation()
    elif audio_settings_dialog.visible:
        _back_audio_settings()
    elif duel_card_dialog.visible:
        duel_card_dialog.hide()
    elif duel_dialog.visible:
        duel_dialog.hide()
    elif is_instance_valid(performance_report_dialog) and performance_report_dialog.visible:
        performance_copy_request += 1
        performance_report_dialog.hide()
    elif sector_map_panel.is_visible_in_tree():
        _close_sector_map()
    elif online_leave_layer.visible:
        _close_online_leave()
    elif game.race_state in ["RACING","COUNTDOWN"]:
        _toggle_pause()
    elif results_layer.visible:
        if results_scroll.visible:
            _set_result_details(false)
        elif not game.net.is_active():
            game.return_to_menu()
        # Keep the existing explicit Leave button for a live online room.
    elif lan_layer.visible:
        _leave_multiplayer()
    elif perks_layer.visible or backup_layer.visible or skin_shop_layer.visible:
        show_menu()
    elif menu_layer.visible and game.race_state == "MENU" and not game.net.is_active():
        get_tree().quit()

func _release_after_focus_loss() -> void:
    _cancel_course_preparation(false)
    # A system overlay can take focus without pausing the app or sending
    # final touch events. Leave the race/room running until a true pause.
    if is_instance_valid(game) and is_instance_valid(touch_controls) and (
        game.race_state in ["RACING","COUNTDOWN"]):
        touch_controls.release_all()
        game.clear_driver_inputs()

func _notification(what: int) -> void:
    if what == MainLoop.NOTIFICATION_APPLICATION_FOCUS_OUT:
        _release_after_focus_loss()
    elif what == MainLoop.NOTIFICATION_APPLICATION_PAUSED:
        _cancel_course_preparation()
        if is_instance_valid(game) and is_instance_valid(pause_layer):
            if game.net.is_active():
                game.net.leave_room("Disconnected on backgrounding")
            else:
                pause_race()

func _build_online_leave_dialog() -> void:
    online_leave_layer = Control.new()
    online_leave_layer.name = "OnlineLeaveDialog"
    online_leave_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    online_leave_layer.mouse_filter = Control.MOUSE_FILTER_STOP
    root.add_child(online_leave_layer)
    online_leave_layer.add_child(_shade())

    var panel := _panel()
    panel.anchor_left = 0.29
    panel.anchor_right = 0.71
    panel.anchor_top = 0.30
    panel.anchor_bottom = 0.70
    online_leave_layer.add_child(panel)
    var column := _column(12)
    panel.add_child(column)
    var title := _text(_race_words("LEAVE ONLINE RACE?","QUITTER LA COURSE ?"),34,ORANGE)
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    column.add_child(title)
    var description := _text(_race_words("The race keeps running. Leave Race returns you to solo.",
        "La course continue. Quitte-la pour revenir en solo."),21,DIM)
    description.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    column.add_child(description)
    online_stay_button = _action(_race_words("KEEP RACING","CONTINUER LA COURSE"), ORANGE, Color("#251b0d"))
    online_stay_button.pressed.connect(_close_online_leave)
    column.add_child(online_stay_button)
    var leave := _action(_race_words("LEAVE RACE","QUITTER LA COURSE"))
    leave.name = "ConfirmLeaveRace"
    leave.pressed.connect(_leave_multiplayer)
    column.add_child(leave)
    online_leave_layer.hide()

func _close_online_leave() -> void:
    if not online_leave_layer.visible:
        return
    online_leave_layer.hide()
    touch_controls.enabled = not is_instance_valid(game.player) or not game.player.finished

func _build_results() -> void:
    results_layer = Control.new()
    results_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root.add_child(results_layer)
    results_layer.add_child(_shade())
    var panel = _panel()
    panel.anchor_left = 0.17
    panel.anchor_right = 0.83
    panel.anchor_top = 0.04
    panel.anchor_bottom = 0.96
    results_layer.add_child(panel)
    results_card = panel
    var col = _column(8)
    panel.add_child(col)
    result_banner = PanelContainer.new()
    result_banner.name = "RaceResultTicket"
    result_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
    col.add_child(result_banner)
    var banner_row := HBoxContainer.new()
    banner_row.add_theme_constant_override("separation",14)
    banner_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
    result_banner.add_child(banner_row)
    result_badge = PanelContainer.new()
    result_badge.name = "RaceResultMedal"
    result_badge.custom_minimum_size = Vector2(92,75)
    result_badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    result_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
    banner_row.add_child(result_badge)
    result_medal = _text("",30)
    result_medal.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    result_medal.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    result_medal.autowrap_mode = TextServer.AUTOWRAP_OFF
    result_medal.mouse_filter = Control.MOUSE_FILTER_IGNORE
    result_badge.add_child(result_medal)
    var results_copy := _column(1)
    results_copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    results_copy.alignment = BoxContainer.ALIGNMENT_CENTER
    results_copy.mouse_filter = Control.MOUSE_FILTER_IGNORE
    banner_row.add_child(results_copy)
    result_header = _text("RACE RESULTS",23,ORANGE)
    result_header.mouse_filter = Control.MOUSE_FILTER_IGNORE
    results_copy.add_child(result_header)
    _build_result_showcase(results_copy,banner_row)
    result_overview = _text("",46)
    result_overview.name = "RaceResultOverview"
    result_overview.mouse_filter = Control.MOUSE_FILTER_IGNORE
    result_overview.autowrap_mode = TextServer.AUTOWRAP_OFF
    results_copy.add_child(result_overview)
    result_context = _track_card_line("",16,Color("#c1ccd7"))
    result_context.name = "RaceResultContext"
    results_copy.add_child(result_context)
    result_photo_finish = _text("",21,Color("#f6e8b6"))
    result_photo_finish.name = "PhotoFinishResult"
    result_photo_finish.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    result_photo_finish.autowrap_mode = TextServer.AUTOWRAP_OFF
    result_photo_finish.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
    result_photo_finish.hide()
    col.add_child(result_photo_finish)
    # A compact, one-line award strip shows only earned achievements.
    # It replaces empty space rather than competing with the race actions.
    result_highlight_panel = PanelContainer.new()
    result_highlight_panel.name = "EarnedRaceHighlight"
    result_highlight_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
    result_highlight_panel.hide()
    result_highlight = _track_card_line("",15,Color("#f6e8b6"))
    result_highlight.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    result_highlight.mouse_filter = Control.MOUSE_FILTER_IGNORE
    result_highlight_panel.add_child(result_highlight)
    result_highlight_panel.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
    results_copy.add_child(result_highlight_panel)
    # Keep one next action above the fixed race buttons. Full splits,
    # rankings and mastery live behind an explicit, scrollable detail view.
    result_focus = _column(10)
    result_focus.name = "RaceResultFocus"
    result_focus.alignment = BoxContainer.ALIGNMENT_CENTER
    result_focus.size_flags_vertical = Control.SIZE_EXPAND_FILL
    col.add_child(result_focus)
    result_rec_analysis = PanelContainer.new()
    result_rec_analysis.name = "RaceNextActionCard"
    result_rec_analysis.mouse_filter = Control.MOUSE_FILTER_IGNORE
    result_podium = HBoxContainer.new()
    result_podium.name = "FinishedRacePodium"
    result_podium.add_theme_constant_override("separation",7)
    result_podium.mouse_filter = Control.MOUSE_FILTER_IGNORE
    result_podium.hide()
    result_focus.add_child(result_podium)
    for i in 3:
        var place_card := PanelContainer.new()
        place_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        place_card.size_flags_vertical = Control.SIZE_SHRINK_END
        place_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
        result_podium.add_child(place_card)
        result_podium_cards.append(place_card)
        var caption := _column(0)
        caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
        place_card.add_child(caption)
        var rank_label := _text("",16)
        rank_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        rank_label.autowrap_mode = TextServer.AUTOWRAP_OFF
        rank_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
        rank_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
        caption.add_child(rank_label)
        result_podium_ranks.append(rank_label)
        var name_label := _text("",19)
        name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        name_label.autowrap_mode = TextServer.AUTOWRAP_OFF
        name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
        name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
        caption.add_child(name_label)
        result_podium_names.append(name_label)
    # A partial attempt has route progress but never a finish position.
    # This is fixed in the synopsis, not another scroll or result action.
    result_attempt = PanelContainer.new()
    result_attempt.name = "PartialAttemptProgress"
    result_attempt.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var attempt_style := _surface(Color("#182734"),Color("#48617a",0.58),9)
    attempt_style.content_margin_top = 8
    attempt_style.content_margin_bottom = 9
    result_attempt.add_theme_stylebox_override("panel",attempt_style)
    var attempt_col := _column(4)
    result_attempt.add_child(attempt_col)
    result_attempt_caption = _text("",17,Color("#cfdeed"))
    result_attempt_caption.name = "RecordedCheckpointCount"
    attempt_col.add_child(result_attempt_caption)
    result_attempt_progress = _progress_bar(Color("#94d8c9"))
    result_attempt_progress.name = "RecordedCheckpointProgress"
    result_attempt_progress.custom_minimum_size.y = 8
    attempt_col.add_child(result_attempt_progress)
    result_attempt.hide()
    result_focus.add_child(result_attempt)
    result_focus.add_child(result_rec_analysis)
    var focus_column := _column(7)
    result_rec_analysis.add_child(focus_column)
    result_next_title = _text("",23,Color("#b2ebe2"))
    result_next_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    focus_column.add_child(result_next_title)
    result_next_hint = _text("",21)
    result_next_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    focus_column.add_child(result_next_hint)
    result_map_shortcut = _action(_race_words("VIEW SECTOR MAP","CARTE DES SECTEURS"),Color("#375d63"))
    result_map_shortcut.name = "ResultMapShortcut"
    result_map_shortcut.pressed.connect(func():
        if int(game.last_result.get("save_error",OK)) != OK:
            game.retry_result_career_save()
        else:
            _open_sector_map(true)
    )
    result_focus_actions = HBoxContainer.new()
    result_focus_actions.add_theme_constant_override("separation",8)
    result_focus.add_child(result_focus_actions)
    result_practice_shortcut = _action("",Color("#506b55"))
    result_practice_shortcut.name = "PracticeSuggestedSector"
    result_practice_shortcut.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    result_practice_shortcut.add_theme_font_size_override("font_size",17)
    result_practice_shortcut.hide()
    result_practice_shortcut.pressed.connect(_practice_suggested_sector)
    result_focus_actions.add_child(result_practice_shortcut)
    result_map_shortcut.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    result_map_shortcut.add_theme_font_size_override("font_size",17)
    result_focus_actions.add_child(result_map_shortcut)

    var detail_scroll := ScrollContainer.new()
    detail_scroll.name = "RaceResultsScroll"
    results_scroll = detail_scroll
    detail_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    detail_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    detail_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    detail_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
    col.add_child(detail_scroll)
    var detail_column := _column(14)
    detail_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    detail_scroll.add_child(detail_column)
    _build_sector_results(detail_column)
    var summary = _text("",19)
    summary.name = "Summary"
    summary.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    summary.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    detail_column.add_child(summary)
    result_details_button = _action("RACE DETAILS",Color("#343b47"))
    result_details_button.name = "ToggleRaceDetails"
    result_details_button.pressed.connect(func(): _set_result_details(not results_scroll.visible))
    col.add_child(result_details_button)
    online_rematch_label = _text("",21,Color("#aaf2e5"))
    online_rematch_label.name = "OnlineRematchStatus"
    online_rematch_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    online_rematch_label.hide()
    col.add_child(online_rematch_label)
    online_rematch_hint = _text(_race_words(
        "Stay here to race again, or leave to return to solo.",
        "Reste ici pour rejouer, ou quitte le salon pour revenir en solo."),16,DIM)
    online_rematch_hint.name = "OnlineRematchHint"
    online_rematch_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    online_rematch_hint.autowrap_mode = TextServer.AUTOWRAP_OFF
    online_rematch_hint.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
    online_rematch_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
    online_rematch_hint.hide()
    col.add_child(online_rematch_hint)
    performance_actions = HBoxContainer.new()
    performance_actions.hide()
    col.add_child(performance_actions)
    copy_performance = _action(_race_words("COPY FPS REPORT","COPIER RAPPORT FPS"))
    copy_performance.name = "CopyPerformanceReport"
    copy_performance.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    copy_performance.add_theme_font_size_override("font_size",17)
    copy_performance.pressed.connect(_copy_fps_report)
    performance_actions.add_child(copy_performance)
    compare_performance = _action(_race_words("TEST ECONOMY","TESTER ÉCONOMIE"))
    compare_performance.name = "CompareGraphicsProfile"
    compare_performance.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    compare_performance.add_theme_font_size_override("font_size",17)
    compare_performance.pressed.connect(func():
        var quality := int(game.graphics_setting == 0)
        game.set_graphics_quality(quality)
        _set_setting_caption(quality_button,_quality_caption())
        game.retry_current_layout()
    )
    performance_actions.add_child(compare_performance)
    var race_actions := HBoxContainer.new()
    race_actions.add_theme_constant_override("separation", 10)
    col.add_child(race_actions)
    var replay = _action(_race_words("RETRY SAME LAYOUT","REJOUER CE TRACÉ"), ORANGE, Color("#251b0d"))
    replay.name = "Replay"
    replay.pressed.connect(func(): game.retry_current_layout(game.practice_sector))
    replay.add_theme_font_size_override("font_size",18)
    replay.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    race_actions.add_child(replay)
    replay_button_ref = replay
    next_layout_button = _action(_race_words("NEXT LAYOUT","TRACÉ SUIVANT"), Color("#454c5a"))
    next_layout_button.name = "NextLayout"
    next_layout_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    next_layout_button.pressed.connect(_next_solo_layout)
    race_actions.add_child(next_layout_button)
    duel_share_button = _action(_race_words("CHALLENGE A FRIEND","DÉFIER UN AMI"),Color("#375d63"))
    duel_share_button.name = "ShareFriendDuel"
    duel_share_button.add_theme_font_size_override("font_size",18)
    duel_share_button.pressed.connect(_open_duel_dialog.bind(true))
    race_actions.add_child(duel_share_button)
    next_course_button = _action(_race_words("NEXT CIRCUIT  →","CIRCUIT SUIVANT  →"),Color("#4c6b67"))
    next_course_button.pressed.connect(_request_next_circuit)
    col.add_child(next_course_button)
    var menu = _action("MAIN MENU", Color("#343b47"))
    menu.pressed.connect(_leave_multiplayer)
    col.add_child(menu)
    results_exit_button = menu
    _build_sector_map()

func _build_result_showcase(copy: VBoxContainer, row: HBoxContainer) -> void:
    result_poster_caption = _column(0)
    result_poster_caption.name = "PodiumResultCaption"
    result_poster_caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
    copy.add_child(result_poster_caption)
    result_poster_venue = _text("",13,Color("#c1ccd7"))
    result_poster_venue.mouse_filter = Control.MOUSE_FILTER_IGNORE
    result_poster_venue.autowrap_mode = TextServer.AUTOWRAP_OFF
    var statement := HBoxContainer.new()
    statement.add_theme_constant_override("separation",10)
    statement.mouse_filter = Control.MOUSE_FILTER_IGNORE
    result_poster_caption.add_child(statement)
    result_poster_headline = _text("",23)
    result_poster_headline.mouse_filter = Control.MOUSE_FILTER_IGNORE
    result_poster_headline.autowrap_mode = TextServer.AUTOWRAP_OFF
    statement.add_child(result_poster_headline)
    result_poster_stars = _text("",15,Color("#efe5d2"))
    result_poster_stars.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    result_poster_stars.mouse_filter = Control.MOUSE_FILTER_IGNORE
    result_poster_stars.autowrap_mode = TextServer.AUTOWRAP_OFF
    statement.add_child(result_poster_stars)
    result_poster_venue.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    result_poster_venue.clip_text = true
    result_poster_venue.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
    result_poster_venue.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    statement.add_child(result_poster_venue)
    result_trophy_well = Control.new()
    result_trophy_well.name = "CircuitTrophyWell"
    result_trophy_well.custom_minimum_size = Vector2(132,100)
    result_trophy_well.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    result_trophy_well.mouse_filter = Control.MOUSE_FILTER_IGNORE
    result_trophy_well.clip_contents = true
    result_trophy_well.hide()
    row.add_child(result_trophy_well)
    result_trophy_back = ColorRect.new()
    result_trophy_back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    result_trophy_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var foil := ShaderMaterial.new()
    foil.shader = RESULT_TROPHY_WELL
    result_trophy_back.material = foil
    result_trophy_well.add_child(result_trophy_back)
    result_trophy_art = TextureRect.new()
    result_trophy_art.name = "CircuitTrophyArtwork"
    result_trophy_art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    result_trophy_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    result_trophy_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    result_trophy_art.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
    result_trophy_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
    result_trophy_well.add_child(result_trophy_art)
    _clear_result_showcase()

func _clear_result_showcase() -> void:
    if not is_instance_valid(result_trophy_well):
        return
    _result_layout_revision += 1
    var had_trophy := result_trophy_well.visible
    result_trophy_well.hide()
    if had_trophy:
        _restore_result_card_anchors()
    result_trophy_art.texture = null
    result_trophy_art.modulate = Color.WHITE
    result_poster_caption.modulate = Color.WHITE
    result_poster_caption.hide()
    result_header.show()
    _set_podium_recap_text(false)

func _set_podium_recap_text(compact: bool) -> void:
    # Result focus is hidden in the detailed report; a wrapped label may
    # briefly measure a zero-width parent on the following race/circuit.
    # The premium recap always fits its short lead in a fixed visual row.
    for label in [result_next_title,result_next_hint]:
        if not is_instance_valid(label):
            continue
        label.autowrap_mode = TextServer.AUTOWRAP_OFF if compact else TextServer.AUTOWRAP_WORD_SMART
        label.clip_text = compact
        label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS if compact else (
            TextServer.OVERRUN_NO_TRIMMING)

func _present_result_showcase(place: int, elapsed: float, top_finishers: Array,
        status: Dictionary, tone: Color, duel: bool) -> void:
    if not bool(status.get("finished",false)) or duel or game.net.is_active() or (
        game.graphics_quality <= 0 or performance_actions.visible or place < 1 or place > 3 or (
            not is_finite(elapsed) or elapsed <= 0.0 or top_finishers.size() < place or
            not is_instance_valid(game.player) or top_finishers[place-1] != game.player or (
                not game.player.finished or not is_equal_approx(game.player.finish_time,elapsed)))):
        return
    var venue: int = game.selected_track
    if not _result_trophy_textures.has(venue):
        var path: String = RESULT_TROPHY_IMAGES[venue]
        if ResourceLoader.exists(path,"Texture2D"):
            _result_trophy_textures[venue] = load(path) as Texture2D
    var artwork := _result_trophy_textures.get(venue) as Texture2D
    if artwork == null:
        return
    result_trophy_art.texture = artwork
    var foil := result_trophy_back.material as ShaderMaterial
    foil.set_shader_parameter("venue",venue)
    foil.set_shader_parameter("metal",tone)
    result_poster_venue.text = game.track_title().to_upper()
    result_poster_headline.text = _race_words("VICTORY","VICTOIRE") if place == 1 else "PODIUM"
    result_poster_headline.add_theme_color_override("font_color",tone)
    var stars := clampi(int(status.get("stars",0)),0,3)
    result_poster_stars.visible = stars > 0
    result_poster_stars.text = _race_words("1 STAR","1 ÉTOILE") if stars == 1 else (
        _race_words("%d STARS","%d ÉTOILES") % stars)
    result_header.hide()
    result_poster_caption.show()
    result_trophy_well.show()
    _set_podium_recap_text(true)

func _build_sector_results(parent: VBoxContainer) -> void:
    sector_results = _column(4)
    sector_results.name = "SectorResults"
    sector_results.hide()
    parent.add_child(sector_results)
    sector_result_header = _text("",18,DIM)
    sector_result_header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    sector_results.add_child(sector_result_header)
    sector_result_row = HBoxContainer.new()
    sector_result_row.add_theme_constant_override("separation",6)
    sector_results.add_child(sector_result_row)
    for sector in range(4):
        var cell := PanelContainer.new()
        cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        var style := _surface(CARD,Color(1,1,1,0.09),8)
        style.content_margin_top = 4
        style.content_margin_bottom = 4
        cell.add_theme_stylebox_override("panel",style)
        sector_result_row.add_child(cell)
        var line := _column(0)
        cell.add_child(line)
        var caption := _text("SECTOR %d" % (sector+1),16,DIM)
        caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        line.add_child(caption)
        var time := _text("",23)
        time.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        line.add_child(time)
        sector_result_times.append(time)
        var gap := _text("",18)
        gap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        line.add_child(gap)
        sector_result_gaps.append(gap)
    sector_retry_comparison = _text("",18)
    sector_retry_comparison.name = "SectorRetryComparison"
    sector_retry_comparison.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    sector_results.add_child(sector_retry_comparison)
    passage_retry_comparison = _text("",18)
    passage_retry_comparison.name = "PassageRetryComparison"
    passage_retry_comparison.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    sector_results.add_child(passage_retry_comparison)
    sector_result_hint = _action("",Color("#3e3027"),TIME_LOSS)
    sector_result_hint.name = "ViewSlowestSectorMap"
    sector_result_hint.custom_minimum_size.y = 48.0
    sector_result_hint.add_theme_font_size_override("font_size",20)
    sector_result_hint.pressed.connect(_open_sector_map)
    sector_results.add_child(sector_result_hint)

func _build_sector_map() -> void:
    sector_map_panel = _panel()
    sector_map_panel.name = "SectorMapPanel"
    sector_map_panel.anchor_left = 0.13
    sector_map_panel.anchor_right = 0.87
    sector_map_panel.anchor_top = 0.12
    sector_map_panel.anchor_bottom = 0.88
    results_layer.add_child(sector_map_panel)
    var column := _column(10)
    sector_map_panel.add_child(column)
    sector_map_title = _text("",31,TIME_LOSS)
    column.add_child(sector_map_title)
    sector_map_boundaries = _text("",22)
    column.add_child(sector_map_boundaries)
    sector_map = COURSE_BRIEFING.new()
    sector_map.allow_sector_selection = true
    sector_map.size_flags_vertical = Control.SIZE_EXPAND_FILL
    sector_map.sector_selected.connect(_select_map_sector)
    column.add_child(sector_map)
    column.add_child(_text(_race_words(
        "TAP A SECTOR   •   NUMBERS = COURSE FEATURES   •   CHEVRONS = APPROACH",
        "TOUCHE UN SECTEUR  •  CHIFFRES : REPÈRES  •  CHEVRONS : APPROCHE"),18,DIM))
    sector_map_landmarks = _text("",18)
    sector_map_landmarks.name = "SectorMapLandmarks"
    column.add_child(sector_map_landmarks)
    var choices := HBoxContainer.new()
    choices.name = "SectorChoices"
    choices.add_theme_constant_override("separation",8)
    column.add_child(choices)
    var group := ButtonGroup.new()
    var selected_style := _surface(Color("#59402e"),TIME_LOSS,10)
    var focus_style := _surface(Color.TRANSPARENT,TEXT,10)
    focus_style.set_border_width_all(2)
    for sector in sector_result_times.size():
        var choice := _action(_race_words("SECTOR %d","SECTEUR %d") % (sector+1))
        choice.toggle_mode = true
        choice.button_group = group
        choice.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        choice.add_theme_stylebox_override("pressed",selected_style)
        choice.add_theme_stylebox_override("focus",focus_style)
        choice.pressed.connect(_select_map_sector.bind(sector))
        choices.add_child(choice)
        sector_map_buttons.append(choice)
    var actions := HBoxContainer.new()
    actions.add_theme_constant_override("separation",10)
    column.add_child(actions)
    sector_map_back = _action(_race_words("BACK TO RESULTS","RETOUR AUX RÉSULTATS"))
    sector_map_back.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    sector_map_back.pressed.connect(_close_sector_map)
    actions.add_child(sector_map_back)
    var retry := _action(_race_words("PRACTICE THIS SECTOR","TRAVAILLER CE SECTEUR"),ORANGE,Color("#251b0d"))
    retry.name = "RetryFromSectorMap"
    retry.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    retry.pressed.connect(func(): game.retry_current_layout(sector_map.focused_sector))
    actions.add_child(retry)
    sector_map_panel.hide()

func _open_sector_map(use_recap_target := false) -> void:
    if not results_card.is_visible_in_tree() or not sector_result_hint.visible or (
        not sector_results.visible or game.net.is_active()):
        return
    sector_map.configure(game,game.selected_track,game.built_variation)
    results_card.hide()
    sector_map_panel.show()
    var practice: Dictionary = game.last_result.get("practice_comparison",{})
    var hotspot: Dictionary = practice.get("worst_passage",{})
    var sector := int(practice.get("sector",0))
    if hotspot.is_empty() and slowest_sector >= 0:
        sector = slowest_sector
    recap_map_target = _replay_coaching_sector(game.last_result) if use_recap_target else -1
    _select_map_sector(recap_map_target if recap_map_target >= 0 else sector)

func _select_map_sector(sector: int) -> void:
    if not sector_map_panel.is_visible_in_tree():
        return
    var sector_number := sector+1
    var marker := _race_words("SECTOR %d SIGN","PANNEAU SECTEUR %d")
    var entry := _race_words("START GRID","GRILLE DE DÉPART") if sector == 0 else marker % sector
    var exit := _race_words("FINISH LINE","LIGNE D’ARRIVÉE") if sector == game.CHECKPOINT_Z.size() else (
        marker % sector_number)
    var split := sector_result_times[sector].text
    sector_map_title.text = _race_words("%s  •  LAYOUT %d  •  SECTOR %d  %s",
        "%s  •  TRACÉ %d  •  SECTEUR %d  %s") % [
        game.track_title(),game.built_variation+1,sector_number,
        _localize_route_units(split) if race_ui_fr else split]
    sector_map_boundaries.text = _race_words("ENTRY  %s    →    EXIT  %s",
        "ENTRÉE  %s    →    SORTIE  %s") % [entry,exit]
    if sector == recap_map_target and sector == _replay_coaching_sector(game.last_result):
        var guidance: Dictionary = game.last_result["replay_guidance"]
        sector_map_boundaries.text += "  •  " + _replay_loss_caption(int(guidance["loss_ms"]))
    elif sector_result_gaps[sector].visible:
        var gap := sector_result_gaps[sector].text
        sector_map_title.text += _race_words("  •  %s VS GHOST","  •  %s SUR LE FANTÔME") % (
            _localize_route_units(gap) if race_ui_fr else gap)
    var practice: Dictionary = game.last_result.get("practice_comparison",{})
    var hotspot: Dictionary = practice.get("worst_passage",{}) if int(practice.get("sector",-1)) == sector else {}
    var span := Vector2.ZERO
    if not hotspot.is_empty():
        span = hotspot["span"]
        sector_map_boundaries.text += "  •  PASSAGE %d %s" % [hotspot["number"],_gap_time(hotspot["loss"])]
    sector_map.focus_sector(sector,span)
    var landmark_names := PackedStringArray()
    for landmark in sector_map.sector_landmarks:
        landmark_names.append("%d  %s" % [landmark_names.size()+1,landmark["title"]])
    sector_map_landmarks.text = "   •   ".join(landmark_names)
    sector_map_landmarks.visible = not landmark_names.is_empty()
    sector_map_buttons[sector].button_pressed = true
    sector_map_buttons[sector].grab_focus()

func _close_sector_map() -> void:
    sector_map_panel.hide()
    results_card.show()
    if sector_result_hint.is_visible_in_tree():
        sector_result_hint.grab_focus()
    elif result_map_shortcut.is_visible_in_tree():
        result_map_shortcut.grab_focus()

func _copy_fps_report() -> void:
    if copy_performance.disabled or performance_text.is_empty() or not results_layer.is_visible_in_tree():
        return
    performance_copy_request += 1
    var request := performance_copy_request
    var report := performance_text
    copy_performance.disabled = true
    DisplayServer.clipboard_set(report)
    # Android schedules the clipboard write on its UI thread.
    if OS.get_name() == "Android":
        copy_performance.text = _race_words("COPYING…","COPIE EN COURS…")
        for attempt in range(4):
            await get_tree().create_timer(0.15).timeout
            if request != performance_copy_request:
                return
            if DisplayServer.clipboard_get() == report:
                copy_performance.disabled = false
                copy_performance.text = _race_words("REPORT COPIED","RAPPORT COPIÉ")
                return
    elif DisplayServer.clipboard_get() == report:
        copy_performance.disabled = false
        copy_performance.text = _race_words("REPORT COPIED","RAPPORT COPIÉ")
        return
    copy_performance.disabled = false
    copy_performance.text = _race_words("COPY FPS REPORT","COPIER RAPPORT FPS")
    _show_fps_report(report)

func _show_fps_report(report: String) -> void:
    if sector_map_panel.is_visible_in_tree():
        return
    if not is_instance_valid(performance_report_dialog):
        performance_report_dialog = Control.new()
        performance_report_dialog.name = "FpsReportDialog"
        performance_report_dialog.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
        root.add_child(performance_report_dialog)
        performance_report_dialog.add_child(_shade())
        var panel := _panel()
        panel.anchor_left = 0.09
        panel.anchor_right = 0.91
        panel.anchor_top = 0.11
        panel.anchor_bottom = 0.89
        performance_report_dialog.add_child(panel)
        var column := _column(10)
        panel.add_child(column)
        column.add_child(_text(_race_words("FPS REPORT","RAPPORT FPS"),29,ORANGE))
        column.add_child(_text(_race_words(
            "Clipboard unconfirmed. The full report is below.",
            "Copie non confirmée. Le rapport complet est ci-dessous."),18))
        performance_report_input = TextEdit.new()
        performance_report_input.editable = false
        performance_report_input.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
        performance_report_input.size_flags_vertical = Control.SIZE_EXPAND_FILL
        performance_report_input.add_theme_font_override("font",FONT_REGULAR)
        performance_report_input.add_theme_font_size_override("font_size",19)
        performance_report_input.add_theme_color_override("font_readonly_color",TEXT)
        column.add_child(performance_report_input)
        var close := _action(_race_words("CLOSE REPORT","FERMER LE RAPPORT"))
        close.name = "CloseFpsReport"
        close.pressed.connect(performance_report_dialog.hide)
        column.add_child(close)
    performance_report_input.text = report
    performance_report_dialog.show()
    performance_report_input.grab_focus()

func _continue_championship() -> void:
    var next_index: int = game.selected_track + 1
    game.return_to_menu()
    game.set_track(next_index)
    show_perks()

func _hide_all() -> void:
    _cancel_course_preparation(false)
    online_recovery_banner.hide()
    rival_marker.hide()
    _hide_opening_grid()
    practice_entry_pending = false
    practice_passage_bounds = Vector2.ZERO
    if is_instance_valid(race_radar):
        race_radar.set_practice_passage(Vector2.ZERO)
    practice_hint_ready = false
    practice_landmarks.clear()
    practice_farthest_z = INF
    if is_instance_valid(touch_controls):
        touch_controls.release_all()
        game.clear_driver_inputs()
    if is_instance_valid(online_leave_layer):
        _close_online_leave()
    menu_layer.visible = false
    perks_layer.visible = false
    hud_layer.visible = false
    if result_reveal != null and result_reveal.is_valid():
        result_reveal.kill()
    _clear_result_showcase()
    if is_instance_valid(result_header):
        result_header.modulate = Color.WHITE
    if is_instance_valid(result_overview):
        result_overview.modulate = Color.WHITE
    if is_instance_valid(result_highlight_panel):
        result_highlight_panel.modulate = Color.WHITE
        result_highlight_panel.hide()
    results_layer.visible = false
    sector_map_panel.hide()
    results_card.show()
    performance_copy_request += 1
    if is_instance_valid(performance_report_dialog):
        performance_report_dialog.hide()
    if is_instance_valid(duel_card_dialog):
        _duel_card_code = ""
        duel_card_dialog.hide()
    if is_instance_valid(duel_dialog):
        duel_dialog.hide()
    if is_instance_valid(audio_settings_dialog) and audio_settings_dialog.visible:
        _close_audio_settings()
        if audio_settings_dialog.visible:
            _dismiss_audio_settings()
    if is_instance_valid(lan_layer):
        lan_layer.visible = false
    if is_instance_valid(pause_layer):
        pause_layer.visible = false
    if is_instance_valid(backup_layer):
        backup_layer.visible = false
    if is_instance_valid(skin_shop_layer):
        skin_shop_layer.visible = false

func show_menu() -> void:
    if get_tree().paused:
        get_tree().paused = false
    _hide_all()
    _refresh_career_menu()
    menu_layer.visible = true

func _quick_perk() -> String:
    return selected_name if not selected_name.is_empty() else "Grip Tape"

func _quick_solo_race() -> void:
    if game.race_state != "MENU" or game.net.is_active() or not menu_layer.visible or (
        backup_layer.visible or skin_shop_layer.visible or duel_dialog.visible or
        audio_settings_dialog.visible or
        not game.career.is_unlocked(game.selected_track)):
        return
    _start_solo_layout(_quick_perk(),menu_quick_race)

func _start_prepared_solo_race() -> void:
    if not perks_layer.visible or start_button.disabled or game.race_state != "MENU" or game.net.is_active():
        return
    _start_solo_layout(selected_name,start_button)

func _start_solo_layout(perk: String, opener: Control) -> void:
    var layout: int = game.race_variation
    _prepare_course(game.start_race.bind(perk),opener,game.selected_track,layout,
        game.needs_course_setup_for_layout(layout))

func _next_solo_layout() -> void:
    if not results_layer.visible or game.race_state != "RESULTS" or game.net.is_active():
        return
    if game.practice_sector >= 0:
        game.retry_current_layout()
        return
    var layout: int = game.race_variation
    _prepare_course(game.restart_race,next_layout_button,game.selected_track,layout,
        game.friend_challenge.is_empty() and game.needs_course_setup_for_layout(layout))

func _request_next_circuit() -> void:
    var track: int = game.selected_track+1
    if not results_layer.visible or game.race_state != "RESULTS" or game.net.is_active() or (
            not game.career.is_unlocked(track)):
        return
    _prepare_course(_continue_championship,next_course_button,track,0,true)

func _build_course_preparation() -> void:
    course_preparation = Control.new()
    course_preparation.name = "CoursePreparation"
    course_preparation.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    course_preparation.focus_mode = Control.FOCUS_ALL
    course_preparation.mouse_filter = Control.MOUSE_FILTER_STOP
    course_preparation.accessibility_name = _race_words("Preparing course","Préparation du circuit")
    root.add_child(course_preparation)
    course_preparation.add_child(_shade())
    var panel := _panel()
    panel.anchor_left = 0.5
    panel.anchor_right = 0.5
    panel.anchor_top = 0.5
    panel.anchor_bottom = 0.5
    panel.offset_left = -241
    panel.offset_right = 241
    panel.offset_top = -64
    panel.offset_bottom = 64
    course_preparation.add_child(panel)
    var copy := _column(6)
    copy.alignment = BoxContainer.ALIGNMENT_CENTER
    panel.add_child(copy)
    var title := _text(_race_words("PREPARING COURSE","PRÉPARATION DU CIRCUIT"),28,ORANGE)
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title.autowrap_mode = TextServer.AUTOWRAP_OFF
    copy.add_child(title)
    course_preparation_detail = _text("",18)
    course_preparation_detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    course_preparation_detail.autowrap_mode = TextServer.AUTOWRAP_OFF
    copy.add_child(course_preparation_detail)
    course_preparation.hide()

func _cancel_course_preparation(restore_focus := true) -> void:
    if not is_instance_valid(course_preparation) or not course_preparation.visible:
        return
    course_preparation_revision += 1
    course_preparation.hide()
    if restore_focus and is_instance_valid(course_preparation_opener) and course_preparation_opener.is_visible_in_tree():
        course_preparation_opener.grab_focus()
    course_preparation_opener = null

func _prepare_course(action: Callable, opener: Control, track: int, layout: int, rebuild: bool) -> void:
    if course_preparation.visible:
        return
    if not rebuild or DisplayServer.get_name() == "headless":
        action.call()
        return
    # Draw real acknowledgement before the synchronous scene build. No
    # artificial wait on the existing board, and no speculative build.
    var original_state: String = game.race_state
    var original_track: int = game.selected_track
    var original_layout: int = game.race_variation
    var original_board: Node3D = game.board
    course_preparation_revision += 1
    var revision := course_preparation_revision
    course_preparation_opener = opener
    course_preparation_detail.text = "%s  ·  %s" % [
        game.TRACK_NAMES[track],_race_words("LAYOUT %d / 3","TRACÉ %d / 3") % (layout+1)
    ]
    course_preparation.show()
    course_preparation.grab_focus()
    var tree := get_tree()
    await RenderingServer.frame_post_draw
    if revision != course_preparation_revision or not is_inside_tree():
        return
    await tree.process_frame
    if revision != course_preparation_revision:
        return
    if not is_instance_valid(game) or game.net.is_active() or game.race_state != original_state or (
            game.selected_track != original_track or game.race_variation != original_layout or
            game.board != original_board or not is_instance_valid(opener) or not opener.is_visible_in_tree()):
        _cancel_course_preparation()
        return
    _cancel_course_preparation(false)
    action.call()

func show_perks() -> void:
    _hide_all()
    _refresh_mastery_preview()
    # A first-time player can start immediately with the control-oriented
    # perk, while every explicit choice persists through subsequent visits.
    if selected_name.is_empty():
        _choose_perk("Grip Tape")
    if is_instance_valid(course_briefing):
        course_briefing.configure(game,game.selected_track,game.race_variation,race_ui_fr)
        briefing_title.text = game.track_title()
        var bridge := _race_words("RIGHT","À DROITE") if SHORTCUT_ROUTE.side_for(game.selected_track) > 0 else (
            _race_words("LEFT","À GAUCHE"))
        var driving_tip: String = [
            _race_words("Center all three bridge gates to earn a dash.",
                "Centre-toi dans les trois portes du pont pour gagner un turbo."),
            _race_words("Blue strips are slippery. Steer gently or use the grippy lane.",
                "Les bandes bleues glissent. Braque doucement ou prends la voie adhérente."),
            _race_words("Use the open side of pistons and watch the vent forecasts.",
                "Reste du côté libre des pistons et surveille les bouches de chaleur.")
        ][game.selected_track]
        course_strategy_label.text = _race_words("LAYOUT %d / 3   •   BRIDGE %s\n%s",
            "TRACÉ %d / 3   •   PONT %s\n%s") % [game.race_variation+1,bridge,driving_tip]
        briefing_notes.text = _race_words("RED = MOVING GATES   •   BRANCH = SHORTCUT   •   DIAMONDS = RARE ITEMS",
            "ROUGE : PORTES MOBILES   •   BRANCHE : RACCOURCI   •   LOSANGES : OBJETS RARES")
        if not game.net.is_active():
            var layout_best: float = game.career.layout_best_time(game.selected_track,game.race_variation)
            briefing_notes.text += "\n" + _race_words("LAYOUT PB  ","RECORD DU TRACÉ  ") + (
                "%.2f s" % layout_best if layout_best > 0.0 else _race_words("SET YOUR FIRST TIME","ÉTABLIS TON PREMIER TEMPS"))
            var layout_place: int = game.career.layout_best_place(game.selected_track,game.race_variation)
            if layout_place > 0:
                briefing_notes.text += _race_words("  ·  BEST #%d","  ·  MEILLEURE PLACE : %d") % layout_place
            var goal: String = game.career.layout_goal(game.selected_track,game.race_variation)
            if race_ui_fr:
                var goals := {"FINISH THIS LAYOUT":"TERMINE CE TRACÉ","FINISH TOP 10":"TERMINE DANS LE TOP 10",
                    "EARN A PODIUM":"MONTE SUR LE PODIUM","WIN THIS LAYOUT":"GAGNE SUR CE TRACÉ",
                    "BEAT YOUR PERSONAL BEST":"BATS TON RECORD"}
                goal = goals.get(goal,goal)
            briefing_notes.text += "\n"+_race_words("NEXT GOAL: ","PROCHAIN OBJECTIF : ")+goal
            briefing_notes.text += "\n"+_race_words(
                "Follow a rival to recharge boost. Skim 1 / 2 / 3 moving gates for bronze / silver / gold.",
                "Suis un rival pour recharger le turbo. Frôle 1, 2 ou 3 portes pour le bronze, l’argent ou l’or.")
    if is_instance_valid(perk_scroll):
        perk_scroll.scroll_vertical = 0
    perks_layer.visible = true

func show_race_ui() -> void:
    online_lobby_attempt = false
    quiet_driving_hud = false
    refresh_race_console()
    boost_label.hide()
    ice_status_label.get_parent().hide()
    hazard_label.hide()
    race_console_captions[2].show()
    speed_label.get_parent().show()
    label_timer = 0.12
    touch_controls.set_boost_state(game.boost_energy,false,game.can_start_boost(),false)
    last_seen_rank = -1
    rank_toast_seconds = 0.0
    moment_remaining = 0.0
    moment_priority = 0
    final_danger_active = false
    return_arm_warning = false
    overtake_count = 0
    overtake_chain_seconds = 0.0
    rival_marker.hide()
    duel_label.hide()
    toast_remaining = 0.0
    checkpoint_label.hide()
    practice_sector_label.hide()
    race_notification_backdrop.hide()
    woodworks_guide_active = game.selected_track == 0 and not game.net.is_active() and (
        game.friend_challenge.is_empty() and game.practice_sector < 0 and
        not woodworks_guide_seen and game.career.finishes == 0)
    woodworks_steered = false
    woodworks_boosted = false
    woodworks_guide_label.get_parent().hide()
    touch_controls.set_coach_cue(TOUCH_CONTROLS.CoachCue.NONE)
    if is_instance_valid(race_radar):
        race_radar.reset()
    if is_instance_valid(race_moment_label):
        race_moment_label.visible = false
    for streak in speed_stripes:
        streak.visible = false
    speed_stripe_opacity = 0.0
    speed_streak_phase = 0.0
    speed_streak_shape = 0.0
    if is_instance_valid(position_feedback):
        position_feedback.visible = false
    bridge_approach_active = false
    biome_lane_label.anchor_top = SURFACE_CUE_TOP
    biome_lane_label.anchor_bottom = SURFACE_CUE_BOTTOM
    if is_instance_valid(shortcut_label):
        shortcut_label.visible = false
    if is_instance_valid(timed_gate_label):
        timed_gate_label.visible = false
    timed_gate_backdrop.hide()
    if is_instance_valid(rare_item_label):
        rare_item_label.visible = false
    biome_lane_label.hide()
    if get_tree().paused:
        get_tree().paused = false
    _hide_all()
    touch_controls.enabled = true
    practice_entry_pending = game.practice_sector >= 0 and not game.net.is_active()
    if practice_entry_pending:
        practice_bounds = COURSE_BRIEFING.sector_bounds_for(game,game.practice_sector)
        practice_landmarks = COURSE_BRIEFING.landmarks_for(game,game.practice_sector)
        race_radar.set_practice_marker(practice_bounds.x)
        practice_passage_bounds = PracticeTiming.passage_span(practice_bounds,game.practice_passage)
        race_radar.set_practice_passage(practice_passage_bounds)
    hud_layer.visible = true
    player_locator.begin_round()
    network_quality_label.get_parent().visible = game.net.role == "client"
    if is_instance_valid(pause_button_ref):
        var online_race: bool = game.net.is_active()
        pause_button_ref.text = _race_words("LEAVE","QUITTER") if online_race else "Ⅱ"
        pause_button_ref.accessibility_name = _race_words("Leave online race","Quitter la course en ligne") if (
            online_race) else _race_words("Pause race","Mettre la course en pause")
    if game.race_state == "COUNTDOWN":
        _show_opening_grid()

func show_countdown(value: String) -> void:
    if value == "GO!":
        _hide_opening_grid()
        label_timer = 0.12
    var index: int = clampi(game.selected_track,0,2)
    start_card_ink = START_CARD_TINTS[index]
    start_card_go = value == "GO!"
    # Safeguard the launch even before the next 9 Hz caption pass.
    # "GO!" does not suppress steering instructions, only optional feedback.
    if start_card_go:
        quiet_driving_hud = true
        duel_label.hide()
        rare_item_label.hide()
        _refresh_driving_cue_background(rare_item_label)
        player_locator.set_pickup_preview(-1)
        _refresh_race_notification()
    start_card_count = 3 if start_card_go else clampi(value.to_int(),0,3)
    var accent := Color("#9cf2cb") if start_card_go else start_card_ink
    start_card_title.text = START_CARD_TITLES[index]
    if game.practice_sector >= 0 and not game.net.is_active():
        start_card_title.text = _race_words("SECTOR %d","SECTEUR %d") % (game.practice_sector+1)
    start_card_title.add_theme_color_override("font_color",start_card_ink)
    start_card_style.border_color = Color(accent,0.82)
    countdown_label.text = (_race_words("GO!","PARTEZ !") if value == "GO!" else (
        _race_words("READY","PRÊT") if value == "READY" else value))
    countdown_label.add_theme_font_size_override("font_size",19 if value == "READY" else (
        22 if race_ui_fr and value == "GO!" else 32))
    countdown_label.add_theme_color_override("font_color",
        Color("#9cf2cb") if start_card_go else Color("#fff3e4"))
    start_card_ticks.queue_redraw()
    ghost_label.get_parent().hide()
    countdown_label.get_parent().show()

func hide_countdown() -> void:
    countdown_label.get_parent().hide()
    _hide_opening_grid()

func release_finished_controls() -> void:
    quiet_driving_hud = false
    touch_controls.release_all()
    touch_controls.enabled = false
    game.clear_driver_inputs()
    checkpoint_label.hide()
    duel_label.hide()
    rival_marker.hide()
    speed_label.get_parent().hide()
    label_timer = 0.12
    rank_toast_seconds = 0.0
    toast_remaining = 0.0
    hide_countdown()

func show_race_moment(title: String, duration: float = 1.1, priority := 0) -> void:
    if not is_instance_valid(race_moment_label) or (moment_remaining > 0.0 and priority < moment_priority):
        return
    var caption := title
    if race_ui_fr:
        match title:
            "FINAL STRAIGHT": caption = "DERNIÈRE LIGNE DROITE"
            "FINISH LINE!": caption = "LIGNE FRANCHIE !"
            "PHOTO FINISH!": caption = "PHOTO-FINISH !"
            "PODIUM FINISH!": caption = "SUR LE PODIUM !"
            "VICTORY  •  P1!": caption = "VICTOIRE  •  1ER !"
    race_moment_label.text = caption
    race_moment_label.add_theme_color_override("font_color",
        Color("#f6e8b6") if title.contains("FINISH") or title.contains("STRAIGHT") or title.contains("VICTORY") else (
            Color("#a2f3d8") if title.contains("PASS") or title.contains("OVERTAKE") else
            Color("#b5ecff")))
    moment_priority = priority
    moment_remaining = clampf(duration,0.4,2.2)
    _refresh_race_notification()

func show_overtake(count: int, rival_name: String) -> void:
    overtake_count = count+(overtake_count if overtake_chain_seconds > 0.0 else 0)
    overtake_chain_seconds = 0.38
    rank_toast_seconds = 0.0
    position_feedback.hide()
    var title := "CLEAN OVERTAKE!"
    if not rival_name.strip_edges().is_empty():
        title += "  •  "+rival_name
    if overtake_count > 1:
        title = "DOUBLE PASS!" if overtake_count == 2 else "%d OVERTAKES!" % overtake_count
    # Reward consecutive real passes with a longer readable celebration;
    # never alter race physics or ranking from a UI notification.
    show_race_moment(title,clampf(1.18+0.16*float(overtake_count-1),1.18,1.82),2)

func clear_overtake_feedback() -> void:
    overtake_count = 0
    overtake_chain_seconds = 0.0
    if moment_priority == 2:
        moment_remaining = 0.0
        _refresh_race_notification()

func _update_rival_marker() -> void:
    var moments: RefCounted = game.race_moments
    var rival: RigidBody3D = moments.closest_rival if moments != null else null
    rival_marker.visible = game.race_state == "RACING" and not game.net.is_active() and (
        is_instance_valid(game.player) and not game.player.finished and not game.player.eliminated and
        is_instance_valid(rival) and not rival.finished and not rival.eliminated)
    if rival_marker.visible:
        rival_marker.global_position = rival.global_position+Vector3.UP*0.88
        rival_marker.modulate = Color("#ffd78d") if moments.side_by_side_active else Color("#83e6ff")

func record_woodworks_controls(steer: float, boosting: bool) -> void:
    woodworks_steered = woodworks_steered or absf(steer) >= 0.22
    woodworks_boosted = woodworks_boosted or boosting

func _woodworks_control_prompt(touch_only: bool, steering: bool) -> String:
    if steering:
        return (_race_words("DRAG THE STICK TO STEER","GLISSE LE JOYSTICK POUR DIRIGER")
            if touch_only else _race_words("A / D OR DRAG THE STICK TO STEER","A / D OU GLISSE LE JOYSTICK"))
    return (_race_words("HOLD THE BOOST BUTTON","MAINTIENS LE BOUTON TURBO")
        if touch_only else _race_words("HOLD SPACE OR THE BOOST BUTTON","MAINTIENS ESPACE OU TURBO"))

func _update_woodworks_guide(route_mode: String, turbo_ahead: bool, urgent: bool) -> void:
    var coach := TOUCH_CONTROLS.CoachCue.NONE
    if not woodworks_guide_active or game.race_state != "RACING":
        touch_controls.set_coach_cue(coach)
        return
    var panel := woodworks_guide_label.get_parent() as PanelContainer
    if game.net.is_active() or game.player.finished or game.player.eliminated:
        woodworks_guide_active = false
        panel.hide()
        touch_controls.set_coach_cue(coach)
        return
    var at: Vector3 = game.player.global_position
    var fork_cleared: bool = route_mode == "merge" or (
        at.z <= SHORTCUT_ROUTE.ENTRY_PORTAL_Z-SHORTCUT_ROUTE.PORTAL_HALF_LENGTH and
        absf(at.x-game.track_center_at(at.z)) < 6.52 and at.y >= game.height_at(at.z)-0.35)
    if woodworks_steered and woodworks_boosted and fork_cleared:
        woodworks_guide_active = false
        panel.hide()
        touch_controls.set_coach_cue(coach)
        woodworks_guide_seen = true
        _save_controls_config()
        return
    var prompt := ""
    var near_opening: bool = is_finite(game.first_obstacle_entry_z) and (
        at.z <= game.first_obstacle_entry_z+12.0 and not game.woodworks_opening_cleared(at.z) and
        (woodworks_boosted or game.race_start_z-at.z >= 5.0))
    if not woodworks_steered:
        coach = TOUCH_CONTROLS.CoachCue.STEER
        prompt = _woodworks_control_prompt(OS.has_feature("mobile"),true)
    elif near_opening:
        # Do not advertise acceleration while traveling through the obstacle.
        prompt = "FOLLOW THE MINT CHEVRONS THROUGH THE GAP"
    elif not woodworks_boosted:
        coach = TOUCH_CONTROLS.CoachCue.BOOST
        prompt = _woodworks_control_prompt(OS.has_feature("mobile"),false)
    elif turbo_ahead:
        prompt = "ROLL THROUGH THE DIAMOND TO ACTIVATE IT"
    elif route_mode == "fork":
        prompt = "AMBER ARROWS LEAD TO THE BRIDGE"
    if race_ui_fr:
        prompt = {
            "FOLLOW THE MINT CHEVRONS THROUGH THE GAP":"SUIS LES CHEVRONS VERTS",
            "ROLL THROUGH THE DIAMOND TO ACTIVATE IT":"ROULE SUR LE DIAMANT POUR L’ACTIVER",
            "AMBER ARROWS LEAD TO THE BRIDGE":"LES FLÈCHES ORANGE MÈNENT AU PONT"
        }.get(prompt,prompt)
    if woodworks_guide_label.text != prompt:
        woodworks_guide_label.text = prompt
    panel.visible = not urgent and not prompt.is_empty()
    # Reinforce only the control mentioned by the currently visible prompt.
    # This quiet visual follows the existing handedness and uses no hitbox.
    touch_controls.set_coach_cue(coach if panel.visible else TOUCH_CONTROLS.CoachCue.NONE)

static func _set_race_caption_color(caption: Label, color: Color) -> void:
    # Control re-emits theme_changed even for an identical override. The
    # live HUD samples cues many times per race; don't dirty its text and
    # layout unless the actual override changes.
    if caption.get(&"theme_override_colors/font_color") != color:
        caption.add_theme_color_override(&"font_color",color)

static func _set_race_caption_size(caption: Label, font_size: int) -> void:
    if caption.get(&"theme_override_font_sizes/font_size") != font_size:
        caption.add_theme_font_size_override(&"font_size",font_size)

static func _gate_dodge_caption(evasion: Vector3, gate_z: float, driver_x: float,
        return_arm: bool) -> String:
    # Gate side describes the obstacle, not a verified escape path. In
    # alternate cameras, or when the gap is occupied, no arrow/direction
    # is better than a contradictory or untested steering instruction.
    if evasion.is_finite() and absf(evasion.z-gate_z) < 0.25:
        var movement := evasion.x-driver_x
        if absf(movement) >= 0.65:
            return "DODGE! GO LEFT" if movement < 0.0 else "DODGE! GO RIGHT"
    return "DODGE! CHECK GAP" if return_arm else "DODGE! LOOK FOR GAP"

static func _gate_contact_caption(eta: float) -> String:
    return "NOW" if eta < 0.10 else "%.1fs" % eta

func update_hud() -> void:
    var elapsed: float = get_process_delta_time()
    # The 3D-to-screen locator performs several camera projections and
    # hazard checks. 30 Hz remains responsive on 60/120 Hz displays while
    # reducing CPU work and CanvasItem invalidations during 30-marble races.
    locator_sample_time += maxf(0.0,elapsed)
    # Safety-critical opening guidance must appear and disappear on the
    # same HUD tick as the physical hazard state. Only routine tracking is
    # sampled at 30 Hz; urgent route cues bypass the rate limiter.
    var urgent_locator: bool = game.race_moments != null and (
        not game.race_moments.opening_guidance.is_empty() or
        game.race_moments.evasion_target.is_finite() or
        player_locator.evasion_center.is_finite())
    if urgent_locator or locator_sample_time >= 1.0/30.0:
        player_locator.refresh(locator_sample_time)
        locator_sample_time = 0.0
    var velocity := Vector3.ZERO
    var replica_speed_known := true
    if is_instance_valid(game.player):
        velocity = game.net.local_replica_velocity() if game.net.is_client() else game.player.linear_velocity
        if not velocity.is_finite():
            replica_speed_known = not game.net.is_client()
            velocity = Vector3.ZERO
    var evasion: Vector3 = game.race_moments.evasion_target if game.race_moments != null and (
        velocity.z < -12.0 and game.cam_mode == 0) else Vector3.INF
    var playing: bool = game.race_state == "RACING" and is_instance_valid(game.player) and (
        not game.player.finished and not game.player.eliminated)
    var pending_race_data: bool = game.race_state == "RACING" and game.net.is_client() and (
        not game.net.client_controls_ready())
    var turbo: bool = playing and not pending_race_data and game.boosting and game.boost_energy > 0.0 and velocity.z < -3.0
    var released: float = game.race_moments.exit_speed_weight() if (
        playing and not turbo and velocity.z <= -RACE_MOMENTS.OPENING_MIN_RECOVERED_SPEED and (
            game.race_moments != null)) else 0.0
    var ice_entry: float = game.airtime.ice_entry_weight() if playing and velocity.z <= -6.0 else 0.0
    var ice_drift: int = game.airtime.ice_drift_side if playing and velocity.z <= -5.0 else 0
    var ice_impact: bool = playing and game.airtime.ice_impact_seconds > 0.0
    var grip_return: bool = playing and game.airtime.grip_return_seconds > 0.0
    var target := RACE_MOMENTS.edge_intensity(-velocity.z,turbo,game.graphics_quality) if playing else 0.0
    if game.graphics_quality > 0:
        target = minf(0.195,target+0.065*released)
        # Short visual surge after a confirmed pass, without changing
        # speed, collision response or authoritative race state.
        if playing and overtake_chain_seconds > 0.0:
            target = minf(0.195,target+0.035*clampf(overtake_chain_seconds/0.38,0.0,1.0))
    var priority_locator: bool = player_locator.hazard_center.is_finite() or player_locator.evasion_center.is_finite()
    if priority_locator:
        # A newly projected cue wins on this very frame, not after the
        # outgoing surge has completed its normal opacity fade.
        target = minf(target*0.55,0.045)
        speed_stripe_opacity = minf(speed_stripe_opacity,0.045)
    # Time-based interpolation makes the effect consistent at 30/60/120 FPS.
    # Fade faster when the race ends so no stripes linger in the results UI.
    var stripe_step := clampf(elapsed,0.0,0.12)*(1.5 if target < speed_stripe_opacity else 0.85)
    speed_stripe_opacity = move_toward(speed_stripe_opacity,target,stripe_step) if (
        playing and game.graphics_quality > 0) else 0.0
    var speed_tint := Color("#ffce8c") if turbo else Color("#9bdfff").lerp(Color("#a9ffe2"),released)
    var speed_ink := Color("#ffe3a8") if grip_return else Color("#ffb2b9") if ice_impact else (
        Color.WHITE.lerp(Color("#a9ffe2"),released).lerp(
            Color("#80dcff"),maxf(ice_entry,0.80 if ice_drift != 0 else 0.0)))
    if speed_label.self_modulate != speed_ink:
        speed_label.self_modulate = speed_ink
    var stripe_visible := not reduced_motion and speed_stripe_opacity >= 0.01
    speed_streak_shape = move_toward(speed_streak_shape,1.0 if turbo else 0.0,
        clampf(elapsed,0.0,0.10)*(7.0 if turbo else 4.0)) if stripe_visible else 0.0
    if stripe_visible and is_instance_valid(speed_streak_material):
        # The light travels at the actual measured forward pace, never at
        # a constant movie speed. Freeze decorative flow outside the race.
        var pace := clampf(-velocity.z/24.0,0.0,1.0)
        speed_streak_phase = fposmod(speed_streak_phase+clampf(elapsed,0.0,0.10)*pace*1.65,1.0)
        speed_streak_material.set_shader_parameter("flow_phase",speed_streak_phase)
        if pace != speed_streak_sent_pace:
            speed_streak_sent_pace = pace
            speed_streak_material.set_shader_parameter("flow_pace",pace)
        if speed_streak_shape != speed_streak_sent_shape:
            speed_streak_sent_shape = speed_streak_shape
            speed_streak_material.set_shader_parameter("boost_shape",speed_streak_shape)
        var local_room: int = -1 if game.net.is_active() else int(game.selected_track)
        if local_room != speed_streak_sent_room:
            speed_streak_sent_room = local_room
            speed_streak_material.set_shader_parameter("boost_room",local_room)
    var stripe_color := Color(speed_tint,speed_stripe_opacity)
    for line in speed_stripes:
        if line.visible != stripe_visible:
            line.visible = stripe_visible
        if stripe_visible and line.color != stripe_color:
            line.color = stripe_color
    overtake_chain_seconds = maxf(0.0,overtake_chain_seconds-elapsed)
    _update_rival_marker()
    _update_race_progress_widgets(elapsed,pending_race_data)
    moment_remaining = maxf(0.0,moment_remaining-elapsed)
    rank_toast_seconds = maxf(0.0,rank_toast_seconds-elapsed)
    toast_remaining = maxf(0.0,toast_remaining-elapsed)
    _refresh_race_notification()
    touch_controls.set_boost_state(game.boost_energy,
        playing and not pending_race_data and game.boosting and game.boost_energy > 0.0,
        game.can_start_boost(),playing and game.is_boost_held(),pending_race_data)
    label_timer += get_process_delta_time()
    if label_timer < 0.11:
        return
    label_timer = 0.0
    if not is_instance_valid(game.player):
        return
    if pending_race_data:
        _show_pending_race_data(game.net.targets_received)
        return
    var finished: bool = game.player.finished
    var centiseconds := roundi(game.player.finish_time*100.0) if finished else int(game.player_elapsed_time()*100.0)
    var seconds := centiseconds/100
    clock_label.text = "%02d:%02d.%02d" % [seconds / 60, seconds % 60, centiseconds % 100]
    # Share one standings sort between the rank and top-three HUD.
    var ranking: Array = game.get_rankings()
    var place: int = ranking.find(game.player)+1
    if playing and last_seen_rank > 0 and abs(place-last_seen_rank) >= 2 and (
        moment_priority != 2 or moment_remaining <= 0.0):
        var gain := last_seen_rank - place
        position_feedback.text = "+%d PLACES" % gain if gain > 0 else "-%d PLACES" % abs(gain)
        _set_race_caption_color(position_feedback,
            Color("#9cf2cb") if gain > 0 else Color("#ffb19c"))
        rank_toast_seconds = 0.95
        _refresh_race_notification()
    last_seen_rank = place
    place_label.text = "#%d / %d" % [place,game.MARBLE_COUNT]
    if game.race_state != "COUNTDOWN":
        remaining_label.text = _race_words("%s  •  %d FINISHED","%s  •  %d ARRIVÉES") % [game.track_title(),game.racer_finish_order.size()]
        if finished:
            remaining_label.text = _race_words("AWAITING RESULTS","RÉSULTATS EN COURS") if (
                game.net.is_client()) else _race_words("FINISHED","ARRIVÉE")
        elif game.is_comparable_friend_challenge():
            var targets: PackedInt32Array = game.friend_challenge["targets"]
            remaining_label.text = _race_words("FRIEND DUEL  •  TARGET %.3fs","DUEL  •  OBJECTIF %.3f s") % (
                float(targets[3])/1000.0)
        elif not game.friend_challenge.is_empty():
            remaining_label.text = _race_words("PRACTICE  •  NO TARGET","ENTRAÎNEMENT  •  SANS OBJECTIF")
    var drafting: bool = playing and not game.net.is_active() and game.slipstream != null and (
        game.slipstream.strength >= 0.30)
    boost_label.visible = drafting
    if drafting:
        var boost_x: float = touch_controls.boost_center_fraction()
        boost_label.anchor_left = boost_x-0.10
        boost_label.anchor_right = boost_x+0.10
    speed_label.get_parent().visible = not finished
    race_console_captions[2].visible = not finished
    speed_label.text = "%02d KM/H" % int(Vector2(velocity.x,velocity.z).length()*3.6) if (
        replica_speed_known) else "— KM/H"
    _refresh_ice_status(grip_return,ice_impact,ice_drift,ice_entry > 0.12,
        playing and not finished)
    if is_instance_valid(game.best_ghost):
        ghost_label.get_parent().visible = game.best_ghost.replay_available and (
            playing and not finished and not game.net.is_active() and not countdown_label.is_visible_in_tree())
        if ghost_label.get_parent().visible:
            ghost_label.text = game.best_ghost.gap_text(game.player.global_position,race_ui_fr)
    # Solo duel indicator: sampled from real 3D positions by RaceMoments
    # (10Hz), with no extra physics queries.
    var duel: RefCounted = game.race_moments
    duel_label.visible = rival_marker.visible
    if duel_label.visible:
        var side: String = (_race_words("LEFT","GAUCHE") if duel.closest_rival_side < 0 else (
            _race_words("RIGHT","DROITE") if duel.closest_rival_side > 0 else ""))
        var gap_text := ("  •  "+side) if not side.is_empty() else ""
        if not duel.side_by_side_active:
            gap_text += "  •  %.1fm" % duel.closest_rival_gap
        duel_label.text = "%s  %s%s" % [
            _race_words("SIDE BY SIDE","CÔTE À CÔTE") if duel.side_by_side_active else (
                _race_words("CHASE","RATTRAPE") if duel.closest_rival_ahead else (
                    _race_words("DEFEND","DÉFENDS"))),
            duel.closest_rival_name.left(16),gap_text]
        _set_race_caption_color(duel_label,
            Color("#fbdaa4") if duel.side_by_side_active else (
                Color("#f6d8a3") if duel.closest_rival_ahead else Color("#a5e6e2")))
    if game.net.role == "client":
        _update_network_quality()
    if game.show_fps:
        var measured := Engine.get_frames_per_second()
        fps_label.text = "FPS %d" % measured
        _set_race_caption_color(fps_label,
            Color("#ffb7a5") if measured < 30 else Color("#d4f8e3"))
        if game.performance_budget != null:
            performance_label.text = _race_words("SAMPLING FRAMES...","MESURE DES IMAGES…") if (
                game.performance_budget.report.is_empty()) else game.performance_budget.compact_text()
            if not game.performance_budget.report.is_empty():
                _set_race_caption_color(performance_label,
                    Color("#ffbd9c") if float(game.performance_budget.report[
                        "p95_ms"]) > 33.3 else Color("#a8dfd2"))
    _refresh_course_progress_value()
    if game.obstacle_notice > 0.0:
        _set_race_caption_color(place_label,Color("#ffb089"))
    else:
        _set_race_caption_color(place_label,TEXT)
    var route_hint: Dictionary = game.shortcut_route.shortcut_hint(
        game.player.global_position,bridge_approach_active) if is_instance_valid(game.shortcut_route) else {}
    bridge_approach_active = game.race_state == "RACING" and route_hint.get("mode","") == "merge"
    var downstream_limit: float = SHORTCUT_ROUTE.EXIT_Z if bridge_approach_active else INF
    var player_z: float = game.player.global_position.z
    var hazard: Dictionary = game.upcoming_hazard(player_z,downstream_limit)
    # Timed events have their own forecast, so do not show two duplicate
    # hazard banners while also preserving warnings for physical edge gates.
    hazard_label.visible = game.race_state != "COUNTDOWN" and not finished and not hazard.is_empty() and not hazard.has("index") and (
        not hazard.get("final",false))
    var glacier_exit: bool = game.glacier_shutter_exit_active(player_z)
    if glacier_exit and hazard_label.visible and float(hazard["z"]) < game.glacier_first_shutter_z:
        hazard_label.hide()
    var seconds_until := INF
    if hazard_label.visible:
        var metres: float = float(hazard["distance"])
        var approach: float = maxf(1.25,-velocity.z)
        seconds_until = metres/approach
        # Distance is more useful during slow manoeuvres; time-to-impact
        # gets urgent at 20m/s and warns before the next blind baffle.
        var hazard_name: String = str(hazard.get("kind","EDGE"))
        var timing: String = "CHARGING" if hazard.has("active") and not bool(hazard["active"]) else "LIVE"
        hazard_label.text = "%s  %s  •  %dm / %.1fs" % [
            hazard_name,str(hazard["side"]),int(metres),minf(seconds_until,12.0)]
        if hazard.has("kind") and hazard_name == "FORGE PISTON":
            hazard_label.text += "  /  "+timing
        _set_race_caption_color(hazard_label,
            Color("#ff9a85") if seconds_until < 1.1 else Color("#f9d49d"))
    # Predicted *arrival* timing uses the same deterministic physical hazard
    # timeline as the server, never the piston's misleading current state.
    var forward_speed := maxf(0.0,-velocity.z)
    var still_racing: bool = game.race_state == "RACING" and not game.player.finished and not game.player.eliminated
    var bridge_gate: Dictionary = game.shortcut_route.precision_gate_ahead(game.player.global_position,velocity) if (
        still_racing and is_instance_valid(game.shortcut_route) and (
            bridge_approach_active or game.shortcut_route.on_separate_deck(game.player.global_position))) else {}
    var gate_reach := clampf(forward_speed*2.0,18.0,38.0)
    var moving_event: Dictionary = game.race_director.event_ahead(
        game.player.global_position.z,downstream_limit,gate_reach) if is_instance_valid(
        game.race_director) else {}
    var return_zone: bool = still_racing and forward_speed >= 6.0 and game.woodworks_return_active(player_z)
    if return_zone and hazard_label.visible and float(hazard["z"]) <= SHORTCUT_ROUTE.EXIT_Z and (
            float(hazard["z"]) >= SHORTCUT_ROUTE.EXIT_Z-game.WOODWORKS_RETURN_DEPTH):
        hazard_label.hide()
    var merge_traffic: int = duel.merge_traffic if still_racing else 0
    if merge_traffic != 0 and (game.shortcut_route.merge_traffic_lane(game.player.global_position) != merge_traffic or (
            game.net.is_client() and not game.net.local_replica_velocity().is_finite())):
        merge_traffic = 0
    var main_merge_traffic := "MAIN PACK" if duel.merge_threat_count > 1 else "MAIN TRAFFIC"
    var gate_id := int(moving_event.get("index",-1))
    if game.selected_track == 2 and not bridge_gate.is_empty() and gate_id == RACE_DIRECTOR.FORGE_EXIT_GATE:
        # The exit piston is physically beyond the active bridge portico.
        gate_id = -1
    var return_arm: bool = game.selected_track == 0 and gate_id == RACE_DIRECTOR.WOODWORKS_RETURN_ARM
    var first_shutter: bool = game.selected_track == 1 and is_instance_valid(game.race_director) and (
        gate_id == game.race_director.GLACIER_FIRST_SHUTTER)
    var opening: MeshInstance3D = game.opening_obstacle_art
    var first_opening_gate: bool = gate_id == 0 and game.selected_track != 0 and is_instance_valid(opening)
    # The first shutter and Forge pistons need a meaningful crossing speed.
    var needs_speed: bool = first_shutter or return_arm or game.selected_track == 2
    timed_gate_label.visible = still_racing and gate_id >= 0 and (not needs_speed or forward_speed >= 2.0)
    var urgent_gate_eta := INF
    var gate_eta := INF
    var piston_contact_eta := INF
    var arm_contact_eta := INF
    var bridge_piston_warning := false
    var ordinary_gate_clear := false
    var glacier_return_panel := false
    var first_shutter_exit := false
    var first_ice_exit_z := NAN
    var audible_gate_eta := INF
    var shutter_side := ""
    if timed_gate_label.visible:
        var at: Vector3 = game.player.global_position
        var gate_distance: float = at.z-float(moving_event["z"])
        gate_eta = gate_distance/maxf(
            2.0,-velocity.z)
        var first_contact: float = game.race_director.first_gate_contact_eta(at,velocity) if first_opening_gate else INF
        if first_shutter and is_instance_valid(game.course_mechanics):
            var slab_z: float = game.course_mechanics.zones[0].global_position.z
            var half_depth: float = game.course_mechanics.ZONE_LENGTH*0.5
            first_ice_exit_z = slab_z-half_depth
            first_shutter_exit = not game.airtime.ice_touching and (
                at.z <= first_ice_exit_z or (grip_return and at.z <= slab_z+half_depth))
        var bridge_exit_preview: bool = game.selected_track == 2 and bridge_approach_active and (
            gate_id == game.race_director.FORGE_EXIT_GATE)
        var projected_blocking := true
        # A rising piston still needs a warning ONLY when the predicted
        # collision envelope overlaps this player's physical driving line.
        # Show a calm clear-line cue otherwise; do not punish safe steering
        # with false hazard sounds when the gate moves on the opposite rail.
        var player_threatened: bool
        if game.selected_track == 2:
            var crossing: float = game.race_director.forge_piston_contact_eta(gate_id,gate_eta,forward_speed)
            projected_blocking = is_finite(crossing)
            if bridge_exit_preview:
                piston_contact_eta = crossing
            elif first_opening_gate:
                piston_contact_eta = first_contact
            elif projected_blocking:
                piston_contact_eta = game.race_director.forge_piston_contact_eta(
                    gate_id,gate_eta,forward_speed,at.x,velocity.x)
            player_threatened = not bridge_exit_preview and is_finite(piston_contact_eta)
        elif first_opening_gate:
            player_threatened = is_finite(first_contact)
        elif game.selected_track == 1 and (first_shutter or gate_id == game.race_director.GLACIER_RETURN_GATE):
            player_threatened = game.race_director.glacier_shutter_threatens_crossing(
                gate_id,gate_eta,forward_speed,at.x,velocity.x)
        elif return_arm:
            if not bridge_approach_active and absf(at.y-game.height_at(at.z)-0.39) <= 0.80:
                arm_contact_eta = game.race_director.woodworks_arm_contact_eta(gate_eta,forward_speed,at.x,velocity.x)
            player_threatened = is_finite(arm_contact_eta)
        else:
            player_threatened = projected_blocking and is_finite(
                game.race_director.sweep_contact_eta(gate_id,game.race_director.clock,
                    gate_eta,maxf(2.0,forward_speed),at.x,velocity.x))
        var gate_side: String = str(moving_event["side"])
        var dodge_action := _gate_dodge_caption(evasion,float(moving_event["z"]),at.x,return_arm)
        if game.selected_track == 2 and player_threatened and not bridge_exit_preview and (
            dodge_action == "DODGE! LOOK FOR GAP" and piston_contact_eta >= 0.45):
            # Forge's piston does not sweep laterally. Its opposite lane
            # can still be checked without a chase-camera gap marker.
            var direction := -1.0 if gate_side == "RIGHT" else 1.0
            var lane_x: float = game.track_center_at(float(moving_event["z"]))+direction*2.0
            var drift := RaceFeedback.projected_lane_x(at.x,velocity.x,piston_contact_eta)
            if (lane_x-at.x)*direction > 0.65 and absf(lane_x-drift) <= 0.50+5.3*piston_contact_eta and (
                not is_finite(game.race_director.forge_piston_contact_eta(
                    gate_id,gate_eta,forward_speed,lane_x,0.0))):
                dodge_action = "DODGE! GO LEFT" if direction < 0.0 else "DODGE! GO RIGHT"
        if game.selected_track == 1 and player_threatened:
            shutter_side = gate_side
        var glacier_exit_preview: bool = game.selected_track == 1 and bridge_approach_active and (
            gate_id == game.race_director.GLACIER_RETURN_GATE)
        ordinary_gate_clear = not player_threatened and not bridge_exit_preview and (
            not glacier_exit_preview and not first_shutter_exit)
        var lane_verdict: String = "DODGE!" if player_threatened else "LINE CLEAR"
        var warning_eta := first_contact if first_opening_gate else (arm_contact_eta if return_arm else gate_eta)
        if not bridge_exit_preview and not glacier_exit_preview and player_threatened and (
                warning_eta <= RACE_DIRECTOR.URGENT_GATE_SECONDS):
            urgent_gate_eta = piston_contact_eta if game.selected_track == 2 else warning_eta
        if bridge_exit_preview:
            bridge_piston_warning = is_finite(piston_contact_eta)
            if bridge_piston_warning:
                var action := "KEEP LEFT" if gate_side == "RIGHT" else "AIM CENTER"
                timed_gate_label.text = "AFTER BRIDGE  •  PISTON %s  •  %s  •  %.1fs" % [
                    gate_side,action,piston_contact_eta]
            else:
                timed_gate_label.text = "AFTER BRIDGE  •  PISTON %s OPEN  •  %.1fs" % [
                    gate_side,gate_eta]
        elif glacier_exit_preview:
            var merge_distance: float = game.player.global_position.z-SHORTCUT_ROUTE.EXIT_Z
            timed_gate_label.visible = merge_distance <= SHORTCUT_ROUTE.MERGE_GUIDANCE_REACH
            glacier_return_panel = timed_gate_label.visible
            var merge: String = "MERGE RIGHT NOW" if (
                merge_distance <= SHORTCUT_ROUTE.PORTAL_HALF_LENGTH) else (
                game.shortcut_route.route_guidance_text(
                    route_hint,game.player.global_position.z,forward_speed))
            if merge_traffic < 0:
                timed_gate_label.text = "%s  •  %s  •  SAVE BOOST" % [merge,main_merge_traffic]
            else:
                timed_gate_label.text = "%s  •  THEN AIM CENTER" % merge
                if gate_eta <= 1.3:
                    timed_gate_label.text += "  •  SHUTTER %s" % gate_side
        elif game.selected_track == 2:
            var action := dodge_action if player_threatened else lane_verdict
            var timing := _gate_contact_caption(piston_contact_eta) if player_threatened else "%.1fs" % gate_eta
            timed_gate_label.text = "FORGE PISTON %s  •  EST. %s  •  %s  •  %s" % [
                gate_side,"BLOCKED" if projected_blocking else "OPEN",action,timing]
        else:
            if player_threatened:
                lane_verdict = dodge_action
            var timing := _gate_contact_caption(warning_eta) if player_threatened else "%.1fs" % gate_eta
            timed_gate_label.text = "%s %s  •  %s  •  %s" % [
                str(moving_event["kind"]),gate_side,lane_verdict,timing]
        var tint := Color("#a1edcc")
        if bridge_piston_warning or glacier_exit_preview:
            tint = Color("#ffd494")
        elif player_threatened and not bridge_exit_preview:
            tint = Color("#ffae91") if gate_eta < 1.45 else Color("#f6d49b")
        if game.selected_track != 2 and (first_shutter_exit or (
                player_threatened and not glacier_exit_preview)):
            var entry_distance: float = gate_distance-game.race_director.BODY_DEPTH*0.5-(
                game.race_director.MARBLE_CLEARANCE)
            piston_contact_eta = maxf(0.0,entry_distance)/maxf(2.0,forward_speed)
        if first_opening_gate and is_finite(first_contact):
            piston_contact_eta = first_contact
        if return_arm:
            piston_contact_eta = arm_contact_eta
        var audio_minimum := 0.06 if game.selected_track == 1 else 0.20
        if player_threatened and not bridge_exit_preview and not glacier_exit_preview and (
                piston_contact_eta >= audio_minimum and piston_contact_eta <= PISTON_WARNING_SECONDS):
            audible_gate_eta = piston_contact_eta
        if first_shutter_exit:
            var action := dodge_action if player_threatened else "LINE CLEAR"
            var arrival := _gate_contact_caption(piston_contact_eta)
            timed_gate_label.text = "ICE SHUTTER  •  %s  •  %s" % [action,arrival]
        _set_race_caption_color(timed_gate_label,tint)
        # Keep the opening module readable. A real imminent interception
        # can preempt it; routine gate forecasts wait for the exit.
        if first_opening_gate and not is_finite(urgent_gate_eta) and (
                player_z >= opening.clear_z or gate_eta > RACE_DIRECTOR.FIRST_GATE_PREVIEW_SECONDS):
            timed_gate_label.hide()
            audible_gate_eta = INF
    var lane_hint: Dictionary = game.course_mechanics.upcoming_lane(
        game.player.global_position,velocity,downstream_limit) if (
        still_racing and is_instance_valid(game.course_mechanics)) else {}
    var vent_eta := float(lane_hint.get("contact_eta",INF))
    var visual_vent_eta := vent_eta
    var vent_index := int(lane_hint.get("index",-1))
    var pickup_limit := urgent_gate_eta
    var exit_threat: Dictionary = duel.glacier_exit_threat
    var return_threat: Dictionary = duel.woodworks_return_threat
    var exit_eta := INF
    var return_eta := INF
    var forge_exit_contact_eta := INF
    if return_zone and not game.airtime.airborne and not return_threat.is_empty() and (
            player_z >= float(return_threat["last_z"])):
        return_eta = maxf(0.0,player_z-float(return_threat["entry_z"]))/forward_speed
    if still_racing and glacier_exit and forward_speed >= 5.0 and not exit_threat.is_empty() and (
            player_z >= float(exit_threat["last_z"]) and not (first_shutter and not shutter_side.is_empty())):
        exit_eta = maxf(0.0,player_z-float(exit_threat["entry_z"]))/forward_speed
        if exit_eta > 0.38 and lane_hint.get("on_ice",false):
            exit_eta = INF
    if game.selected_track == 2:
        var piston_priority := piston_contact_eta if (
            bridge_piston_warning or piston_contact_eta <= PISTON_WARNING_SECONDS) else INF
        var vent_priority := vent_eta if vent_eta <= VENT_WARNING_SECONDS else INF
        pickup_limit = minf(piston_priority,vent_priority)
        _show_forge_hazard(lane_hint,gate_eta,piston_priority,vent_priority)
        var forge_exit: Dictionary = duel.forge_exit_threat
        if still_racing and game.forge_piston_exit_active(player_z) and forward_speed >= 5.0 and (
                not game.airtime.airborne and not forge_exit.is_empty() and player_z >= float(forge_exit["last_z"])):
            var contact := maxf(0.0,player_z-float(forge_exit["entry_z"]))/forward_speed
            var blocking: bool = forge_exit.get("blocking",false)
            var lane: Vector3 = duel.evasion_target if game.cam_mode == 0 else Vector3.INF
            if contact < pickup_limit and contact <= game.FORGE_PISTON_EXIT_WARNING_SECONDS and (
                    blocking or lane.is_finite()):
                _show_forge_piston_exit(forge_exit,lane,contact)
                if blocking:
                    # This warning replaced the piston/vent. Use the actual
                    # downstream contact for the redundant visual alert too.
                    forge_exit_contact_eta = contact
                    pickup_limit = contact
                    audible_gate_eta = INF
    elif glacier_return_panel:
        hazard_label.hide()
        biome_lane_label.hide()
        timed_gate_backdrop.show()
        pickup_limit = 0.0
    elif return_eta < urgent_gate_eta:
        var title := str(return_threat["label"])
        if bridge_approach_active:
            title = "AFTER MERGE  •  "+title
        elif duel.evasion_target.is_finite():
            var direction: float = duel.evasion_target.x-game.player.global_position.x
            if absf(direction) >= 0.25:
                title += "  •  GAP "+("LEFT" if direction < 0.0 else "RIGHT")
        timed_gate_label.text = "%s  •  %s" % [title,"NOW" if return_eta < 0.10 else "%.1fs" % return_eta]
        _set_race_caption_color(timed_gate_label,Color("#ffd494") if bridge_approach_active else Color("#ffae91"))
        timed_gate_label.show()
        timed_gate_backdrop.show()
        hazard_label.hide()
        biome_lane_label.hide()
        audible_gate_eta = INF
        pickup_limit = return_eta
    elif is_finite(exit_eta):
        var obstacle: String = exit_threat["label"]
        var title := "AFTER SHUTTER  •  "+obstacle if player_z > game.glacier_first_shutter_z else (
            obstacle+" AHEAD")
        var timing := "NOW" if exit_eta < 0.10 else "%.1fs" % exit_eta
        hazard_label.hide()
        biome_lane_label.hide()
        if duel.glacier_gap_marked:
            var gap_delta: float = duel.evasion_target.x-game.player.global_position.x
            if absf(gap_delta) >= 0.35:
                title += "  •  GAP "+("LEFT" if gap_delta < 0.0 else "RIGHT")
        timed_gate_label.text = "%s  •  %s" % [title,timing]
        _set_race_caption_color(timed_gate_label,Color("#ffae91"))
        timed_gate_label.show()
        timed_gate_backdrop.show()
        pickup_limit = exit_eta
    elif first_shutter_exit and timed_gate_label.visible:
        biome_lane_label.hide()
        timed_gate_backdrop.visible = not shutter_side.is_empty()
        if timed_gate_backdrop.visible:
            pickup_limit = piston_contact_eta
    elif game.selected_track == 1 and gate_id >= 0 and gate_id == int(lane_hint.get("exit_shutter",-1)) and (
            not first_opening_gate or player_z < opening.clear_z or not is_finite(urgent_gate_eta)):
        if timed_gate_label.visible:
            _show_glacier_sequence(lane_hint,shutter_side,first_shutter)
        else:
            timed_gate_backdrop.hide()
            _update_biome_lane(lane_hint,INF)
        if not timed_gate_label.visible:
            # At high speed the closest shutter can be less than a HUD
            # update away from the end of the ice. Warn while still on it
            # only if a predicted collision leaves very little dry lead.
            var to_dry: float = (game.player.global_position.z-first_ice_exit_z)/maxf(2.0,forward_speed)
            var imminent_on_ice: bool = first_shutter and lane_hint["on_ice"] and (
                audible_gate_eta <= FIRST_SHUTTER_ICE_WARNING_SECONDS and (
                    audible_gate_eta-to_dry < FIRST_SHUTTER_MIN_DRY_LEAD))
            if not imminent_on_ice:
                audible_gate_eta = INF
    else:
        timed_gate_backdrop.visible = is_finite(urgent_gate_eta) or (
            game.selected_track == 1 and bridge_approach_active and timed_gate_label.visible)
        _update_biome_lane(lane_hint,urgent_gate_eta)
    _show_final_danger(gate_id,urgent_gate_eta,piston_contact_eta,lane_hint,vent_eta,still_racing)
    var arm_warning_was_active := return_arm_warning
    return_arm_warning = return_arm and is_finite(urgent_gate_eta) and return_eta >= urgent_gate_eta and (
        timed_gate_label.visible and not final_danger_active)
    if return_arm_warning:
        duel_label.hide()
    if return_arm_warning != arm_warning_was_active:
        _refresh_race_notification()
    if vent_eta < 0.20 or vent_eta > VENT_WARNING_SECONDS:
        vent_eta = INF
    if game.audio.warned_vents.has(vent_index):
        vent_eta = INF
    if game.audio.warned_timed_gates.has(gate_id):
        audible_gate_eta = INF
    if vent_eta < audible_gate_eta:
        game.audio.warn_vent(vent_index)
    elif is_finite(audible_gate_eta):
        game.audio.warn_timed_gate(gate_id,true)
    # Predict the next still-available, immediate-effect item. Clients
    # consult their local server-confirmed visibility; AI never receive UI.
    # The audio throttle below the warning prediction can clear its ETA
    # after a chime; visual priority must not depend on whether it was heard.
    var reaction_eta := minf(forge_exit_contact_eta,minf(urgent_gate_eta,
        minf(return_eta,minf(exit_eta,minf(piston_contact_eta,visual_vent_eta)))))
    var focus_warning := still_racing and timed_gate_backdrop.visible and (
        final_danger_active or is_finite(urgent_gate_eta) or reaction_eta <= 0.65)
    var launch_card := start_card_go and countdown_label.is_visible_in_tree()
    var item_reach := clampf(forward_speed*1.55,20.0,36.0)
    var next_item: Dictionary = game.race_items.nearest_available(
        game.player.global_position,game.player.racer_id,item_reach,bridge_approach_active) if (
        is_instance_valid(game.race_items) and still_racing and not launch_card) else {}
    var pickup_eta := float(next_item.get("distance",INF))/maxf(2.0,forward_speed)
    var opening_turbo: bool = game.selected_track == 0 and int(next_item.get("index",-1)) == 0
    # Keep the first diamond only if the player is already on an immediate
    # line to it before the threat. Do not invite a late detour for a bonus.
    var direct_opening_pickup := false
    if opening_turbo and pickup_eta <= 0.48 and forward_speed >= 9.0:
        var diamond: Node3D = game.race_items.items[0]
        var projected_x := RaceFeedback.projected_lane_x(game.player.global_position.x,velocity.x,pickup_eta)
        direct_opening_pickup = absf(projected_x-diamond.global_position.x) <= 1.55+pickup_eta*2.8
    rare_item_label.visible = not final_danger_active and not next_item.is_empty() and pickup_eta < pickup_limit and (
        not focus_warning or reaction_eta > 0.60 or direct_opening_pickup) and (
        not opening_turbo or game.woodworks_opening_cleared(player_z))
    var finish_turbo_approach := false
    if rare_item_label.visible and opening_turbo and route_hint.get("mode","") == "fork" and (
            forward_speed >= 9.0 and pickup_eta <= 0.48):
        var pickup: Node3D = game.race_items.items[0]
        var aim := RaceFeedback.projected_lane_x(game.player.global_position.x,velocity.x,pickup_eta)
        finish_turbo_approach = absf(aim-pickup.global_position.x) <= 1.55+pickup_eta*2.8
        rare_item_label.visible = finish_turbo_approach
    if rare_item_label.visible:
        var side := str(next_item["side"])
        var distance := ceili(float(next_item["distance"]))
        var coached_turbo := woodworks_guide_active and opening_turbo
        if race_ui_fr:
            var effect_name := str(RARE_EFFECT_FR.get(str(next_item["kind"]),"BONUS"))
            if coached_turbo:
                effect_name = "DIAMANT TURBO"
            # This is the side of the road, not a steer-away command.
            var lane := "VOIE GAUCHE" if side == "LEFT" else "VOIE DROITE"
            rare_item_label.text = "%s  •  %s  •  %d m" % [effect_name,lane,distance]
        elif coached_turbo:
            rare_item_label.text = "INSTANT TURBO DIAMOND  •  %s  •  %dm" % [side,distance]
        else:
            rare_item_label.text = "RARE %s  •  %s  •  %dm" % [str(next_item["label"]),side,distance]
        var color_index: int = game.race_items.current_effect(int(next_item["index"]))
        _set_race_caption_color(rare_item_label,
            RARE_ITEMS.COLORS[color_index].lightened(0.20))
    if merge_traffic != 0 or final_danger_active or timed_gate_backdrop.visible:
        bridge_gate.clear()
    var clean_route_emblem := 0
    shortcut_label.visible = still_racing and (not route_hint.is_empty() or not bridge_gate.is_empty()) and (
        not glacier_return_panel and not finish_turbo_approach)
    if not bridge_gate.is_empty():
        shortcut_label.text = "GATE %d / %d  •  %s  •  %dm" % [bridge_gate["number"],
            SHORTCUT_ROUTE.BRIDGE_POST_Z.size(),bridge_gate["action"],bridge_gate["distance"]]
        _set_race_caption_color(shortcut_label,TIME_LOSS if bridge_gate.get("traffic",false) else (
            SHORTCUT_ROUTE.FORK_BRIDGE_COLOR))
        if seconds_until > 1.15:
            hazard_label.hide()
        if ordinary_gate_clear and gate_eta > 0.8:
            timed_gate_label.hide()
    elif shortcut_label.visible:
        shortcut_label.text = game.shortcut_route.route_guidance_text(
            route_hint,game.player.global_position.z,forward_speed)
        shortcut_label.visible = not shortcut_label.text.is_empty()
        if shortcut_label.visible and merge_traffic == 0:
            var branch := -1 if route_hint.get("side") == "LEFT" else 1
            clean_route_emblem = branch if route_hint["mode"] == "fork" else branch*2
        var route_tint := SHORTCUT_ROUTE.FORK_BRIDGE_COLOR if route_hint["mode"] == "fork" else (
            SHORTCUT_ROUTE.GLACIER_RETURN_COLOR)
        if bridge_approach_active and merge_traffic < 0:
            # Do not ask a bridge racer to accelerate into an occupied merge.
            # Keep the direction and distance visible, but make the safe
            # immediate action explicit on every course.
            shortcut_label.text += "  •  %s  •  SAVE BOOST" % main_merge_traffic
        if route_hint["mode"] == "fork":
            var advice: Dictionary = game.shortcut_route.forge_fork_advice(game.player.global_position,velocity)
            if not advice.is_empty():
                clean_route_emblem = 0
                # A blocker before the portal owns the next steering instruction.
                var danger_before_fork := timed_gate_backdrop.visible and (
                    pickup_limit*forward_speed < player_z-SHORTCUT_ROUTE.ENTRY_PORTAL_Z)
                shortcut_label.text = advice["traffic"] if danger_before_fork else advice["text"]
                route_tint = SHORTCUT_ROUTE.FORK_BRIDGE_COLOR if danger_before_fork else advice["tint"]
                duel_label.hide()
        _set_race_caption_color(shortcut_label,route_tint)
    elif merge_traffic > 0 and not final_danger_active and not timed_gate_backdrop.visible:
        var bridge_side := "LEFT" if game.shortcut_route.side < 0 else "RIGHT"
        var bridge_traffic := "BRIDGE PACK" if game.race_moments.merge_threat_count > 1 else "BRIDGE TRAFFIC"
        shortcut_label.text = "%s %s" % [bridge_traffic,bridge_side]
        if seconds_until > 0.85:
            shortcut_label.text += "  •  SAVE BOOST" if game.race_moments.merge_threat_count > 1 else "  •  HOLD LINE"
        _set_race_caption_color(shortcut_label,SHORTCUT_ROUTE.MAIN_MERGE_INK)
        shortcut_label.show()
    if merge_traffic != 0 and (shortcut_label.visible or glacier_return_panel):
        duel_label.hide()
    # A later edge forecast can wait while the player reads the fork and
    # reacts to a closer live hazard. Keep the nearest edge cue available.
    if shortcut_label.visible and timed_gate_backdrop.visible and seconds_until > minf(
            urgent_gate_eta,minf(piston_contact_eta,vent_eta))+0.35:
        hazard_label.hide()
    var opening_traffic_blocks := false
    var opening_gap_visible := false
    if still_racing and not timed_gate_backdrop.visible and not final_danger_active:
        var opening_guidance: Dictionary = duel.live_opening_guidance(game.player.global_position,velocity)
        opening_traffic_blocks = bool(opening_guidance.get("blocked",false))
        var opening_target: Vector3 = opening_guidance.get("target",Vector3.INF)
        opening_gap_visible = opening_target.is_finite()
        _show_opening_traffic(opening_guidance)
    _trim_driving_cues(ordinary_gate_clear,gate_eta,forward_speed,glacier_return_panel)
    if opening_traffic_blocks or (opening_gap_visible and not opening_turbo) or (rare_item_label.visible and not direct_opening_pickup and (
            shortcut_label.visible and (hazard_label.visible or timed_gate_label.visible or biome_lane_label.visible))):
        rare_item_label.hide()
    if released >= 0.25 and not grip_return and not ice_impact and ice_drift == 0 and ice_entry <= 0.12:
        var woodworks_exit: bool = game.selected_track == 0 and not return_arm_warning and (
            player_z < game.race_director.event_z(RACE_DIRECTOR.WOODWORKS_RETURN_ARM))
        var opening_exit: bool = game.selected_track != 0 and is_instance_valid(opening) and (
            player_z < opening.clear_z and player_z > opening.clear_z-RACE_MOMENTS.OPENING_EXIT_RANGE and (
                not timed_gate_label.visible and not timed_gate_backdrop.visible))
        if woodworks_exit or opening_exit:
            speed_label.text += "  ↑"
    var table = _race_words("TOP RACERS\n","EN TÊTE\n")
    for i in range(min(3,ranking.size())):
        var r = ranking[i]
        var display: String = "TOI" if race_ui_fr and r.is_player and not game.net.is_active() else r.display_name
        table += "%02d  %s%s\n" % [i+1, display, " ★" if r.is_player else ""]
    if place > 3:
        table += _race_words("%02d  YOU ★","%02d  TOI ★") % place
    leaderboard.text = table.trim_suffix("\n")
    # A real imminent interception gets the strongest contrast. Keep the
    # authored route choices and the depth-tested rival body marker.
    # Keep tutorial progress, but let a genuine closing lane have the screen
    # to itself. Quiet previews and ordinary course signs do not suppress it.
    _update_woodworks_guide(str(route_hint.get("mode","")),
        rare_item_label.visible and int(next_item.get("index",-1)) == 0,
        final_danger_active or is_finite(urgent_gate_eta) or focus_warning or
        opening_traffic_blocks or opening_gap_visible)
    var coaching := woodworks_guide_label.is_visible_in_tree() and (
        player_z > SHORTCUT_ROUTE.ENTRY_PORTAL_Z-SHORTCUT_ROUTE.PORTAL_HALF_LENGTH)
    if coaching and not opening_turbo:
        rare_item_label.hide()
    # Improve a cue the player already needs to read; do not add another
    # row or replace a closer warning, actual traffic advice or lesson.
    var route_choice := false
    if still_racing and not launch_card and not coaching and not opening_traffic_blocks and (
            not opening_gap_visible and not timed_gate_backdrop.visible and not final_danger_active):
        route_choice = _show_early_route_choice(route_hint,lane_hint,clean_route_emblem,
            forward_speed,ordinary_gate_clear)
    if route_choice and not direct_opening_pickup:
        rare_item_label.hide()
    player_locator.set_pickup_preview(int(next_item["index"]) if rare_item_label.visible else -1)
    # Keep the actual closest rival locatable in the scene, but put route
    # instructions and teaching ahead of the optional chase caption/toasts.
    var quiet := still_racing and (launch_card or focus_warning or opening_gap_visible or (
        opening_traffic_blocks or coaching or route_choice))
    if quiet or (rare_item_label.visible and shortcut_label.visible) or (shortcut_label.visible and biome_lane_label.visible):
        duel_label.hide()
    if quiet_driving_hud != quiet:
        quiet_driving_hud = quiet
        _refresh_race_notification()
    _refresh_warning_badge(focus_warning)
    var shown_emblem := clean_route_emblem if shortcut_label.visible and not (
        focus_warning or final_danger_active or timed_gate_backdrop.visible) else 0
    if route_emblem != shown_emblem:
        route_emblem = shown_emblem
        driving_cue_backgrounds[shortcut_label].queue_redraw()
    for cue: Label in driving_cue_backgrounds:
        if race_ui_fr and cue.visible:
            cue.text = _localize_live_cue(cue.text)
            if cue in [shortcut_label,biome_lane_label,timed_gate_label,hazard_label]:
                cue.text = _localize_route_units(cue.text)
        _refresh_driving_cue_background(cue)
    if practice_entry_pending or not practice_landmarks.is_empty() or practice_passage_bounds != Vector2.ZERO:
        _update_practice_sector(forward_speed)
        _refresh_race_notification()

func _update_network_quality() -> void:
    network_quality_label.get_parent().show()
    var quality: String = game.net.quality_text()
    network_quality_label.text = "NET  " + quality
    if race_ui_fr:
        network_quality_label.text = network_quality_label.text.replace("NETWORK STALLED","SERVEUR MUET").replace(
            "CHECKING PING","LATENCE…").replace("CONNECTING","CONNEXION…").replace(
            "SLOW","LENT").replace("FAIR","MOYEN").replace("GOOD","BON")
    _set_race_caption_color(network_quality_label,
        Color("#ffac9b") if quality.contains("SLOW") or quality.contains("STALLED") else (
            Color("#ffe1a3") if quality.contains("FAIR") else Color("#b7f5d9")))

func _refresh_course_progress_value() -> void:
    if is_instance_valid(game.player):
        var z: float = game.player.global_position.z
        if game.player.finished:
            course_progress.value = 100.0
        elif is_finite(z):
            course_progress.value = clampf(-z/absf(game.FINISH_Z)*100.0,0.0,100.0)

func _update_race_progress_widgets(elapsed: float, awaiting_snapshot: bool) -> void:
    if not is_instance_valid(race_radar):
        return
    if awaiting_snapshot or opening_grid.visible:
        if awaiting_snapshot and race_radar.visible:
            # Drop the old sample; don't redraw stale dots during recovery.
            race_radar.reset()
        race_radar.hide()
        course_progress.hide()
        return
    var returning := not race_radar.visible
    race_radar.show()
    if returning:
        _refresh_course_progress_value()
    course_progress.show()
    race_radar.sample(maxf(elapsed,PROGRESS_RADAR.UPDATE_PERIOD) if returning else elapsed)

func _show_pending_race_data(had_snapshot: bool) -> void:
    # A quiet socket is not a disconnect. Stop presenting estimates based
    # on old positions, but keep the race view and Leave action available.
    network_quality_label.get_parent().show()
    network_quality_label.text = _race_words("LIVE DATA PAUSED","DONNÉES SUSPENDUES") if had_snapshot else (
        _race_words("SYNCING RACE…","SYNCHRONISATION…"))
    _set_race_caption_color(network_quality_label,Color("#ffce99"))
    var finish_known: bool = game.player.finished and is_finite(game.player.finish_time) and (
        game.player.finish_time > 0.0)
    remaining_label.text = _race_words("FINISH RECORDED","ARRIVÉE ENREGISTRÉE") if finish_known else (
        _race_words("WAITING FOR SERVER","EN ATTENTE DU SERVEUR"))
    if finish_known:
        var hundredths := roundi(game.player.finish_time*100.0)
        var seconds := hundredths/100
        clock_label.text = "%02d:%02d.%02d" % [seconds/60,seconds%60,hundredths%100]
    else:
        clock_label.text = "—"
    place_label.text = "#— / %d" % game.MARBLE_COUNT
    speed_label.text = "— KM/H"
    speed_label.get_parent().visible = not finish_known
    race_console_captions[2].visible = not finish_known
    leaderboard.text = _race_words("STANDINGS PENDING","CLASSEMENT EN ATTENTE")
    last_seen_rank = 0 # Do not celebrate a jump from stale rank after recovery.
    position_feedback.hide()
    duel_label.hide()
    boost_label.hide()
    for cue: Label in driving_cue_backgrounds:
        cue.hide()
        driving_cue_backgrounds[cue].hide()
    timed_gate_backdrop.hide()
    player_locator.set_pickup_preview(-1)
    _refresh_ice_status(false,false,0,false,false)
    if not quiet_driving_hud:
        quiet_driving_hud = true
        _refresh_race_notification()

func _show_early_route_choice(route: Dictionary, surface: Dictionary, clean_emblem: int,
        speed: float, ordinary_gate_clear: bool) -> bool:
    if game.net.is_active() or game.airtime.airborne or speed < 5.0 or (
            timed_gate_label.visible and not ordinary_gate_clear):
        return false
    if game.selected_track == 1 and biome_lane_label.visible and int(surface.get("index",-1)) == 0 and (
            not surface.get("on_ice",false) and float(surface.get("eta",INF)) >= 0.60 and
            float(surface.get("eta",INF)) <= 1.65):
        # The ice's actual footprint and upcoming shutter determine this
        # grip option. It is not a promise the lane is clear of rivals.
        var grip := "CENTER" if surface["grip_center"] else str(surface["other"])
        biome_lane_label.text = "ICE %s  •  MORE GRIP %s  •  %dm" % [surface["side"],grip,surface["distance"]]
        return true
    if not shortcut_label.visible or absi(clean_emblem) != 1 or route.get("mode","") != "fork":
        return false
    var distance := int(route.get("distance",0))
    if distance < 12 or distance > 26 or float(distance)/speed > 2.45:
        return false
    # Earlier education, not a turn command: the final fork restores its
    # exact arrows/timing, and the Forge's actual traffic advice wins.
    var tag := "NARROW, BOOST BONUS" if game.selected_track == 0 else (
        "JUMP ON DECK" if game.selected_track == 2 else "")
    if tag.is_empty():
        return false
    var left := clean_emblem < 0
    var main := _race_words("MAIN TRACK","PISTE")
    var left_option := "↖ BRIDGE LEFT (%s)" % tag if left else "↑ "+main
    var right_option := main+" ↑" if left else "BRIDGE RIGHT (%s) ↗" % tag
    shortcut_label.text = "%s / %s  •  %dm" % [left_option,right_option,distance]
    return true

func _draw_route_emblem() -> void:
    if route_emblem == 0:
        return
    # Draw on the existing route plaque: no overlay over the racing line.
    # The silhouette encodes split/join and side even without color.
    var plaque := driving_cue_backgrounds[shortcut_label]
    var center := Vector2(-14.0,plaque.size.y*0.5)
    var ink := Color("#fff1d2") if absi(route_emblem) == 1 else Color("#dcf7ff")
    var side := signf(float(route_emblem))
    plaque.draw_style_box(route_emblem_style,Rect2(center-Vector2(11.0,9.0),Vector2(22.0,18.0)))
    plaque.draw_line(center+Vector2(0,5),center+Vector2(0,-5),ink,2.4,true)
    if absi(route_emblem) == 1:
        plaque.draw_line(center+Vector2(0,2),center+Vector2(side*6,-4),ink,2.4,true)
    else:
        plaque.draw_line(center+Vector2(-side*6,5),center+Vector2(0,-2),ink,2.4,true)

# Only an explicit steering instruction can turn the warning into a
# directional symbol. A hazard's side ("SHUTTER LEFT") is not a safe lane.
static func _explicit_warning_side(caption: String) -> int:
    var side := 0
    for part in caption.split("•",false):
        var next_side := 0
        match part.strip_edges():
            "DODGE! GO LEFT", "GAP LEFT", "DODGE LEFT":
                next_side = -1
            "DODGE! GO RIGHT", "GAP RIGHT", "DODGE RIGHT":
                next_side = 1
        if next_side == 0:
            continue
        if side != 0 and side != next_side:
            return 0
        side = next_side
    return side

func _refresh_warning_badge(focused: bool) -> void:
    var side := 0
    if focused:
        # Use the winning banner before localization. A secondary ice
        # forecast must never supply an arrow for a different obstacle.
        if timed_gate_label.visible:
            side = _explicit_warning_side(timed_gate_label.text)
        elif biome_lane_label.visible and is_equal_approx(
                biome_lane_label.anchor_top,timed_gate_label.anchor_top):
            side = _explicit_warning_side(biome_lane_label.text)
    if driving_focused == focused and urgent_steer_side == side:
        return
    if driving_focused != focused:
        driving_focused = focused
        timed_gate_backdrop.add_theme_stylebox_override("panel",
            urgent_driving_style if focused else ordinary_driving_style)
    urgent_steer_side = side
    timed_gate_backdrop.queue_redraw()

func _draw_imminent_warning() -> void:
    if not driving_focused:
        return
    # Draw outside the caption's left edge so it never narrows text or
    # changes a cue's location. White outline + dark fill deliberately
    # communicate urgency even without color or sound.
    var center := Vector2(-18.0,timed_gate_backdrop.size.y*0.5)
    var ink := Color("#fff9f1")
    if urgent_steer_side != 0:
        var tip := center+Vector2(7.5*urgent_steer_side,0)
        var tail := center-Vector2(7.5*urgent_steer_side,0)
        var wing := center-Vector2(0.5*urgent_steer_side,0)
        var bounds := Rect2(center-Vector2(12,10),Vector2(24,20))
        timed_gate_backdrop.draw_rect(bounds,Color("#151720"))
        timed_gate_backdrop.draw_rect(bounds,ink,false,2.0,true)
        timed_gate_backdrop.draw_line(tail,tip,ink,2.4,true)
        timed_gate_backdrop.draw_polyline(PackedVector2Array([
            wing+Vector2(0,-5),tip,wing+Vector2(0,5)
        ]),ink,2.4,true)
        return
    var vertices := PackedVector2Array([
        center+Vector2(0,-12),center+Vector2(13,10),center+Vector2(-13,10)
    ])
    var outline := vertices.duplicate()
    outline.append(vertices[0])
    timed_gate_backdrop.draw_colored_polygon(vertices,Color("#151720"))
    timed_gate_backdrop.draw_polyline(outline,ink,2.4,true)
    timed_gate_backdrop.draw_line(center+Vector2(0,-4),center+Vector2(0,2),ink,2.6,true)
    timed_gate_backdrop.draw_circle(center+Vector2(0,6),1.6,ink)

func _show_opening_traffic(guidance: Dictionary) -> void:
    var target: Vector3 = guidance.get("target",Vector3.INF)
    var blocked: bool = guidance.get("blocked",false)
    if not target.is_finite() and not blocked:
        return
    if blocked:
        hazard_label.text = "ENTRY TRAFFIC  •  SAVE BOOST"
        if race_ui_fr:
            var action := "RELÂCHE LE TURBO" if game.boosting or game.is_boost_held() else "ATTENDS POUR LE TURBO"
            hazard_label.text = "PASSAGE OCCUPÉ  •  "+action
        _set_race_caption_color(hazard_label,TIME_LOSS)
    else:
        var movement: float = target.x-game.player.global_position.x
        var action := "HOLD LINE" if absf(movement) < 0.48 else ("LEFT" if movement < 0.0 else "RIGHT")
        hazard_label.text = "MINT GAP  •  "+action
        _set_race_caption_color(hazard_label,TIME_GAIN)
    hazard_label.show()
    duel_label.hide()

func _trim_driving_cues(ordinary_gate_clear: bool, gate_eta: float,
        forward_speed: float, glacier_return_panel: bool) -> void:
    if glacier_return_panel:
        duel_label.hide()
        return
    if not shortcut_label.visible:
        return
    # Keep the decision at the fork plus any useful obstacle warning.
    # Calm forecasts and rival text can yield while the road is busy.
    if ordinary_gate_clear and not timed_gate_backdrop.visible and (
            hazard_label.visible or biome_lane_label.visible or gate_eta > CLEAR_GATE_NEAR_SECONDS):
        timed_gate_label.hide()
    var busy_approach := forward_speed >= 2.0 and (
        hazard_label.visible or timed_gate_label.visible or biome_lane_label.visible)
    if bridge_approach_active or busy_approach:
        duel_label.hide()

func _refresh_driving_cue_background(cue: Label) -> void:
    var background := driving_cue_backgrounds[cue]
    # An urgent alert already has a dedicated wide panel.
    var on_urgent_panel := timed_gate_backdrop.visible and (cue == timed_gate_label or (
        cue == biome_lane_label and is_equal_approx(cue.anchor_top,timed_gate_label.anchor_top)))
    background.visible = cue.visible and not cue.text.is_empty() and not on_urgent_panel
    if not background.visible:
        return
    var font_size := cue.get_theme_font_size("font_size")
    var measure_key := "%s|%d|%.1f|%.1f" % [
        cue.text,font_size,cue.size.x,cue.size.y]
    if driving_cue_measure_cache.get(cue,"") == measure_key:
        return
    driving_cue_measure_cache[cue] = measure_key
    var font := cue.get_theme_font("font")
    var text_width := font.get_string_size(cue.text,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x
    var text_height := float(cue.get_line_height())*maxi(1,cue.get_line_count())
    background.size = Vector2(minf(cue.size.x,text_width+22.0),minf(cue.size.y,text_height+6.0))
    background.position = (cue.size-background.size)*0.5

func _show_final_danger(gate_id: int, urgent_gate_eta: float, piston_contact_eta: float,
        lane_hint: Dictionary, vent_eta: float, still_racing: bool) -> void:
    # Keep the nearest final-sector steering instruction in the existing
    # danger row. Later cues stay quiet until the marble clears the hazard.
    var last_gate: bool = gate_id >= 0 and gate_id == game.race_director.EVENT_Z.size()-1
    var last_surface: bool = not lane_hint.is_empty() and (
        int(lane_hint["index"]) == game.course_mechanics.ZONE_Z.size()-1)
    var final_gate_eta := urgent_gate_eta if last_gate and timed_gate_label.visible else INF
    if last_gate and game.selected_track == 2 and timed_gate_label.visible and timed_gate_backdrop.visible:
        final_gate_eta = piston_contact_eta
    var final_surface_eta := INF
    if last_surface and biome_lane_label.visible:
        if game.selected_track == 2 and vent_eta <= VENT_WARNING_SECONDS:
            final_surface_eta = vent_eta
        elif game.selected_track == 1 and lane_hint.get("on_line",false) and (
                float(lane_hint["eta"]) <= FINAL_OBSTACLE_WARNING_SECONDS):
            final_surface_eta = float(lane_hint["eta"])
    var final_warning: Dictionary = game.final_obstacle_art.approach_warning(
        game.player.global_position,game.player.linear_velocity,FINAL_OBSTACLE_WARNING_SECONDS) if (
        still_racing and is_instance_valid(game.final_obstacle_art)) else {}
    var final_obstacle_eta := float(final_warning.get("eta",INF))
    var danger_was_active := final_danger_active
    final_danger_active = is_finite(minf(final_obstacle_eta,minf(final_gate_eta,final_surface_eta)))
    if final_danger_active:
        hazard_label.hide()
        timed_gate_backdrop.show()
        if final_obstacle_eta < minf(final_gate_eta,final_surface_eta):
            timed_gate_label.text = "%s  •  %s" % [final_warning["text"],_gate_contact_caption(final_obstacle_eta)]
            _set_race_caption_color(timed_gate_label,Color("#ffae91"))
            timed_gate_label.show()
            biome_lane_label.hide()
        elif final_surface_eta < final_gate_eta:
            timed_gate_label.hide()
            _update_biome_lane(lane_hint,INF,true)
        else:
            biome_lane_label.hide()
        duel_label.hide()
    if final_danger_active != danger_was_active:
        _refresh_race_notification()

func _update_practice_sector(forward_speed: float) -> void:
    practice_hint_ready = false
    var sector: int = game.practice_sector
    var z: float = game.player.global_position.z
    if game.net.is_active() or game.player.finished or game.player.eliminated or z <= practice_bounds.y:
        practice_entry_pending = false
        practice_landmarks.clear()
        practice_passage_bounds = Vector2.ZERO
        race_radar.set_practice_passage(Vector2.ZERO)
        race_radar.set_practice_marker(NAN)
        return
    if game.race_state == "COUNTDOWN":
        if sector == 0:
            practice_sector_label.text = "PASSAGE 1\nFROM THE START" if game.practice_passage == 1 else (
                "FOCUS SECTOR 1\nFROM THE START")
            practice_hint_ready = true
        return
    practice_farthest_z = minf(practice_farthest_z,z)
    practice_entry_pending = practice_farthest_z > practice_bounds.x
    if practice_passage_bounds != Vector2.ZERO:
        _update_practice_passage(z,forward_speed)
    var route := COURSE_BRIEFING.LandmarkRoute.BRIDGE if bridge_approach_active else COURSE_BRIEFING.LandmarkRoute.MAIN
    for index in practice_landmarks.size():
        var landmark := practice_landmarks[index]
        var obstacle_z: float = landmark["z"]
        if practice_farthest_z <= obstacle_z or landmark["route"] != route:
            continue
        var approach_z: float = landmark["approach_z"]
        var approach_distance := z-approach_z
        var in_range := approach_distance <= clampf(forward_speed*1.15,10.0,24.0)
        if practice_entry_pending and (approach_z <= practice_bounds.x or not in_range):
            break
        race_radar.set_practice_marker(approach_z if approach_distance > 0.0 else obstacle_z)
        if in_range and not practice_hint_ready:
            var distance := "%d m TO APPROACH" % ceili(approach_distance) if approach_distance > 0.0 else (
                "%d m AHEAD" % ceili(z-obstacle_z))
            practice_sector_label.text = "%d  %s\n%s" % [index+1,landmark["title"],distance]
            practice_hint_ready = true
        return
    race_radar.set_practice_marker(practice_bounds.x if practice_entry_pending else NAN)
    if not practice_hint_ready and practice_entry_pending and z-practice_bounds.x <= clampf(forward_speed*2.0,16.0,44.0):
        practice_sector_label.text = "FOCUS SECTOR %d\n%d m TO ENTRY" % [sector+1,ceili(z-practice_bounds.x)]
        practice_hint_ready = true

func _update_practice_passage(z: float, forward_speed: float) -> void:
    if practice_farthest_z <= practice_passage_bounds.y:
        practice_passage_bounds = Vector2.ZERO
        race_radar.set_practice_passage(Vector2.ZERO)
        return
    var entry_distance := z-practice_passage_bounds.x
    var inside := entry_distance <= 0.0
    race_radar.set_practice_passage(practice_passage_bounds,inside)
    if entry_distance > clampf(forward_speed*1.25,12.0,30.0):
        return
    var distance := z-practice_passage_bounds.y if inside else entry_distance
    practice_sector_label.text = "PASSAGE %d\n%d m TO %s" % [
        game.practice_passage,ceili(distance),"EXIT" if inside else "ENTRY"]
    practice_hint_ready = true

func _show_forge_piston_exit(threat: Dictionary, lane: Vector3, eta: float) -> void:
    var action := "SAVE BOOST"
    if lane.is_finite():
        var change: float = lane.x-game.player.global_position.x
        action = "HOLD LINE" if absf(change) < 0.35 else ("GAP LEFT" if change < 0.0 else "GAP RIGHT")
    timed_gate_label.text = "AFTER PISTON  •  %s  •  %s  •  %s" % [
        threat["label"],action,"NOW" if eta < 0.10 else "%.1fs" % eta]
    var blocking: bool = threat.get("blocking",false)
    _set_race_caption_color(timed_gate_label,Color("#ffc39a") if blocking else Color("#a1edcc"))
    timed_gate_label.show()
    timed_gate_backdrop.visible = blocking
    if blocking:
        hazard_label.hide()
        biome_lane_label.hide()
        duel_label.hide()

func _show_forge_hazard(vent: Dictionary, gate_eta: float, piston_priority: float,
        vent_priority: float) -> void:
    # One driving message, with optional item guidance below it.
    # If a real threat is imminent, the earliest entry wins. Otherwise,
    # keep the forecast for whichever obstacle the player encounters first.
    var show_vent := not vent.is_empty() and (
        vent_priority < piston_priority or (
            not is_finite(piston_priority) and float(vent["eta"]) <= gate_eta))
    timed_gate_label.visible = timed_gate_label.visible and not show_vent
    if show_vent:
        biome_lane_label.anchor_top = timed_gate_label.anchor_top
        biome_lane_label.anchor_bottom = timed_gate_label.anchor_bottom
        _update_biome_lane(vent,INF)
    else:
        biome_lane_label.hide()
    timed_gate_backdrop.visible = is_finite(vent_priority) if show_vent else (
        timed_gate_label.visible and is_finite(piston_priority))

func _show_glacier_sequence(ice: Dictionary, threatened_side: String, first_shutter: bool) -> void:
    timed_gate_label.hide()
    var on_ice: bool = ice["on_ice"]
    var surface_entry: bool = float(ice["eta"]) > 0.0
    if not on_ice and not surface_entry and not threatened_side.is_empty():
        timed_gate_label.show()
        timed_gate_backdrop.show()
        biome_lane_label.hide()
        return
    _update_biome_lane(ice,INF,true)
    if on_ice and not threatened_side.is_empty():
        biome_lane_label.text = "STEER GENTLY  •  THEN AIM CENTER" if first_shutter else (
            "STEER GENTLY  •  SHUTTER %s AFTER ICE" % threatened_side)
    timed_gate_backdrop.visible = on_ice or not threatened_side.is_empty()

func _refresh_ice_status(grip: bool, impact: bool, drift: int, ice: bool, driving: bool) -> void:
    var panel := ice_status_label.get_parent() as PanelContainer
    var caption := ""
    var ink := Color("#bfe9ff")
    if driving:
        # Keep the original measured priority: recovered grip, impact,
        # observed lateral drift, then entry. Do not invent a safe side.
        if grip:
            caption = _race_words("GRIP RESTORED","ADHÉRENCE RETROUVÉE")
            ink = Color("#a5f2d4")
        elif impact:
            caption = _race_words("CONTACT ON ICE","CONTACT SUR GLACE")
            ink = Color("#ffd2cb")
        elif drift != 0:
            caption = _race_words("DRIFTING LEFT","DÉRIVE À GAUCHE") if drift < 0 else (
                _race_words("DRIFTING RIGHT","DÉRIVE À DROITE"))
        elif ice:
            caption = _race_words("ON ICE","SUR GLACE")
    panel.visible = not caption.is_empty()
    if panel.visible and ice_status_label.text != caption:
        ice_status_label.text = caption
        _set_race_caption_color(ice_status_label,ink)

func _update_biome_lane(hint: Dictionary, urgent_gate_eta: float, primary := false) -> void:
    biome_lane_label.hide()
    if game.selected_track == 1:
        biome_lane_label.anchor_left = timed_gate_label.anchor_left if primary else 0.285
        biome_lane_label.anchor_right = timed_gate_label.anchor_right if primary else 0.715
        biome_lane_label.anchor_top = timed_gate_label.anchor_top if primary else SURFACE_CUE_TOP
        biome_lane_label.anchor_bottom = timed_gate_label.anchor_bottom if primary else SURFACE_CUE_BOTTOM
        _set_race_caption_size(biome_lane_label,19 if primary else 17)
    if hint.is_empty():
        return
    # A moving obstacle before the ice takes priority unless the player
    # has already entered the slab and needs to manage steering there.
    if is_finite(urgent_gate_eta) and not hint.get("on_ice",false) and (
            float(hint["eta"]) >= urgent_gate_eta):
        return
    var cue: String
    var tint := Color("#b8ecff")
    if game.selected_track == 1:
        var on_ice: bool = hint["on_ice"]
        var entering_ice: bool = hint["on_line"] and float(hint["eta"]) < 0.40
        var grip := "GRIP CENTER" if hint["grip_center"] else "GRIP %s" % hint["other"]
        cue = "STEER GENTLY" if on_ice or entering_ice else grip
        var timing := "%.1fs" % float(hint["eta"]) if -game.player.linear_velocity.z >= 9.0 else "%dm" % int(hint["distance"])
        biome_lane_label.text = "ON ICE  •  STEER GENTLY" if on_ice else (
            "ICE %s  •  %s  •  %s" % [hint["side"],cue,timing])
        tint = Color("#ffe09d") if on_ice or entering_ice else Color("#c3edff")
    else:
        tint = Color("#ffc39a")
        if hint["on_line"]:
            cue = "DODGE %s" % hint["other"]
            tint = Color("#ff9b85")
        else:
            cue = "LINE CLEAR" if hint["active"] else "EST. COOL"
        var timing := "%.1fs" % float(hint["contact_eta"]) if hint["on_line"] else "%dm" % int(hint["distance"])
        biome_lane_label.text = "VENT %s  •  %s  •  %s" % [hint["side"],cue,timing]
    _set_race_caption_color(biome_lane_label,tint)
    biome_lane_label.show()

func _refresh_race_notification() -> void:
    # Finish feedback keeps its priority. Other timers continue to expire
    # while the driving cue has the screen to itself.
    race_moment_label.visible = moment_remaining > 0.0 and (
        not final_danger_active or moment_priority >= 3) and (
        not return_arm_warning or moment_priority >= 3) and (
        not quiet_driving_hud or moment_priority >= 3) and (
        toast_remaining <= 0.0 or moment_priority > 0)
    checkpoint_label.visible = not quiet_driving_hud and not final_danger_active and toast_remaining > 0.0 and (
        not race_moment_label.visible)
    position_feedback.visible = not quiet_driving_hud and not final_danger_active and not return_arm_warning and rank_toast_seconds > 0.0 and (
        not checkpoint_label.visible and not race_moment_label.visible)
    practice_sector_label.visible = practice_hint_ready and not final_danger_active and (
        not timed_gate_backdrop.visible and not position_feedback.visible and (
            not checkpoint_label.visible and not race_moment_label.visible))
    var opacity := 0.0
    if race_moment_label.visible:
        opacity = minf(1.0,moment_remaining*4.0)
    elif checkpoint_label.visible:
        opacity = minf(1.0,toast_remaining*3.0)
    elif position_feedback.visible:
        opacity = minf(1.0,rank_toast_seconds*3.0)
    elif practice_sector_label.visible:
        opacity = 1.0
    race_notification_backdrop.visible = opacity > 0.0
    race_notification_backdrop.modulate.a = opacity

func show_course_event(kind: String) -> void:
    var labels := {
        "speed": "WOODLAND  /  SPEED LINE!",
        "ice": "GLACIER  /  ICE DRIFT!",
        "vent": "FORGE  /  HEAT BLAST!",
        "shortcut": "SHORTCUT  /  PERFECT LINE!",
        "jump": "AIRTIME  /  CLEAN LAUNCH!",
        "apex": "BANKED APEX  /  PERFECT CREST BOOST!",
        "bridge_gate_1": "BRIDGE SKILL  /  GATE 1 OF 3!",
        "bridge_gate_2": "BRIDGE SKILL  /  GATE 2 OF 3!",
        "bridge_perfect": "PERFECT BRIDGE  /  TRIPLE-GATE BOOST!",
        "bridge_missed": "GATE MISSED  /  SHORTCUT STILL OPEN",
        "near_miss": "NEAR MISS  /  CLEAN PASS!",
        "near_miss_precision": "PRECISION PASS  /  EXTRA MOMENTUM!",
        "near_miss_chain": "PRECISION STREAK  /  MOMENTUM BONUS!"
    }
    checkpoint_label.text = str(labels.get(kind,"COURSE HAZARD"))
    checkpoint_label.add_theme_color_override("font_color",
        Color("#b6edff") if kind in ["ice","shortcut","jump","apex",
            "near_miss","near_miss_precision","near_miss_chain",
            "bridge_gate_1","bridge_gate_2","bridge_perfect"] else Color("#ffcb8c"))
    toast_remaining = 1.45
    _refresh_race_notification()

func show_item_pickup(kind: String, hit_mask := 0, dash_charge := 0.0,
        escape := false, slingshot_strength := 0.0) -> void:
    player_locator.set_pickup_preview(-1)
    var labels := {
        "turbo": "RARE ITEM  /  INSTANT TURBO!",
        "spring": "RARE ITEM  /  SUPER JUMP!",
        "pulse": "RARE ITEM  /  SHOCKWAVE!",
        "stabilizer": "RARE ITEM  /  STEADY DASH!",
        "slingshot": "RARE ITEM  /  SLINGSHOT!",
        "aegis": "AEGIS  •  ONE HIT / 5s"
    }
    var french_receipts := {
        "turbo":"TURBO INSTANTANÉ !","spring":"SUPER SAUT !",
        "pulse":"ONDE DE CHOC !","stabilizer":"STABILISATEUR !",
        "slingshot":"ASPIRATION !","aegis":"BOUCLIER  •  1 CHOC / 5 s"
    }
    checkpoint_label.text = _race_words(str(labels.get(kind,"RARE ITEM!")),
        str(french_receipts.get(kind,"BONUS !")))
    if kind == "pulse" and hit_mask > 0:
        var hits := 0
        for id in range(game.MARBLE_COUNT):
            if (hit_mask & (1 << id)) != 0:
                hits += 1
        if hits > 0:
            checkpoint_label.text = _race_words("SHOCKWAVE  •  %d HIT%s",
                "ONDE DE CHOC  •  %d IMPACT%s") % [hits,"S" if hits > 1 else ""]
    if kind == "stabilizer" and dash_charge > 0.005:
        checkpoint_label.text = _race_words("STEADY DASH  •  +%d%% BOOST",
            "STABILISATEUR\nTURBO +%d%%") % roundi(dash_charge*100.0)
    elif kind == "pulse" and escape:
        checkpoint_label.text = _race_words("SHOCKWAVE  •  ESCAPE DASH!","ONDE DE CHOC  •  ÉCHAPPÉE !")
    elif kind == "slingshot":
        checkpoint_label.text = _race_words("SLINGSHOT  •  ","ASPIRATION  •  ")+(
            _race_words("PERFECT DRAFT!","PARFAITE !") if slingshot_strength >= 0.85 else (
            _race_words("DRAFT BOOST!","TURBO !") if slingshot_strength >= 0.25 else
            _race_words("SOLO DASH!","ÉLAN SOLO !")))
    var effect := RARE_ITEMS.ITEM_KINDS.find(kind)
    var tint: Color = RARE_ITEMS.COLORS[effect].lightened(0.20) if effect >= 0 else Color("#9af5e2")
    checkpoint_label.add_theme_color_override("font_color",tint)
    toast_remaining = 1.8
    _refresh_race_notification()

func _gap_time(seconds: float) -> String:
    return "0.00s" if absf(seconds) < VISIBLE_TIME_GAP else "%+.2fs" % seconds

func _gap_color(seconds: float) -> Color:
    if seconds <= -VISIBLE_TIME_GAP:
        return TIME_GAIN
    return TIME_LOSS if seconds >= VISIBLE_TIME_GAP else TEXT

func show_checkpoint(number: int, sector_time: float = 0.0, previous_try: float = NAN,
        ghost_delta: float = NAN, friend_target := false) -> void:
    var timing := "  •  %.2fs" % sector_time if sector_time > 0.0 else ""
    var comparison := ""
    if is_finite(ghost_delta):
        comparison = (_race_words("\n%+.3fs VS TARGET","\n%+.3fs SUR L’OBJECTIF") % ghost_delta if (
            friend_target) else _race_words("\n%s VS GHOST","\n%s SUR LE FANTÔME") % _gap_time(ghost_delta))
        checkpoint_label.add_theme_color_override("font_color",_gap_color(ghost_delta))
    elif is_finite(previous_try) and previous_try > 0.0 and sector_time > 0.0:
        var delta := sector_time-previous_try
        comparison = _race_words("\n%s VS LAST RUN","\n%s SUR TON DERNIER ESSAI") % _gap_time(delta)
        checkpoint_label.add_theme_color_override("font_color",_gap_color(delta))
    else:
        checkpoint_label.add_theme_color_override("font_color",ORANGE)
    var checkpoint_text := _race_words("SECTOR %d / %d%s%s","SECTEUR %d / %d%s%s") % [
        number,game.CHECKPOINT_Z.size()+1,timing,comparison]
    checkpoint_label.text = _localize_route_units(checkpoint_text) if race_ui_fr else checkpoint_text
    toast_remaining = 2.5 if is_finite(ghost_delta) else 2.15
    _refresh_race_notification()

func _show_retry_time(label: Label, scope: String, before: float, after: float) -> void:
    var previous := roundi(before*100.0)
    var current := roundi(after*100.0)
    var difference := (current-previous)/100.0
    var change := "SAME TIME" if current == previous else (
        "%.2fs %s" % [absf(difference),"FASTER" if difference < 0.0 else "SLOWER"])
    label.text = "%s VS LAST TRY   %.2fs → %.2fs   •   %s" % [
        scope,previous/100.0,current/100.0,change]
    label.add_theme_color_override("font_color",_gap_color(difference))
    label.show()

func _archived_ghost_time() -> float:
    if game.practice_sector >= 0 or not is_instance_valid(game.best_ghost) or game.best_ghost.replay_available:
        return 0.0
    var best: float = game.best_ghost.historical_best_time
    return best if is_finite(best) and best > 0.0 else 0.0

func _show_sector_results(status: Dictionary, finished_solo: bool) -> void:
    slowest_sector = -1
    sector_result_hint.hide()
    sector_retry_comparison.hide()
    passage_retry_comparison.hide()
    var times: Array = status.get("sector_times",[])
    var records: Array = status.get("sector_records",[])
    var crossings: Array = status.get("ghost_deltas",[])
    var finish_gap := float(crossings[3]) if finished_solo and crossings.size() == 4 else NAN
    var has_times := finished_solo and times.size() == 4
    var archived_time := _archived_ghost_time() if finished_solo else 0.0
    var has_archive := archived_time > 0.0
    sector_results.visible = has_times or is_finite(finish_gap) or has_archive
    if not sector_results.visible:
        return
    sector_result_row.visible = has_times
    sector_result_header.text = "SECTOR TIMES" if has_times else ""
    if is_finite(finish_gap):
        var finish_comparison := "FINISH %s VS GHOST" % _gap_time(finish_gap)
        sector_result_header.text = "SECTOR TIMES  •  " + finish_comparison if has_times else finish_comparison
    elif has_archive:
        # A previous ruleset can retain a personal time without supplying
        # a pace marker, delta or recommendation against the current race.
        sector_result_header.text = _race_words("ARCHIVED GHOST: %s  •  NOT COMPARED",
            "ANCIEN FANTÔME : %s  •  NON COMPARÉ") % _format_result_clock(archived_time,2)
    if not has_times:
        return
    var practice: Dictionary = status.get("practice_comparison",{})
    if not practice.is_empty():
        var targeted := int(practice["sector"])
        _show_retry_time(sector_retry_comparison,"SECTOR %d" % (targeted+1),
            practice["previous"],times[targeted])
        var passage: Dictionary = practice.get("target_passage",{})
        if not passage.is_empty():
            _show_retry_time(passage_retry_comparison,"TARGET PASSAGE %d" % int(passage["number"]),
                passage["previous"],passage["current"])
    var has_ghost_sectors := crossings.size() == 4
    for crossing in crossings:
        has_ghost_sectors = has_ghost_sectors and is_finite(float(crossing))
    var previous_gap := 0.0
    var largest_loss := 0.0
    for sector in range(4):
        var time_label := sector_result_times[sector]
        var record := records.size() == 4 and bool(records[sector])
        time_label.text = "%.2fs%s" % [float(times[sector])," ★" if record else ""]
        time_label.add_theme_color_override("font_color",ORANGE if record else TEXT)
        var gap_label := sector_result_gaps[sector]
        gap_label.visible = has_ghost_sectors
        if has_ghost_sectors:
            var gap := float(crossings[sector])-previous_gap
            previous_gap = float(crossings[sector])
            gap_label.text = _gap_time(gap)
            gap_label.add_theme_color_override("font_color",_gap_color(gap))
            if gap >= VISIBLE_TIME_GAP and gap > largest_loss:
                largest_loss = gap
                slowest_sector = sector
    sector_result_hint.show()
    sector_result_hint.text = "VIEW MAP  →  CHOOSE A SECTOR"
    if slowest_sector >= 0:
        sector_result_hint.text = "MOST TIME LOST  •  SECTOR %d  %s    →    VIEW MAP" % [
            slowest_sector+1,_gap_time(largest_loss)]
    var hotspot: Dictionary = practice.get("worst_passage",{})
    if not hotspot.is_empty():
        sector_result_hint.text = "SECTOR %d  •  PASSAGE %d  %s    →    VIEW MAP" % [
            int(practice["sector"])+1,hotspot["number"],_gap_time(hotspot["loss"])]

# Presentation only: priority reflects the actual trusted solo result.
# No achievements are awarded here, and online/DNF cannot inherit a medal.
static func earned_result_highlight(status: Dictionary, online: bool, place: int) -> String:
    if online or not bool(status.get("finished",false)) or place < 1:
        return ""
    if bool(status.get("unlocked",false)):
        return "NEW CIRCUIT UNLOCKED"
    var styles: Array = status.get("mastery_styles",[])
    if not styles.is_empty():
        return "NEW MARBLE  •  "+str(styles.back())
    if bool(status.get("league_promoted",false)):
        return "LICENSE PROMOTION  •  "+str(status.get("league_tier",""))
    if bool(status.get("layout_first_win",false)):
        return "FIRST LAYOUT VICTORY"
    if bool(status.get("layout_first_podium",false)):
        return "FIRST LAYOUT PODIUM"
    if bool(status.get("precision_new_record",false)):
        return "PRECISION MEDAL  •  "+str(status.get("precision_medal",""))
    if bool(status.get("ghost_record",false)) or bool(status.get("layout_record",false)):
        return "PERSONAL BEST"
    if bool(status.get("perfect_bridge",false)):
        return "PERFECT BRIDGE  •  3/3 GATES"
    if int(status.get("precision_passes",0)) == 3:
        return "PERFECT PRECISION  •  3/3"
    return ""

func _restore_result_card_anchors() -> void:
    # Containers clamp size to a temporarily expanded minimum. Restoring
    # zero offsets returns to the layout anchors instead of inheriting the
    # previous race's measured content height.
    results_card.offset_left = 0.0
    results_card.offset_top = 0.0
    results_card.offset_right = 0.0
    results_card.offset_bottom = 0.0
    var intended := results_layer.size*Vector2(
        results_card.anchor_right-results_card.anchor_left,
        results_card.anchor_bottom-results_card.anchor_top)
    if intended.x > 0.0 and intended.y > 0.0:
        results_card.size = intended
        results_card.queue_sort()

func _settle_podium_layout() -> void:
    _result_layout_revision += 1
    var revision := _result_layout_revision
    # Wait for the inner labels, focus column and card to each sort once.
    # No per-frame work after these four result-only layout passes.
    for frame in range(4):
        await get_tree().process_frame
        if revision != _result_layout_revision or not results_layer.visible:
            return
        _restore_result_card_anchors()

func _set_result_details(open: bool) -> void:
    results_scroll.visible = open
    result_focus.visible = not open
    result_details_button.text = _race_words("BACK TO RECAP","RETOUR AU RÉCAP") if open else (
        _race_words("RACE DETAILS","DÉTAILS DE LA COURSE"))
    if result_trophy_well.visible:
        _settle_podium_layout()

func _show_result_podium(finishers: Array, show_podium: bool, photo: bool) -> void:
    # Do not repeat the solo result when no other marble has finished yet.
    var repeats_hero: bool = finishers.size() == 1 and finishers[0] == game.player
    result_podium.visible = show_podium and not finishers.is_empty() and not repeats_hero
    if not result_podium.visible:
        return
    var colors := [Color("#ffcf76"),Color("#bed4ea"),Color("#e6a98a")]
    result_podium.move_child(result_podium_cards[0],1 if finishers.size() == 3 else 0)
    var result_format := _race_words("%s  /  %.3fs","%s  /  %.3f s") if photo else (
        _race_words("%s  /  %.2fs","%s  /  %.2f s"))
    var ranks := ["1er","2e","3e"] if race_ui_fr else ["1ST","2ND","3RD"]
    for i in result_podium_cards.size():
        var tile := result_podium_cards[i]
        tile.visible = i < finishers.size()
        if not tile.visible:
            continue
        var entrant: Object = finishers[i]
        var self_result: bool = entrant == game.player
        var ink: Color = colors[i]
        var plate := _surface(Color("#152436").lerp(ink,0.20 if self_result else 0.06),
            ink if self_result else ink.darkened(0.52),8)
        plate.border_width_top = 3
        plate.content_margin_top = 9 if i == 0 else 4
        plate.content_margin_bottom = 8 if i == 0 else 5
        tile.add_theme_stylebox_override("panel",plate)
        result_podium_ranks[i].add_theme_color_override("font_color",ink)
        result_podium_ranks[i].text = result_format % [ranks[i],entrant.finish_time]
        result_podium_names[i].text = _race_words("YOU","TOI") if self_result else str(entrant.display_name).replace("\n"," ")

func _skin_result_ticket(tone: Color, mark: String) -> void:
    var surface := _surface(Color("#101e2b").lerp(tone,0.10),tone.darkened(0.35),13)
    surface.border_width_left = 4
    surface.content_margin_top = 7
    surface.content_margin_bottom = 7
    surface.content_margin_left = 10
    result_banner.add_theme_stylebox_override("panel",surface)
    var badge := _surface(Color("#111c28").lerp(tone,0.22),tone.darkened(0.17),9)
    badge.border_width_bottom = 4
    badge.content_margin_top = 0
    badge.content_margin_bottom = 0
    badge.content_margin_left = 0
    badge.content_margin_right = 0
    result_badge.add_theme_stylebox_override("panel",badge)
    result_medal.text = mark
    result_medal.add_theme_color_override("font_color",tone.lightened(0.22))
    result_header.add_theme_color_override("font_color",tone)
    var next := _surface(Color("#121e2c").lerp(tone,0.08),tone.darkened(0.50),12)
    next.border_width_top = 2
    next.content_margin_top = 6 if result_podium.visible else 9
    next.content_margin_bottom = next.content_margin_top
    result_rec_analysis.add_theme_stylebox_override("panel",next)
    result_next_title.add_theme_color_override("font_color",tone.lightened(0.14))

func _format_result_clock(seconds: float, digits: int) -> String:
    if not is_finite(seconds) or seconds < 0.0:
        return "—"
    var value := "%.3f" % seconds if digits == 3 else "%.2f" % seconds
    return value.replace(".",",")+" s" if race_ui_fr else value+"s"

func _localize_result_highlight(value: String) -> String:
    if not race_ui_fr:
        return value
    var names := {
        "NEW CIRCUIT UNLOCKED":"CIRCUIT DÉBLOQUÉ",
        "NEW MARBLE":"NOUVELLE BILLE",
        "LICENSE PROMOTION":"PROMOTION",
        "FIRST LAYOUT VICTORY":"PREMIÈRE VICTOIRE SUR CE TRACÉ",
        "FIRST LAYOUT PODIUM":"PREMIER PODIUM SUR CE TRACÉ",
        "PRECISION MEDAL":"MÉDAILLE DE PRÉCISION",
        "PERSONAL BEST":"RECORD PERSONNEL",
        "PERFECT BRIDGE  •  3/3 GATES":"PONT PARFAIT  •  3/3 PORTES",
        "PERFECT PRECISION  •  3/3":"PRÉCISION PARFAITE  •  3/3"}
    if names.has(value):
        return names[value]
    var fields := value.split("  •  ",true,1)
    if fields.size() == 2 and names.has(fields[0]):
        return str(names[fields[0]])+"  •  "+fields[1]
    return value

func _result_outcome_text(outcome: String) -> String:
    if race_ui_fr:
        return {"OFF TRACK":"HORS PISTE","TIME OUT":"TEMPS ÉCOULÉ","DNF":"NON CLASSÉ"}.get(outcome,outcome)
    return outcome

func _first_woodworks_retry_hint(outcome: String) -> String:
    if outcome == "OFF TRACK":
        return _race_words("Stay between the rails. Make small moves near an edge.",
            "Reste entre les rails. Près d’un bord, corrige doucement.")
    if not woodworks_steered:
        return _race_words("Move sideways to steer your marble towards a gap.",
            "Glisse de côté pour diriger ta bille vers une ouverture.")
    if not woodworks_boosted:
        return _race_words("Hold boost with your other thumb when the lane is open.",
            "Maintiens le turbo avec l’autre pouce quand la voie est libre.")
    return _race_words("Follow the mint chevrons. Save boost for an open lane.",
        "Suis les chevrons verts. Garde le turbo pour une voie libre.")

func _show_partial_attempt(show: bool, status: Dictionary) -> void:
    result_attempt.visible = show
    if not show:
        return
    var sectors: Array = status.get("sector_times",[])
    var total: int = game.CHECKPOINT_Z.size()
    var recorded := clampi(int(status.get("confirmed_checkpoints",sectors.size())),0,total)
    result_attempt_caption.text = _race_words("CHECKPOINTS RECORDED  ·  %d / %d",
        "PASSAGES ENREGISTRÉS  ·  %d / %d") % [recorded,total]
    var confirmed_time := float(status.get("last_confirmed_checkpoint_time",NAN))
    if recorded > 0 and is_finite(confirmed_time) and confirmed_time > 0.0:
        result_attempt_caption.text += "  ·  " + _race_words("LAST %s","DERNIER À %s") % (
            _format_result_clock(confirmed_time,2))
    result_attempt_progress.max_value = maxi(1,total)
    result_attempt_progress.step = 1.0
    result_attempt_progress.value = recorded

func _replay_loss_caption(milliseconds: int) -> String:
    var loss := "+%.2f" % (float(milliseconds)/1000.0)
    return _race_words("%ss vs your previous run","%s s sur ta course précédente") % (
        loss.replace(".",",") if race_ui_fr else loss)

func _replay_coaching_sector(status: Dictionary) -> int:
    if game.net.is_active() or not game.friend_challenge.is_empty() or game.practice_sector >= 0 or (
            not bool(status.get("finished",false))):
        return -1
    # In-session comparison only. The older ghost can use different
    # versions of the physics; keep it in the historical details.
    var guidance: Dictionary = status.get("replay_guidance",{})
    var sector := int(guidance.get("sector",0))
    return sector-1 if guidance.get("has_reference",false) == true and (
        sector >= 1 and sector <= 4 and int(guidance.get("loss_ms",0)) >= 20) else -1

func _practice_suggested_sector() -> void:
    if not result_practice_shortcut.is_visible_in_tree() or game.race_state != "RESULTS" or (
        int(game.last_result.get("save_error",OK)) != OK):
        return
    var sector := _replay_coaching_sector(game.last_result)
    var times: Array = game.last_result.get("sector_times",[])
    if sector >= 0 and times.size() == game.CHECKPOINT_Z.size()+1 and (
        is_finite(float(times[sector])) and float(times[sector]) > 0.0):
        game.retry_current_layout(sector)

func _result_standings(finishers: Array, photo: bool, local_classified: bool) -> String:
    if finishers.is_empty():
        return _race_words("No finishers yet","Aucune arrivée validée")
    var rows := PackedStringArray()
    var local_index := finishers.find(game.player) if local_classified else -1
    for i in mini(5,finishers.size()):
        rows.append(_result_standing_row(finishers[i],i,photo))
    if local_index >= 5:
        rows.append("")
        rows.append(_race_words("AROUND YOU","AUTOUR DE TOI"))
        for i in range(maxi(5,local_index-1),mini(local_index+2,finishers.size())):
            rows.append(_result_standing_row(finishers[i],i,photo))
    if local_index >= 0 and finishers.size() > 1:
        var nearby: int = 1 if local_index == 0 else local_index-1
        var signed_gap: float = finishers[local_index].finish_time-finishers[nearby].finish_time
        var gap := _format_result_clock(absf(signed_gap),3)
        if absf(signed_gap) > 0.0 and absf(signed_gap) < 0.001:
            gap = _race_words("<0.001s","<0,001 s")
        var label := _race_words("%s BEHIND P%d","%s DERRIÈRE P%d") if signed_gap > 0.0 else (
            _race_words("%s AHEAD OF P%d","%s DEVANT P%d"))
        rows.append("")
        rows.append(label % [gap,nearby+1] if signed_gap != 0.0 else (
            _race_words("SAME TIME AS P%d","MÊME TEMPS QUE P%d") % (nearby+1)))
    return "\n".join(rows)

func _result_standing_row(marble: RigidBody3D, index: int, photo: bool) -> String:
    var name := _race_words("YOU ★","TOI ★") if marble == game.player else str(marble.display_name)
    return "%02d  %s  %s" % [index+1,name,_format_result_clock(marble.finish_time,3 if photo else 2)]

func show_results(place: int, time: float, ranking: Array) -> void:
    if get_tree().paused:
        get_tree().paused = false
    _hide_all()
    results_layer.visible = true
    var summary = results_layer.find_child("Summary", true, false) as Label
    results_scroll.set_deferred("scroll_vertical", 0)
    var rival: RigidBody3D = game.race_moments.photo_finish_rival()
    var status: Dictionary = game.last_result
    var save_pending := int(status.get("save_error",OK)) != OK
    if save_pending:
        # Keep the actual time, position and splits. Keep career awards in
        # the underlying snapshot for retry, not in this presentation.
        status = status.duplicate()
        for key in ["record","unlocked","layout_first","layout_record","layout_first_win",
            "layout_first_podium","precision_new_record","league_promoted"]:
            status[key] = false
        status["sector_records"] = [false,false,false,false]
    var finished: bool = bool(status.get("finished",false))
    var duel: bool = not game.friend_challenge.is_empty()
    var legacy_duel: bool = duel and bool(status.get("duel_legacy",false))
    var practice_run: bool = game.practice_sector >= 0 and not duel and not game.net.is_active()
    var solo_incomplete: bool = not finished and not duel and not game.net.is_active()
    _show_partial_attempt(solo_incomplete,status)
    var photo: bool = finished and not duel and is_instance_valid(rival) and is_finite(time) and (
        is_finite(rival.finish_time) and rival.finish_time > 0.0)
    result_photo_finish.visible = photo
    if photo:
        var gap: float = rival.finish_time-time
        var name := str(rival.display_name)
        if gap == 0.0:
            result_photo_finish.text = _race_words("PHOTO FINISH  •  SAME TIME AS %s",
                "PHOTO-FINISH  •  MÊME TEMPS QUE %s") % name
        else:
            var margin := _race_words("<0.001s","<0,001 s")
            if absf(gap) >= 0.001:
                margin = "%.3fs" % absf(gap) if not race_ui_fr else ("%.3f" % absf(gap)).replace(".",",")+" s"
            var relation := _race_words("AHEAD OF","DEVANT") if gap > 0.0 else _race_words("BEHIND","DERRIÈRE")
            result_photo_finish.text = _race_words("PHOTO FINISH  •  %s %s %s",
                "PHOTO-FINISH  •  %s %s %s") % [margin,relation,name]
    var finishers: Array[RigidBody3D] = []
    for marble in ranking:
        if is_instance_valid(marble) and marble.finished and (
            is_finite(marble.finish_time) and marble.finish_time > 0.0):
            finishers.append(marble)
    var podium_finishers := finishers.slice(0,3)
    var leaders := _result_standings(finishers,photo,finished)
    _show_sector_results(status,finished and not duel and not game.net.is_active())
    var outcome: String = str(status.get("outcome", "FINISHED" if finished else "DNF"))
    var course := _race_words("LAYOUT %d / 3","TRACÉ %d / 3") % (game.built_variation + 1)
    var result_detail := _result_outcome_text(outcome)
    if finished:
        result_detail = _race_words("FINISHED","ARRIVÉE") if duel else "P%d / %d" % [place,game.MARBLE_COUNT]
    result_context.text = "%s  •  %s" % [result_detail,course]
    result_overview.add_theme_font_size_override("font_size",46 if finished else 36)
    result_overview.text = _format_result_clock(time,3 if photo else 2) if finished else (
        _race_words("ELAPSED %s","DURÉE %s") % _format_result_clock(time,2))
    var measurements: String = game.performance_budget.race_summary(game.selected_track == 2) if (
        game.show_fps) else ""
    performance_text = measurements
    performance_actions.visible = not measurements.is_empty()
    if performance_actions.visible:
        var profiles := PackedStringArray()
        for profile in range(3):
            if (int(game.performance_budget.quality_mask) & (1 << profile)) != 0:
                profiles.append(game.QUALITY_NAMES[profile])
        var sampled := " / ".join(profiles) if not profiles.is_empty() else "UNKNOWN"
        var view := get_viewport().get_texture().get_size()
        performance_text = "%s %s | RENDER %dx%d | %s | LAYOUT %d | %s | %s | %d MARBLES\n" % [
            OS.get_name(),OS.get_version(),int(view.x),int(view.y),game.track_title(),
            game.built_variation+1,game.selected_perk,"FINISHED" if finished else "DNF",game.racers.size()]
        performance_text += "MODE %s | RENDERED %s | CAP %s\n" % [
            game.QUALITY_NAMES[game.graphics_setting],sampled,
            "%d FPS" % game.android_frame_cap() if OS.has_feature("mobile") else "DESKTOP"]
        if OS.has_feature("android"):
            var handset := OS.get_model_name()
            var refresh := DisplayServer.screen_get_refresh_rate()
            performance_text += "PHONE %s | DISPLAY %s\n" % [
                handset if not handset.is_empty() else "UNKNOWN",
                "%.1f Hz" % refresh if refresh > 0.0 else "UNKNOWN"]
        performance_text += "BUILD %s | CAMERA %s\n" % [
            game.performance_budget.build_revision(),game.performance_budget.camera_context()]
        if not game.net.is_active() and is_instance_valid(game.player) and (
            is_instance_valid(game.shortcut_route)):
            var crossed_entry: bool = game.shortcut_route.entered.has(game.player.racer_id)
            performance_text += game.performance_budget.bridge_route_summary(crossed_entry)+"\n"
        performance_text += measurements
        performance_text += "\n>33.3 ms: nominal 30 FPS budget; cap jitter can affect it. >50 ms: longer frame stalls."
        copy_performance.text = _race_words("COPY FPS REPORT","COPIER RAPPORT FPS")
        copy_performance.disabled = false
        compare_performance.visible = not game.net.is_active()
        compare_performance.text = _race_words("TEST BALANCED","TESTER ÉQUILIBRÉ") if (
            game.graphics_setting == 0) else _race_words("TEST ECONOMY","TESTER ÉCONOMIE")
    # The diagnostic footer already uses the spare vertical room.
    _show_result_podium(podium_finishers,finished and not duel and not practice_run and not game.net.is_active()
        and not performance_actions.visible,photo)
    var award := _race_words("DNF","NON CLASSÉ")
    if finished:
        award = _race_words("VICTORY","VICTOIRE") if place == 1 else (
            "PODIUM" if place <= 3 else _race_words("FINISHED","ARRIVÉE"))
        if not game.net.is_active() and not duel and not practice_run and not save_pending:
            award += " / "+(_race_words("3 STARS","3 ÉTOILES") if place <= 3 else (
                _race_words("2 STARS","2 ÉTOILES") if place <= 10 else _race_words("1 STAR","1 ÉTOILE")))
    var result_tint := Color("#efadab") if not finished else Color("#a6d9eb")
    var ribbon := _race_words("DNF","NC") if not finished else ("P%d" % place if place > 0 else "FIN")
    if finished and place >= 1 and place <= 3:
        result_tint = [Color("#ffcf76"),Color("#bed4ea"),Color("#e6a98a")][place-1]
        ribbon = (["1er","2e","3e"] if race_ui_fr else ["1ST","2ND","3RD"])[place-1]
    if duel:
        result_tint = Color("#d6b7fa")
        ribbon = "—" if legacy_duel else "VS"
    _skin_result_ticket(result_tint,ribbon)
    var saved_new_ghost: bool = finished and not duel and not game.net.is_active() and (
        bool(status.get("ghost_record",false)) and _archived_ghost_time() > 0.0)
    var new_ghost_text := _race_words("LAYOUT GHOST SAVED","FANTÔME DU TRACÉ SAUVÉ")
    var highlight := "" if practice_run else earned_result_highlight(status,game.net.is_active(),place)
    result_highlight.text = new_ghost_text if saved_new_ghost and highlight == "PERSONAL BEST" and (
        not bool(status.get("layout_record",false))) else _localize_result_highlight(highlight)
    result_highlight_panel.visible = not save_pending and not highlight.is_empty()
    if result_highlight_panel.visible:
        var highlight_style := _surface(Color("#24302f"),result_tint.darkened(0.25),9)
        highlight_style.content_margin_top = 1
        highlight_style.content_margin_bottom = 1
        highlight_style.content_margin_left = 7
        highlight_style.content_margin_right = 7
        result_highlight_panel.add_theme_stylebox_override("panel",highlight_style)
        var ink := result_highlight.get_theme_font("font")
        var label_size := result_highlight.get_theme_font_size("font_size")
        var width := ink.get_string_size(result_highlight.text,HORIZONTAL_ALIGNMENT_LEFT,-1,label_size).x
        result_highlight_panel.custom_minimum_size.x = minf(ceilf(width)+18.0,310.0)
        result_highlight.add_theme_color_override("font_color",Color("#f6e8b6"))
    if is_instance_valid(result_header):
        result_header.text = "%s  •  %s" % [game.track_title(),award]
        result_header.add_theme_color_override("font_color",result_tint)
        result_overview.add_theme_color_override("font_color",TEXT if finished else TIME_LOSS)
        if not save_pending and not practice_run:
            _present_result_showcase(place,time,podium_finishers,status,result_tint,duel)
        # Animate only presentation, never the buttons, layout, or timer.
        # Economy retains an immediate, fully readable results screen.
        if game.graphics_quality > 0 and not reduced_motion:
            result_header.modulate = Color(1.0,1.0,1.0,0.65)
            result_reveal = create_tween().set_parallel(true)
            result_reveal.tween_property(result_header,"modulate",Color.WHITE,0.28)
            if result_trophy_well.visible:
                result_trophy_art.modulate = Color(1.0,1.0,1.0,0.40)
                result_poster_caption.modulate = Color(1.0,1.0,1.0,0.72)
                result_reveal.tween_property(result_trophy_art,"modulate",Color.WHITE,0.32)
                result_reveal.tween_property(result_poster_caption,"modulate",Color.WHITE,0.25)
            if result_highlight_panel.visible:
                result_highlight_panel.modulate = Color(1.0,1.0,1.0,0.55)
                result_reveal.tween_property(result_highlight_panel,"modulate",Color.WHITE,0.42)
    var record_text := "NEW BEST FINISH!" if bool(status.get("record",false)) else (
        (new_ghost_text if saved_new_ghost else "NEW GHOST RECORD!") if bool(status.get("ghost_record",false)) else "")
    var unlock_text := "NEXT CIRCUIT UNLOCKED!" if bool(status.get("unlocked",false)) else ""
    var earned_stars: int = int(status.get("stars",0))
    var clean_passes: int = clampi(int(status.get("clean_passes",0)),0,3)
    var apex_passes: int = clampi(int(status.get("apex_passes",0)),0,4)
    var bridge_gates: int = clampi(int(status.get("bridge_gates",0)),0,3)
    var perfect_bridge: bool = bool(status.get("perfect_bridge",false))
    var landings: int = maxi(0,int(status.get("airtime_landings",0)))
    var best_air: float = maxf(0.0,float(status.get("airtime_best",0.0)))
    var stars_text := "CAREER STARS: %d / 3" % earned_stars
    var overtakes: int = maxi(0,int(status.get("overtakes",0)))
    var precision_gates: int = clampi(int(status.get("precision_passes",0)),0,3)
    var precision_text: String = "PRECISION  %d/3  •  BEST %s" % [
        precision_gates,str(status.get("precision_medal",
            game.career.precision_medal(game.selected_track)))]
    if bool(status.get("precision_new_record",false)):
        precision_text += "  •  NEW MEDAL!"
    var mastery_text := "MASTERY  %d/3  •  TOTAL %d/9" % [
        int(status.get("mastery_track",game.career.track_mastery_count(game.selected_track))),
        int(status.get("mastery_total",game.career.mastery_count()))]
    var new_goals: Array = status.get("mastery_new",[])
    if not new_goals.is_empty():
        mastery_text += "\nNEW STAMPS: " + ", ".join(PackedStringArray(new_goals))
    var unlocked_styles: Array = status.get("mastery_styles",[])
    if not unlocked_styles.is_empty():
        mastery_text += "\nNEW MARBLE: " + ", ".join(PackedStringArray(unlocked_styles))
    var league_text := "LEAGUE  %s  +%d REP" % [
        str(status.get("league_tier",game.career.league_name())),
        int(status.get("league_earned",0))]
    if bool(status.get("league_promoted",false)):
        league_text += "  •  LICENSE PROMOTED!"
    var checkpoint_text := ""
    var ghost_deltas: Array = status.get("ghost_deltas",[])
    if finished and not game.net.is_active() and ghost_deltas.size() == 4 and (
        is_finite(float(ghost_deltas[0])) and is_finite(float(ghost_deltas[1]))
        and is_finite(float(ghost_deltas[2]))):
        checkpoint_text = "\nGAP AT CHECKPOINTS  •  S1 %s  •  S2 %s  •  S3 %s" % [
            _gap_time(float(ghost_deltas[0])),_gap_time(float(ghost_deltas[1])),
            _gap_time(float(ghost_deltas[2]))]
    if summary:
        summary.text = _race_words("TOP 5","5 PREMIÈRES ARRIVÉES")+"\n%s\n\nCLEAN PASSES  %d / 3  •  OVERTAKES %d\nBANKED APEXES  %d / 4\nBRIDGE GATES  %d / 3%s\nREAL LANDINGS  %d  •  BEST AIR %.2fs\n%s\n%s\n%s\n%s%s\nBEST  #%s" % [
            leaders,clean_passes,overtakes,apex_passes,bridge_gates,
            "  •  PERFECT!" if perfect_bridge else "",landings,best_air,
            precision_text,league_text,mastery_text,stars_text,checkpoint_text,
            str(game.career.track_best[game.selected_track]) if game.career.track_best[game.selected_track] > 0 else "—"]
    var online: bool = game.net.is_active()
    if not online and finished and is_instance_valid(summary):
        var layout_best: float = float(status.get("layout_best",0.0))
        var previous: float = float(status.get("layout_previous",0.0))
        if layout_best > 0.0:
            var layout_text := "LAYOUT PB  %.2fs" % layout_best
            if bool(status.get("layout_first",false)):
                layout_text += "  •  FIRST CLEAR"
            elif previous > 0.0:
                layout_text += "  •  %s VS PREVIOUS PB" % _gap_time(time-previous)
            if bool(status.get("layout_record",false)) and not bool(status.get("layout_first",false)):
                layout_text += "  •  NEW RECORD"
            # Records are the first visible information, not buried
            # underneath the ranking and lifetime career counters.
            if bool(status.get("layout_first_win",false)):
                layout_text += "  •  FIRST WIN!"
            elif bool(status.get("layout_first_podium",false)):
                layout_text += "  •  FIRST PODIUM!"
            summary.text = "%s\nLAYOUTS %d/9  ·  PODIUMS %d/9  ·  WINS %d/9\nNEXT GOAL: %s\n\n%s" % [
                layout_text,game.career.layouts_completed(),
                game.career.layout_achievement_count(3),game.career.layout_achievement_count(1),
                str(status.get("layout_goal","BEAT YOUR PERSONAL BEST")),summary.text]
    if not online and is_instance_valid(summary):
        var highlights: Array[String] = []
        if not unlock_text.is_empty():
            highlights.append(unlock_text)
        if bool(status.get("league_promoted",false)):
            highlights.append("LEAGUE PROMOTED!")
        if not record_text.is_empty():
            highlights.append(record_text)
        if not highlights.is_empty():
            summary.text = "\n".join(PackedStringArray(highlights))+"\n\n"+summary.text
    var first_woodworks_try: bool = not online and not duel and game.selected_track == 0 and (
        game.career.finishes == 0)
    if first_woodworks_try and not finished and is_instance_valid(summary):
        var recovery := _first_woodworks_retry_hint(outcome)
        summary.text = _race_words("NEXT TRY\n","PROCHAIN ESSAI\n")+recovery+"\n\n"+summary.text
    if online:
        # Solo challenge counters are not available on a display-only
        # multiplayer client: never show a false zero instead of the
        # server-authoritative remote clean-pass count.
        summary.text = _race_words("TOP FINISHERS\n%s","PREMIÈRES ARRIVÉES\n%s") % leaders
    duel_share_button.visible = not online and finished and not legacy_duel and (not duel or (
        bool(status.get("duel_valid_time",finished)))) and not game.friend_challenge_code().is_empty()
    var beat_duel_target: bool = duel and bool(status.get("duel_valid_time",false)) and (
        int(status.get("duel_time_ms",0)) > 0 and int(status.get("duel_time_ms",0)) < (
            int(status.get("duel_target_ms",0))))
    duel_share_button.text = _race_words("CHALLENGE A FRIEND","DÉFIER UN AMI")
    if duel:
        duel_share_button.text = _race_words("OFFER A REMATCH","PROPOSER UNE REVANCHE") if beat_duel_target else (
            _race_words("SHARE YOUR TIME","PARTAGER TON TEMPS"))
    if legacy_duel:
        replay_button_ref.text = _race_words("PRACTICE AGAIN","REFAIRE L’ENTRAÎNEMENT")
    else:
        replay_button_ref.text = _race_words("RETRY DUEL","REJOUER LE DUEL") if duel else (
            _race_words("RETRY SAME LAYOUT","REJOUER CE TRACÉ"))
    if practice_run:
        replay_button_ref.text = _race_words("RETRY PRACTICE","REFAIRE L’EXERCICE")
    next_layout_button.text = _race_words("BACK TO CAREER","RETOUR EN CARRIÈRE") if practice_run else (
        _race_words("NEXT LAYOUT","TRACÉ SUIVANT"))
    next_layout_button.visible = practice_run or (not duel and not solo_incomplete)
    var focus_title: String = game.career.layout_goal(game.selected_track,game.built_variation)
    var focus_hint := "Retry this layout or take on the next one."
    var target_sector := _replay_coaching_sector(status)
    var map_text := _race_words("VIEW SECTOR MAP","CARTE DES SECTEURS")
    if finished and not online and not duel and game.practice_sector < 0:
        var replay_guidance: Dictionary = status.get("replay_guidance",{})
        if target_sector >= 0:
            var number := target_sector+1
            focus_title = _race_words("PRACTICE SECTOR %d","TRAVAILLE LE SECTEUR %d") % number
            focus_hint = _replay_loss_caption(int(replay_guidance["loss_ms"]))
            map_text = _race_words("MAP: SECTOR %d","CARTE : SECTEUR %d") % number
        elif replay_guidance.get("has_reference",false) == true:
            focus_title = _race_words("TRY ANOTHER RUN","TENTE UN NOUVEL ESSAI")
            focus_hint = _race_words("Race the same layout again.", "Rejoue le même tracé.")
        else:
            focus_title = _race_words("SET A COMPARISON","ÉTABLIS UNE COMPARAISON")
            focus_hint = _race_words("Race this layout again to compare.","Rejoue ce tracé pour comparer.")
    if finished and sector_results.visible:
        var practice: Dictionary = status.get("practice_comparison",{})
        var hotspot: Dictionary = practice.get("worst_passage",{})
        if not practice.is_empty() and hotspot.is_empty():
            focus_title = "SECTOR %d PRACTICE" % (int(practice["sector"])+1)
            focus_hint = passage_retry_comparison.text if passage_retry_comparison.visible else sector_retry_comparison.text
        if not hotspot.is_empty():
            focus_title = "PRACTICE PASSAGE %d" % int(hotspot["number"])
            focus_hint = "Sector %d  ·  %s lost on this passage" % [
                int(practice["sector"])+1,_gap_time(float(hotspot["loss"]))]
    if not finished:
        focus_title = "FINISH THIS LAYOUT"
        focus_hint = "Stay between the rails. Make small moves near an edge." if outcome == "OFF TRACK" else (
            "Follow the track markers. Boost when the lane ahead is clear.")
    if solo_incomplete:
        focus_title = _race_words("NEXT ATTEMPT","PROCHAIN ESSAI")
        if first_woodworks_try:
            focus_hint = _first_woodworks_retry_hint(outcome)
        elif outcome == "OFF TRACK":
            focus_hint = _race_words("Stay between the rails. Make small moves near an edge.",
                "Reste entre les rails. Près d’un bord, corrige doucement.")
        else:
            focus_hint = _race_words("Follow the track markers. Boost when the lane is clear.",
                "Suis les repères au sol. Utilise le turbo quand la voie est libre.")
    elif not online and not duel and finished and game.selected_track == 0 and (
            game.career.finishes == 1 and bool(status.get("layout_first",false)) and game.practice_sector < 0
            and target_sector < 0):
        focus_title = _race_words("FIRST FINISH","PREMIÈRE ARRIVÉE")
        focus_hint = _race_words("Race the same layout again to improve your first time.",
            "Rejoue le même tracé pour améliorer ton premier temps.")
    if finished and not online and not duel and not practice_run and not save_pending:
        var qualification: Dictionary = game.career.next_qualification()
        if int(qualification.get("source",-1)) == game.selected_track:
            var goal := _qualification_goal(qualification)
            var remaining := _qualification_gap(qualification)
            if is_instance_valid(summary):
                summary.text = "%s\n%s\n\n%s" % [goal,remaining,summary.text]
            # Do not displace a specific, measured sector suggestion or
            # the first finish itself. The details retain the career target.
            if target_sector < 0:
                if game.career.finishes == 1 and bool(status.get("layout_first",false)):
                    focus_hint = _race_words("Replay this layout. A top %d unlocks %s.",
                        "Rejoue ce tracé. Un top %d débloque %s.") % [
                        int(qualification["target"]),QUALIFICATION_TRACK_LABELS[int(qualification["destination"])]]
                else:
                    focus_title = goal
                    focus_hint = remaining if not remaining.is_empty() else (
                        _race_words("Replay this layout to qualify.","Rejoue ce tracé pour te qualifier."))
    if legacy_duel:
        var elapsed_ms: int = status.get("duel_time_ms",0)
        result_header.text = _race_words("PRACTICE  •  MR1","ENTRAÎNEMENT  •  MR1")
        result_overview.text = _format_result_clock(float(elapsed_ms)/1000.0,3) if (
            finished and elapsed_ms > 0) else "—"
        result_context.text = _race_words("NOT COMPARED","NON COMPARÉ") + "  •  " + course
        focus_title = _race_words("NO DUEL RESULT","PAS DE RÉSULTAT DE DUEL")
        focus_hint = _race_words("Older code. No comparison or record.",
            "Ancien code. Ni comparaison ni record.")
        summary.text = _race_words("PRACTICE ONLY\nYour career and duel records are unchanged.",
            "ENTRAÎNEMENT SEUL\nTa carrière et tes records de duel restent inchangés.")
        result_photo_finish.hide()
        result_highlight_panel.hide()
        sector_results.hide()
    elif duel:
        var target_ms: int = status.get("duel_target_ms",0)
        var elapsed_ms: int = status.get("duel_time_ms",0)
        var valid_time := finished and bool(status.get("duel_valid_time",finished)) and (
            elapsed_ms > 0 and target_ms > 0)
        var verdict := _race_words("DID NOT FINISH","ABANDON")
        if valid_time:
            verdict = _race_words("TIME BEATEN","TEMPS BATTU") if elapsed_ms < target_ms else (
                _race_words("TIED","ÉGALITÉ") if elapsed_ms == target_ms else (
                    _race_words("TARGET HELD","TEMPS NON BATTU")))
        elif finished:
            verdict = _race_words("CHECKPOINT MISSED","POINT DE PASSAGE MANQUÉ")
        result_header.text = "DUEL  •  "+verdict
        result_overview.text = _format_result_clock(float(elapsed_ms)/1000.0,3) if valid_time else "—"
        result_overview.add_theme_font_size_override("font_size",46 if valid_time else 36)
        result_context.text = "%s  •  %s" % [
            _race_words("VERIFIED TIME","CHRONO VALIDÉ") if valid_time else (
                _race_words("NO VALID TIME","PAS DE CHRONO VALIDÉ")),course]
        var duel_store_failed := bool(status.get("duel_store_failed",false))
        if duel_store_failed:
            result_context.text = _race_words("NOT SAVED LOCALLY","NON ENREGISTRÉ EN LOCAL") + "  •  " + course
        if valid_time and elapsed_ms < target_ms:
            _skin_result_ticket(Color("#a2e8cc"),"VS")
        focus_title = _race_words("TARGET  %.3fs","OBJECTIF  %.3f s") % (float(target_ms)/1000.0)
        focus_hint = _race_words("Retry the same layout. Your career stays unchanged.",
            "Rejoue le même tracé. Ta carrière ne change pas.")
        if valid_time:
            focus_hint = _race_words("%+.3fs vs target","%+.3f s sur l’objectif") % [
                float(elapsed_ms-target_ms)/1000.0]
        elif finished:
            focus_hint = _race_words("Cross all three checkpoints in order for a valid time.",
                "Passe les trois points de passage dans l’ordre pour valider ton temps.")
        var rows := PackedStringArray()
        var splits: PackedInt32Array = status.get("duel_splits",PackedInt32Array())
        var targets: PackedInt32Array = game.friend_challenge["targets"]
        if valid_time:
            for i in mini(splits.size(),3):
                rows.append(_race_words("CHECKPOINT %d  %+.3fs","PASSAGE %d  %+.3f s") % [
                    i+1,float(splits[i]-targets[i])/1000.0])
            rows.append(_race_words("FINISH  %+.3fs","ARRIVÉE  %+.3f s") % (float(elapsed_ms-target_ms)/1000.0))
            var best_ms := int(status.get("duel_best_ms",0))
            var before_ms := int(status.get("duel_best_before_ms",0))
            if best_ms > 0:
                rows.append(_race_words("YOUR BEST  %.3fs%s","TON RECORD  %.3f s%s") % [float(best_ms)/1000.0,
                    _race_words("  •  %+.3fs VS PREVIOUS","  •  %+.3f s VS PRÉCÉDENT") % (float(elapsed_ms-before_ms)/1000.0) if before_ms > 0 else ""])
            # Offer one actionable sector, based on segment time rather than
            # cumulative deficit; a slow early split otherwise dominates the rest.
            if splits.size() == 3:
                var actual := splits.duplicate()
                actual.append(elapsed_ms)
                var costliest := -1
                var worst_loss := 0
                var before_delta := 0
                for i in actual.size():
                    var delta := actual[i]-targets[i]
                    if delta-before_delta > worst_loss:
                        costliest = i
                        worst_loss = delta-before_delta
                    before_delta = delta
                if costliest >= 0:
                    focus_hint += _race_words("\nBest chance to gain time: sector %d (+%.3fs).",
                        "\nTemps à gagner : secteur %d (+%.3f s).") % [
                        costliest+1,float(worst_loss)/1000.0]
                    rows.append(_race_words("GAIN TIME IN SECTOR %d  •  %+.3fs",
                        "TEMPS À GAGNER AU SECTEUR %d  •  %+.3f s") % [costliest+1,float(worst_loss)/1000.0])
        if duel_store_failed:
            rows.append(_race_words("The duel record could not be saved.",
                "Le résultat du duel n’a pas pu être enregistré."))
        summary.text = _race_words("TARGET  %.3fs\n%s\nCareer unchanged.",
            "OBJECTIF  %.3f s\n%s\nCarrière inchangée.") % [float(target_ms)/1000.0,"\n".join(rows)]
        result_photo_finish.hide()
        result_highlight_panel.hide()
        sector_results.hide()
    if practice_run:
        result_header.text = _race_words("PRACTICE  •  SECTOR %d","ENTRAÎNEMENT  •  SECTEUR %d") % (
            game.practice_sector+1)
        if not finished:
            focus_title = _race_words("TRY THE SECTOR AGAIN","RÉESSAIE LE SECTEUR")
        summary.text = _race_words("PRACTICE  •  CAREER UNCHANGED\n%s",
            "ENTRAÎNEMENT  •  CARRIÈRE INCHANGÉE\n%s") % leaders
    if save_pending:
        focus_title = _race_words("CAREER NOT SAVED","CARRIÈRE NON ENREGISTRÉE")
        focus_hint = _race_words("Retry before closing the game.","Réessaie avant de fermer le jeu.")
        map_text = _race_words("RETRY SAVE","RÉESSAYER LA SAUVEGARDE")
        summary.text = _race_words("CAREER NOT SAVED\nRace ranking\n%s",
            "CARRIÈRE NON ENREGISTRÉE\nClassement de la course\n%s") % leaders
        result_podium.hide()
    result_next_title.text = focus_title
    result_next_hint.text = focus_hint
    result_map_shortcut.text = map_text
    var practice_times: Array = status.get("sector_times",[])
    result_practice_shortcut.visible = not save_pending and target_sector >= 0 and (
        practice_times.size() == game.CHECKPOINT_Z.size()+1 and sector_results.visible and (
            is_finite(float(practice_times[target_sector])) and float(practice_times[target_sector]) > 0.0))
    if result_practice_shortcut.visible:
        result_practice_shortcut.text = _race_words("PRACTISE SECTOR %d","TRAVAILLER SECTEUR %d") % (
            target_sector+1)
    # A legitimate photo finish still merits a direct route to its split
    # map, but without a compatible comparison it must not suggest a sector.
    result_map_shortcut.visible = save_pending or (
        not online and not duel and sector_results.visible and sector_result_hint.visible and (
            target_sector >= 0 or game.practice_sector >= 0 or result_photo_finish.visible))
    result_focus_actions.visible = result_practice_shortcut.visible or result_map_shortcut.visible
    result_details_button.visible = not online
    _set_result_details(online)
    replay_button_ref.get_parent().visible = not online
    next_course_button.visible = not save_pending and not online and not duel and not practice_run and finished and (
        game.selected_track < 2 and game.career.is_unlocked(game.selected_track+1))
    if next_course_button.visible:
        next_course_button.text = _race_words("RACE %s  →","COURIR SUR %s  →") % (
            QUALIFICATION_TRACK_LABELS[game.selected_track+1].to_upper())
    results_exit_button.text = _race_words("LEAVE ROOM","QUITTER LE SALON") if online else (
        _race_words("MAIN MENU","MENU PRINCIPAL"))
    update_online_rematch()
