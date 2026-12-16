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
