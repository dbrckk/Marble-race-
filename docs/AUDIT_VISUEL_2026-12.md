# Audit visuel — décembre 2026 (base 1.188.0-rc / versionCode 202)

## État constaté (mesuré dans le dépôt)

| Axe | État actuel | Fichier(s) |
|---|---|---|
| Filtrage des textures | `filter_linear_mipmap` dans les shaders custom ; pas d'anisotropie ; `use_nearest_mipmap_filter=false` seulement | `shaders/*.gdshader`, `project.godot` `[rendering]` |
| Anti-aliasing | FXAA-lite 5 taps dans une passe écran ; MSAA 2× en Ultra uniquement | `shaders/screen_post.gdshader`, `scripts/game.gd:633` |
| Propreté des dégradés | Pas de dithering → banding possible dans brume/vignette 8 bits ; pas de sharpen | `shaders/screen_post.gdshader` |
| Bloom / halation | Absent de la passe custom (le `Environment.glow_enabled` dépend du renderer) | `shaders/screen_post.gdshader`, `scripts/game.gd:552` |
| Matière PBR | 3 sets (wood 1024, ice 1024, alloy 512) : albedo+rough en alpha, normale ; **pas d'AO, pas de canal métal, pas de rupture macro** ; projection planaire `local_pos.xz` → étirement sur faces verticales et répétition | `shaders/wood.gdshader`, `assets/textures/pbr/`, `tools/build_pbr_pack.py` |
| Reflets | Marbres/verre/laques sans texture d'environnement : spéculaire ponctuel seulement | `shaders/marble.gdshader`, `shaders/premium_marble_glass.gdshader`, `shaders/lacquer.gdshader` |
| Ambiance | Fond plat `BG_COLOR`; une key light + fill ; pas de motif solaire (cookie) ; ombre dure/fade non réglée par palier | `scripts/game.gd:349-398`, `scripts/game.gd:517-537` |
| Palette / cadrage | Hero spotlight, brouillard et étalonnage par biome déjà en place | `SCREEN_GRADES`, `tests/screen_post.gd` |

## Les 5 axes de la refonte et critères de succès

1. **Propreté du signal** (V1) : anisotropie 8× + MSAA 4× Ultra + CAS-lite + dither ordonné → aucun banding visible dans brume/vignette ; pas de halo de sharpen ; planches nettes en vue rasante.
2. **Look film** (V2) : bloom/halation doux 8 taps dans la même passe → halo local sur émissifs sans voile laiteux ; HUD net (passe sous le HUD).
3. **Matière** (V3) : ORM (AO/rough/metal) + macro-rupture 512 tuilable + PBR triplanar → plus d'étirement sur faces verticales, moins de répétition, creux crédibles, métal Forge lisible en qualité > Economy.
4. **Reflets studio** (V4) : équirect généré 1024×512 + Fresnel/rugosité dans marbre/verre/laque → reflets softbox propres, pas de blancs brûlés ; Economy = 0.
5. **Ambiance** (V5) : sky shader par biome et `shadow_blur` par palier → fond plus profond, ombres plus douces. Les sun cookies ont été testés puis retirés (GL Compatibility ignore `light_projector`, aucun motif visible en capture).

## Baseline

Captures avant refonte : `/opt/data/caps_visual_before` (hors dépôt, 3 biomes + menu, `tools/capture_showcase.gd`).
Référence de vocabulaire : `docs/GLOSSAIRE_GRAPHISME.md`.
