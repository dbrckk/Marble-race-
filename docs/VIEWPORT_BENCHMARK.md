# Native render-submission comparison

This fixture is not a GPU-time, CPU-time, frame-rate, thermal or phone test.
It opens the real Godot scene and Quick Race, checks 30 rigid bodies, records
the countdown, releases the real GO and stages matched racer positions.
The shipped chase camera frames a 23 m/s pose at normal chase, on the real
bridge deck, at the merge, and in the late sector. All three courses use the
same layout number and fixed graphics profile. Existing decorative particle
rendering is hidden on both sides only to improve pixel reproducibility.

Copy this script into the baseline checkout if it predates the fixture. Import both projects with the same Godot build. Run one at a time
with the same display/window/renderer, no other Godot project visible.
On Linux, use fresh XDG paths per invocation so career/settings cannot leak:

```sh
out="$(mktemp -d)"
XDG_CONFIG_HOME="$out/config" XDG_DATA_HOME="$out/data" MR_OUT="$out" MR_QUALITY=1 \
  godot --path /path/to/checkout --rendering-method gl_compatibility \
  --resolution 960x540 --fixed-fps 60 --audio-driver Dummy \
  --script res://tools/performance/viewport_benchmark.gd > "$out/godot.log" 2>&1
```

MR_QUALITY: 0 Economy, 1 Balanced, 2 Ultra. Run without --headless; use a
working native display or Xvfb on CI. Every MR_PERF row contains the exact
camera/player state and four stable-frame samples. Each sample has three
lists (visible 3D, shadow, canvas), each [objects, primitives, draw calls].
Renderer counters count *submitted* work; a wider combined bounding box
can reduce draw submissions while increasing triangles. Compare both,
and inspect screenshots for coverage, seams, incorrect material instance
transforms, or unexpected UI changes. Renderer counter quirks in secondary
passes do not imply those passes are disabled. The fixture samples
selected poses, not every frame or procedural layout.

For actual Redmi results, use fixed profiles and the existing in-game
FPS report on a physical Redmi 13C. Record exact package/commit, the
screen mode, power and thermal conditions and collected frames per phase.
Compare matched routes after warm-up; report median and spread across
repeats and never treat an unreached or unsampled window as a pass.

For a machine-readable comparison, run the optional Python tool with Pillow:

```sh
python tools/performance/compare_viewport.py /tmp/baseline-captures /tmp/candidate-captures
```

It rejects incomplete or unmatched poses. The visible, shadow and canvas
arrays each contain objects, submitted primitives and draw calls. Each
line also records the changed RGB pixel count and largest channel delta.
An intentional art change should change pixels; an optimization with no
visual changes should be checked for seam/tile artifacts if it differs.

## Initial wall/road optimization report

Baseline `87824c8`, Godot 4.5.1 OpenGL Compatibility, 960 × 540,
Mesa software rendering, 30 racers and 15 matched poses per preset:

| Preset | Fewer visible 3D draws per pose | Largest rise in visible primitives | Pixel-identical PNG pairs |
| --- | ---: | ---: | ---: |
| Economy | 8–13 | 0.81% | 14/15 |
| Balanced | 18–33 | 0.50% | 14/15 |

The two other pairs differ by one pixel each. Economy shadow primitives
were unchanged; Balanced submitted up to 1,188 more shadow primitives
because of the larger spatial bounds. This favors fewer CPU submissions
at a small geometry cost in the benchmark. Measure real frame intervals
on the Redmi 13C before deciding whether to shrink the groups further.
