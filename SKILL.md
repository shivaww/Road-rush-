# Lessons. Read before writing code.

## Godot 4 only. These Godot 3 forms are WRONG here:
- yield(...)                -> await signal
- onready var / export var  -> @onready var / @export var
- KinematicBody, Spatial    -> CharacterBody3D, Node3D
- MeshInstance              -> MeshInstance3D
- deg2rad()                 -> deg_to_rad()
- connect("x", self, "_f")  -> x.connect(_f)
- instance()                -> instantiate()
- File, Directory           -> FileAccess, DirAccess

## Typing
- ":=" fails when the right side is Variant. Write the type: var x: float = dict["x"]
- Indent with tabs in every .gd file.

## Project
- Pure game logic lives in game/logic/ and never touches nodes or autoloads.
- Forward is -Z. Right is +X.
- Multiply all movement by delta.

## Professional Coding & Low-Poly 3D Design Standards
- **Zero-crash GDScript**: Explicit static types everywhere; never rely on implicit Variant inference (`:=` only on statically typed expressions). Always check `is_instance_valid()` before touching pooled/freed nodes.
- **Deterministic simulation**: Track, traffic, and world placement are pure functions of `(seed, s, t)` with `RandomNumberGenerator` seeded explicitly. No `VehicleBody3D` or `RigidBody3D`.
- **Under 300 lines per script**: Split cleanly by responsibility (logic vs visuals vs scenes vs UI vs net).
- **Draw-call & mobile GPU discipline**: Share cached `StandardMaterial3D` instances from `visuals/materials.gd` (flat-shaded via `shading_mode` / crisp normals, vertex colors for road chunks). Use `MultiMeshInstance3D` for trees, bushes, skid marks, and crowd. Pool all 30 traffic vehicles once at scene build.
- **Low-poly Indian highway art direction**: Saturated, sunlit palette (#4A90E2 sky to #CFE8FF horizon, warm #FFF1D6 directional sun at 45 deg, distance fog from 60% draw distance). Every 3D model has its origin on the ground (y = 0) at its X/Z center, facing -Z.
- **Responsive arcade driving feel**: Exponential damping `lerp(x, target, 1.0 - exp(-rate * delta))` on all visual pitch/yaw/roll/camera/FOV transitions; multi-touch `TouchScreenButton` with thumb-slide steering and 220 px driving targets inside 48 px safe area.
- **Strict audio & offline resilience**: Missing audio files log one warning and stay silent; solo mode never blocks on network/Supabase/Render; online wake screen retries for 90 s.
- **Android export checklist**: `textures/vram_compression/import_etc2_astc=true`, `gl_compatibility` renderer, landscape orientation, `INTERNET` and `VIBRATE` permissions only.

## Lessons learned (add one line per solved bug)
- Godot 4.8 Android export requires `build-tools/36.1.0` and `textures/vram_compression/import_etc2_astc=true` in `project.godot`.
