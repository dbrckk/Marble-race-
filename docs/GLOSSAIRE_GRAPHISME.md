# Glossaire graphique — Marble Race: Lost Tracks

Référence de vocabulaire pour l'équipe art/rendu. Voir aussi `docs/PROMPT_DIRECTEUR_AAA_ANDROID.md` et `docs/AUDIT_VISUEL_2026-12.md`.

### 4.1 Pipeline, couleur et affichage

| Terme (FR / EN) | Définition simple | Usage dans Marble Race |
|---|---|---|
| Tampon de trame / Backbuffer | Image complète rendue à l'écran, réutilisable en entrée d'une passe plein écran | `screen_post.gdshader` lit `hint_screen_texture` |
| Espace linéaire / Linear space | Calculs de lumière faits sans courbe gamma ; les couleurs sRGB y sont converties | `hint source_color` sur albédo/teintes ; les textures de données (normale, ORM) restent linéaires |
| sRGB | Courbe d'encodage standard des couleurs affichées | `vertex_color_is_srgb`, albedos PNG |
| Tone mapping (mappage tonal) | Compression des valeurs HDR vers 0–1 de façon filmique | `Environment` TONE_MAPPER_FILMIC + S-curve post |
| Courbe filmique / S-curve | Contraste en S : noirs denses, hautes lumières roulées | `screen_post.gdshader` lignes 70–72 |
| Étalonnage / Color grading | Retouche créative par plage (teinte, contraste, saturation, split-tone) | `SCREEN_GRADES` par biome |
| Split-toning | Teinte séparée des ombres et des hautes lumières | `shadow_tone` + `tint` |
| LUT (Look-Up Table) | Table de correspondance couleur 3D pour un grade précis | Optionnel, non retenu (grade analytique conservé) |
| Exposition | Multiplicateur global de luminance | `exposure` par biome |
| Bloom | Halo lumineux autour des zones très claires | Lot V2 |
| Halation | Halo chaud/rougeâtre de diffusion, typique pellicule | Teinte du bloom V2 |
| Crênelage / Aliasing | Escaliers sur les bords et scintillement des détails fins | Cible des lots V1 |
| Scintillement / Shimmering | Aliasing temporel des textures fines en mouvement | Aniso + mipmaps + fade de relief |
| Moiré | Motif d'interférence entre grille fine et pixels | Évité par mipmaps/aniso |
| Bandes (banding) | Paliers visibles dans un dégradé 8 bits | Dither ordonné V1 |
| Écrêtage / Clipping | Valeurs saturées à 1.0 (blanc brûlé) ou 0 | Limiteurs soft-clip + mastering |
| Vignette | Assombrissement radial des bords | Passe existante, renforcée au boost |

### 4.2 Anti-aliasing, netteté, textures

| Terme (FR / EN) | Définition simple | Usage dans Marble Race |
|---|---|---|
| MSAA (antialiasing multi-échantillons) | Plusieurs échantillons par pixel sur la géométrie | Ultra : 2× → 4× (V1) |
| FXAA (antialiasing plein écran) | Détecte les arêtes par luminance et lisse en espace écran | FXAA-lite existant, amélioré V1 |
| SSAA (super-échantillonnage) | Rendre plus grand puis réduire | Réservé aux captures, pas au jeu mobile |
| TAA (temporel) | Réutilisation des frames précédentes | Non supporté/adapté ici |
| CAS (Contrast Adaptive Sharpening) | Netteté adaptative qui accentue les arêtes sans bruit | `sharpen` dans `screen_post` (V1) |
| Sharpen / Unsharp mask | Renforcement des hautes fréquences (centre − flou) | CAS-lite V1, seuils doux |
| Dithering ordonné (Bayer 4×4) | Bruit déterministe ±1 LSB avant sortie | Supprime le banding V1 |
| Mipmap | Suite de versions réduites d'une texture, choisie par distance | Mipmaps sur tous les PNG PBR |
| Filtrage anisotrope | Filtrage suivant l'angle de la surface : conserve la netteté en vue rasante | Hint `filter_linear_mipmap_anisotropic` + projet 8× (V1) |
| Niveau d'anisotropie | 1×, 2×, 4×, 8×, 16× | `anisotropic_filtering_level=3` (8×) |
| Filtrage bilinéaire / trilinéaire | Interpolation entre texels / entre mips | Base des samplers |
| Résolution de texture (1K, 2K…) | 1024², 2048² pixels | 1024 wood/ice, 512 alloy + macro 512 |
| Tuilage / Tiling | Répétition d'une texture | Scalé en mètres dans le shader |
| Rupture macro / Macro breakup | Variation à grande échelle qui casse la répétition du tuilage | `macro_breakup.png` V3 |
| Micro-détail | Détail fin ajouté sans géométrie | `wood.gdshader` normal/roughness |
| Canal / Channel packing | Ranger plusieurs données dans R,G,B,A d'une image | ORM = R AO, G rugosité, B métal |
| ORM | Occlusion–Roughness–Metallic packé | Standard V3 |
| Albedo / Albédo | Couleur diffuse de base sans éclairage | `*_albedo*.png` (sRGB) |
| Normal map | Encode une normale locale (RGB = XYZ×0.5+0.5) pour simuler du relief | `*_normal.png`, convention OpenGL (+Y) |
| Espace tangent | Repère (tangente, bitangente, normale) d'un triangle pour appliquer la normal map | `NORMAL_MAP` de Godot |
| Triplanar mapping | Échantillonne la texture sur 3 plans (XY, XZ, ZY) pondérés par la normale | Supprime l'étirement sur faces verticales (V3) |
| Whiteout blending | Fusion des normales triplanaires par les poids de projection | Variante documentée ; notre lot V3 garde la normale sur l'axe dominant pour rester robuste |
| UV | Coordonnées de texture 2D | Évité pour le triplanar |
| Height / Bump / Displacement | Relief (pseudo) encodé ; displacement déplace vraiment les sommets | Non retenu (coût) |
| Parallax mapping | Décalage d'UV simulé par une height map | Non retenu mobile |
| AO (occlusion ambiante) | Assombrissement des creux où la lumière ambiante n'entre pas | Canal R de l'ORM, `AO` du shader |
| Cavity map | AO très locale des micro-creux | Approximation dans `build_pbr_orm.py` |
| Roughness (rugosité) | 0 = miroir, 1 = mat | Canal G de l'ORM |
| Metalness / Metallic | 0 = diélectrique, 1 = métal (albedo = réflectance) | Canal B de l'ORM |
| Clearcoat | Couche vernis par-dessus la BRDF | Laque/glace dans `wood.gdshader`, `lacquer` |
| Fresnel (Schlick) | Réflexion plus forte aux angles rasants | Reflets studio V4 |
| BRDF / GGX | Modèle de réponse lumière/matière | `diffuse_burley, specular_schlick_ggx` |
| Spéculaire / Highlight | Reflet direct de la lumière | `SPECULAR`, lumières |
| Spécular AA (normal filtering) | Réduire l'aliasing des hautes lumières via rugosité/écart-type de normale | Feuille de route (si scintillement constaté) |
| IBL / Environment map | Image d'environnement servant au reflet spéculaire diffus | `studio_env.png` V4 |
| HDRI / Equirectangulaire | Panorama 360°×180° (u=azimut, v=élévation) | `studio_env.png` 1024×512 |
| Matcap | Petite sphère pré-éclairée comme pseudo-reflet | Alternative non retenue (moins cohérente en mouvement) |
| Compression ETC2 / ASTC | Formats compressés GPU pour mobile | `textures/vram_compression/import_etc2_astc=true` |
| VRAM | Mémoire texture GPU | Budgets : ORM+macro < ~4 Mo compressés |
| Baked / Cuit | Pré-calculé hors temps réel (AO, normales, lumières) | Outils Blender/baques existants |
| Procédural | Généré par formule/bruit, sans photo | Textures macro, micro laque, cookies, sky |

### 4.3 Éclairage, ombres, caméra

| Terme (FR / EN) | Définition simple | Usage dans Marble Race |
|---|---|---|
| Key / Fill / Rim light | Lumière principale / d'appoint / de contour | `LargeSoftbox`, `CoolFill`, hero spot |
| DirectionalLight3D | Soleil directionnel infini | Key + fill existants |
| OmniLight3D / SpotLight3D | Lumière ponctuelle / cône | Lampes suspendues, hero spot |
| Shadow map | Carte de profondeur depuis la lumière pour tester l'ombre | Key light Ultra/Balanced |
| CSM / Cascaded shadow maps | Plusieurs cartes de profondeur selon la distance (splits) | Ultra `SHADOW_PARALLEL_4_SPLITS` |
| `shadow_blur` | Adoucissement de l'ombre (filtre) | Réglé par palier V5 |
| Soft shadow filter quality | Qualité du filtre PCF projet | `project.godot` V1/V5 |
| Shadow acne / Peter-panning | Artefacts d'auto-ombrage / détachement de l'ombre | Surveillance QA |
| Light cookie / Projector | Texture projetée par la lumière (motif d'ombre) | Cookies soleil par biome V5 |
| Ambient light | Lumière ambiante uniforme | `WorldEnvironment.ambient_*` |
| Occlusion de contact | Petite ombre douce sous un objet mobile | `contact_shadows.gd` existant |
| Sky / Skybox shader | Ciel procédural en fond + éventuel éclairage | `sky_gradient.gdshader` V5 |
| Fog / Brume | Voile de profondeur coloré | `Environment.fog_*` existant |
| God rays / Volumétriques | Rayons visibles dans la brume | Non retenu (hors budget Compatibility) |
| Reflection probe | Capture cubemap du décor pour reflets | Non utilisé (reflet studio analytique) |
| SSAO / SSIL / SSR / SDFGI | Effets écran/global illumination | Indisponibles en GL Compatibility : ne pas planifier |
| LOD | Niveau de détail selon distance | Culling existant des couches monde |

### 4.4 Performance mobile

| Terme (FR / EN) | Définition simple | Usage dans Marble Race |
|---|---|---|
| Draw call | Ordre de dessin CPU→GPU | Interdit d'en ajouter sans test ; lots 100 % shaders/uniformes |
| Batching / MultiMesh | Regrouper des instances identiques en un appel | Système existant (`MultiMeshInstance3D`) |
| Overdraw | Pixels repeints plusieurs fois (transparences, post) | Bloom = 8 taps seulement Ultra/Balanced, pas de passe supplémentaire |
| Fill rate | Débit de remplissage pixel | Sharpen/dither = ALU léger ; à surveiller 720p mobile |
| Coût par échantillon | Chaque `texture()` coûte cher en mobile | Triplanar = ×3 samples sur albedo/orm/macro uniquement qualité > 0 |
| Variante de shader | Compilation conditionnelle | `visual_quality` uniform → 1 seul shader, branches uniformes |
| Pool | Réutilisation d'objets/effets | Particules/ripples existants ; aucun nouvel enfant |
| Frame pacing / Budget 16,6 ms (60 i/s) | Tenir 60 i/s (30 en Economy) | `Engine.max_fps` + `adaptive_graphics.gd` |
| Rendu logiciel (llvmpipe) | Rasterisation CPU des captures | ~0,5 s/frame 720p : captures lentes mais fidèles |

---
