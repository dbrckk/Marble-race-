# Marble Race sector pylons

The three original timing pylons are modeled and chamfered with Blender
4.3.2 and imported as glTF 2.0. Their paint is baked as vertex color, with no
texture dependencies or transparency. The scripts are the editable model
sources. Each exports an opaque one-surface mesh for the existing six
checkpoint instances on the chosen track.

To regenerate from the repository root:

```sh
for theme in woodworks glacier forge; do
  blender --background --python-exit-code 1 \
    --python "tools/blender/sector_${theme}.py"
done
python tools/blender/check_sector_glb.py
```

The Python validator checks the binary format, canvas-facing label clearance,
size and triangle budgets, and absence of external resources. Godot places
the meshes on the existing sector anchors; timing, collision and animated
sector feedback remain in the game code, not in the models.

## Bridges and shared vault piers

The three bridges each use a paired set of original Blender meshes: a
bearing pier and a transverse structural web. The unit-size modules are
scaled and oriented by the existing Godot instancing, not by the authoring
scripts. Economy also reuses these piers in the main-track vaults.

```sh
for theme in woodworks glacier forge; do
  blender --background --python-exit-code 1 \
    --python "tools/blender/bridge_${theme}.py"
done
python tools/blender/check_bridge_glb.py
```

The six exports contain only positions, normals and baked vertex colors.
Each has one opaque primitive and stays inside its preexisting one-metre
normalized envelope. The bypass deck and all collision remain independent
of these render-only surfaces.

## Moving hammers and paddles

The Blender shells replace only the meshes already parented to the rotating
and swinging obstacle bodies. Limits are one opaque primitive, fewer than
480 triangles per shell, and a normalized unit envelope on all axes. Godot
bakes the original collision dimensions and correct normal scale into each
shared render mesh. The top warning inlays, timing and physical shapes stay
in the game code.

```sh
for theme in woodworks glacier forge; do
  blender --background --python-exit-code 1 \
    --python "tools/blender/machine_${theme}.py"
done
python tools/blender/check_machine_glb.py
```

## Baked race-deck materials

Woodworks (quarter-sawn timber), Switchback (frost lacquer), and Gauntlet
(brushed alloy) each use an original, seamless 512 × 512 Blender Cycles
material bake. The editable procedural node graphs live in the recipes.
They need no external textures or licenses.

```sh
for theme in woodworks glacier forge; do
  blender --background --python-exit-code 1 \
    --python "tools/blender/bake_${theme}_deck.py"
done
```

The lossless linear PNG stores pigment in R and tangent-normal XY in G and
B. The checked-in Godot texture settings generate mipmaps without treating
the entire packed texture as a normal map. Balanced and Ultra substitute
this packed read on the existing deck; Economy keeps the legacy materials.
No change is made to road collision or warning meshes.

## Opening panoramas

```sh
blender --background --threads 4 --python-exit-code 1 \
  --python tools/blender/opening_backdrops.py
```

The three original, opaque 768 × 384 images are rendered with Cycles from
layered miniature sets: cedars, glacial ridgelines and a foundry skyline.
Godot uses the color-managed mipmapped plates behind the existing wall
mullions in Balanced and Ultra. The art adds no meshes, lights, shadow maps
or transparency pass. Economy keeps the old windows. During the existing
solo countdown, a per-circuit establishing angle eases back to normal
chase before green. Alternate cameras and online starts retain their framing.

## Main guardrail trim

```sh
blender -b -t 4 --python-exit-code 1 --python tools/blender/bake_rail_trim.py
```

These three original Cycles bakes are tileable 512 × 256 linear maps, with
pigment in R and tangent-normal XY in G/B. U follows the rail length and V
crosses the crown or web. The renderer adds the recessed band and screw head
silhouettes to the existing one-surface main-rail batch. The map is sampled once
with mipmaps; no new meshes, lights, shadow maps, or transparency. Economy uses
the original vertex-painted material, not a cut-down version of the new shader.
The banked guard sections, bypass guides, and main track collision are separate
and unchanged.

## Foreground sculpts

```sh
blender -b -t 4 --python-exit-code 1 --python tools/blender/biome_palisade.py
python tools/blender/check_palisade_glb.py
```

The cedar, frost formation and heat exchanger use the existing 36-instance
foreground batch in Balanced and Ultra. All three are original opaque
vertex-painted Blender models without textures. The game converts linear
glTF vertex colors once, preserving the original Godot material and
per-instance tint. Economy uses the original silhouettes. The source
and binary validator pin a single indexed surface, a fixed local footprint,
and the exact bottom height so each model lands on the existing footing.
The road, elevated bypass and scenery instance transforms are unchanged.

## Suspended light patterns

```sh
blender -b -t 4 --python-exit-code 1 --python tools/blender/bake_lamp_gobos.py
```

The three linear 192 × 192 plates record the light and soft shadow of
wood slats, frosted prisms and metal lattice modeled in Blender Cycles.
The shader uses their mipmapped intensity under the existing eight
pendants. It only adds local bounce to the main track; the start
paint is composited on top. The same fixtures light the rolling marbles
and nearby obstacles without any new lights or shadow maps. Economy and
the raised shortcut keep their existing material path.

## Precision bridge portals

```sh
blender -b -t 4 --python-exit-code 1 --python tools/blender/biome_portal.py
python tools/blender/check_portal_glb.py
```

The timber, ice and copper checkpoint wings were authored as complete
vertex-painted pairs in Blender. Each pair is one opaque mesh instanced
at the three existing bridge gates. No vertex or triangle crosses the
open center; the boots fit behind the real collision posts. The fork
and merge plates receive a shallow shader bevel outside the existing
lettering, with the original panel dimensions and arrows intact.
Economy uses the previous mesh and plate finish. No extra light, shadow
or physics body is added.

## Suspended showroom luminaires

```sh
blender -b -t 4 --python-exit-code 1 --python tools/blender/biome_luminaire.py
python tools/blender/check_luminaire_glb.py
```

The enameled dome, four-cell ice fixture and copper twin fixture each
ship as a single opaque vertex-painted mesh. All keep the original
33 m crossbeam and the true lighting anchor. In Balanced and Ultra they
replace the mesh in the existing eight nodes; their lights, positions,
shadow modes and camera cutaways remain unchanged. The ceiling shader
adds recessed panels on the existing roof and aligns their mounting
details with the actual lamp row. Economy retains the original geometry
and ceiling appearance.

## Reflection rooms

```sh
blender -b -t 4 --python-exit-code 1 --python tools/blender/bake_marble_rooms.py
```

These four original Cycles panoramas capture stylized lighting rigs for
the three circuits and the garage. They are 512 × 256 sRGB equirectangular
plates: U .5 points down the course (world −Z), U .75 points +X, and V 0
is the zenith. The opaque marble shader reads one filtered sample only
for the offline player and the visible garage above Economy. Looser
pearl highlights, sharper crystals and a tinted metallic sheen use the
same shader. The reflected scene stays fixed when the marble rolls.
Opponents and online inputs keep their original material behavior.

## Turbo halos

```sh
blender -b -t 4 --python-exit-code 1 --python tools/blender/biome_boost_halo.py
python tools/blender/check_boost_halo_glb.py
```

The timber turbine, glacial shards and copper ribbons fit in the
existing TurboHalo node. Their center stays open. Godot animates the
single depth-tested material from the actual boost state; there are no
new lights, particles, mesh nodes or collision shapes. The four existing
peripheral speed streaks keep their bounds and opacity cap. Economy
and online races retain the old outline and screen behavior.

## Collision-fitted board pegs

```sh
blender -b -t 4 --python-exit-code 1 --python tools/blender/biome_peg.py
python tools/blender/check_board_peg_glb.py
```

Wood/brass, frost ceramic and cast alloy pegs are sculpted at the
existing normalized cylinder dimensions. The separately painted body
and crown use the original two world batches or are baked into the
existing obstacle module surface. The original safety markings and
footprints are recorded once, never regenerated by a graphics change.
Balanced and Ultra can select the new models; Economy keeps the old
geometry and visibility. Each peg keeps the same collider and transform.

## Timing-line towers and opening peg budget

```sh
blender -b -t 4 --python-exit-code 1 --python tools/blender/biome_finish.py
python tools/blender/check_finish_wing_glb.py
```

The timber stopwatch towers, frost needles and copper floodlight stacks
replace only the open finish wings on Balanced and Ultra. The original
checker apron, timing plane, label positions and camera ceremony are
untouched. Game code converts the linear Blender vertex palette once
into the original finish material; the result remains a single opaque
surface. Economy retains the old wings and backdrop. The revised board
pegs use 154 triangles per peg so all 15 opening pegs, blockers and
markings stay within the existing module budget.


## Main-track gateway columns

Woodworks joinery, Switchback layered crystal and Gauntlet cast copper use
original Blender vertex-painted columns. The three models keep the existing
18 transforms, floor and lintel contacts, opaque surface and single draw
batch. Each fits inside the original pier footprint and uses 388–428
triangles instead of 828–940. The bypass supports are not replaced.
Balanced and Ultra also add anti-aliased, biome-specific relief to the
existing canopy and rib materials without textures or extra lights.

```sh
blender -b -t 2 --python-exit-code 1 --python tools/blender/biome_vault_column.py -- assets/models
```

The Blender generator checks its exported geometry and attributes. Godot's
`sculpted_passages.gd` integration check covers the nine route variants,
the Glacier bridge return, exact Economy fallback and original draw budget.

## Starting towers and deck signals

The gate has three original Blender designs: Woodworks clockwork, Glacier
Switchback crystal and Gauntlet Forge industrial timing stations. Each pair
is one opaque indexed mesh (1,048–1,592 triangles), outside the existing
5.60 m side limit. Its apertures retain the six original countdown lamps.
Economy keeps the legacy tower mesh and deck stripe.

```sh
blender -b -t 2 --python-exit-code 1 --python tools/blender/biome_start_tower.py -- assets/models
python3 tools/blender/check_start_tower_glb.py
```

The upgraded road stripe mirrors the existing countdown through six inset
tiles in the original plank material. The tiles do not drive marble release or
timing, and only the original gameplay transition can send the GO state.

## Elevated bypass rail cladding

Three original Blender cross-sections replace only the visible guard boxes in
Balanced and Ultra. The unit models have exactly the original extents, carry
linear vertex pigment, seal both ends and use 84 triangles in one opaque
primitive. Every instance preserves its physical box transform. The bypass
deck uses the existing Cycles pigment/normal tiles at bridge scale, with
machined seams and restrained shoulder hardware. Both materials preserve
the Economy render, authored route arrows and physical friction.

```sh
blender -b -t 2 --python-exit-code 1 --python tools/blender/biome_bridge_guard.py -- assets/models
```

## Spring bumper casings

The six physical pinball bumpers receive original Blender clockwork, frost and
foundry casings. Each is one opaque mesh (406–474 triangles) within the existing
0.67 m radius and 1.34 m height. The existing instanced collars and real contact
event drive the material pulse; no particles, light or collision nodes are
added. Economy retains the original cylindrical shell and static warnings.

```sh
blender -b -t 2 --python-exit-code 1 --python tools/blender/biome_bumper_shell.py -- assets/models
```

## Race power tokens

Six original Blender housings replace the race pickup meshes in Balanced
and Ultra. Each retains the legacy outline, effect color and dark center.
Godot appends the two original glyphs at their exact ±0.394 m planes to the
same opaque surface. An analytic highlight catches the already animated
edges without adding lights, textures, scene nodes or draw calls. Labels,
pickup distance, effect authority and the Economy asset are unchanged.

```sh
blender -b -t 2 --python-exit-code 1 --python tools/blender/biome_pickup.py -- assets/models
```

## Glacier and forge station machines

Six original Blender assemblies replace the existing paired trackside
station props on Glacier Switchback and Gauntlet Forge. The three
placements per world and their original mounting and clearances are
preserved. One opaque surface per machine, no collision, extra draw
or shadow pass. The glacier instruments and foundry furnaces receive
restrained material lighting, without adding light sources. Economy
continues to hide course dressing and keeps the original resources.

```sh
blender -b -t 2 --python-exit-code 1 --python tools/blender/biome_station.py -- assets/models
```
