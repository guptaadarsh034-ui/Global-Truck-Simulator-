# Global Truck Simulator

**An India-first open-world 3D truck simulator.** Built with Godot 4.3+ and GDScript, Android-first.

## Current development target — Phase 1 primitive prototype

The active specification is an Android-focused, primitive playable prototype with six-wheel heavy truck physics, an articulated trailer, a chunk-streamed procedural landscape, a continuous highway, two delivery depots, cargo damage/economy, and simultaneous touch controls. This repository is source code; it is not yet a verified Android release.

### Technical requirements
- Godot 4.3+ syntax and statically typed GDScript.
- Godot Mobile renderer, 60 physics ticks per second.
- All replaceable vehicle and environment meshes grouped under a `VisualRoot`; collision and joint nodes remain independent.
- Procedural terrain visuals built as lightweight grid meshes with vertex colors.
- Terrain collision uses `HeightMapShape3D`, not `ConcavePolygonShape3D`.
- Touch input must support simultaneous steering and pedal presses.
- Primitive BoxMesh/CylinderMesh visuals are temporary Phase 1 assets.

The full current engineering contract is maintained in [docs/PHASE_1_SPEC.md](docs/PHASE_1_SPEC.md).

## Project settings

The repository's `project.godot` selects the Mobile renderer, enables touch-from-mouse emulation for desktop testing, and sets physics to 60 ticks per second. For Android export, use the Mobile renderer and Vulkan Mobile backend. Use the Compatibility renderer only as a fallback for devices where Mobile/Vulkan is unsupported. Keep shadows and material complexity conservative on low-end phones.

## Open and run

1. Install Godot 4.3 or newer (standard build).
2. Clone this repository and open `project.godot`.
3. Let Godot import resources, then run the main scene.
4. Review Output and Debugger for parser, scene, and physics warnings.
5. Export an Android debug APK only after editor validation.

## Keyboard test controls

| Key | Action |
|---|---|
| W / S | Throttle / brake |
| A / D | Steer |
| E / Q | Gear up / down |
| C | Cab / exterior camera |
| T | Uncouple trailer |

Phase 2 implementation details and validation requirements are tracked in [docs/PHASE_2_SPEC.md](docs/PHASE_2_SPEC.md).\n\n## Phase 2 mobile rendering and vehicle systems\n\nPhase 2 currently adds a VisualRoot rig binder, procedural diesel/turbo/air-brake audio, low/high beams and signal/brake/reverse lights, air-pressure and differential-lock mechanics, configurable trailer payload mass, a physical-sky day/night controller, mobile wet-asphalt and metallic-paint shaders, a four-level graphics menu with FSR scaling, WorkerThreadPool terrain data generation, and MultiMesh roadside batching. These are active source implementations and remain subject to Godot CI and Android device validation; they do not guarantee a locked 60 FPS on every GPU.\n\nShader files: `shaders/mobile_wet_asphalt.gdshader` and `shaders/mobile_truck_paint.gdshader`.\n\n## Android touch controls

The runtime HUD creates independent multi-touch controls for throttle, brake, left/right steering, gear up/down, D/N/R selector, transmission mode, camera, and trailer uncoupling. The STEER control cycles through arrow steering, accelerometer tilt steering, and a drag steering zone. Dragging the upper half of the screen rotates the exterior camera. Desktop mouse emulation is enabled in project settings.

## Planned Phase 1 scene layout

- `scenes/vehicles/truck.tscn`: VehicleBody3D, collision, VisualRoot, six VehicleWheel3D nodes, hitch area, cab and orbit cameras.
- `scenes/vehicles/trailer.tscn`: VehicleBody3D, collision, VisualRoot, landing gear, kingpin Area3D, four wheels.
- `scenes/world/main.tscn`: truck, world manager, job manager, HUD, lighting and environment.
- `scenes/ui/hud.tscn`: telemetry, delivery/cash readout and touch-control layer.

## Validation status

Do not interpret source commits as a tested build. The project requires a Godot 4.3+ editor import/parse pass, physics playtest, Android export, and real-device validation. Godot's built-in VehicleBody3D/VehicleWheel3D system is a prototype foundation, not a guarantee of realistic heavy-vehicle simulation. A custom vehicle solver may be needed after handling tests.

## Development scope and limitations

This is a staged prototype. Advanced traffic, detailed Indian cities, licensed truck assets, full road networks, sound, weather, save systems, and production-grade physics are not implied by the primitive Phase 1 scope. No third-party game assets are included.


Android CI fixes: repaired export preset settings, registered the missing truck camera controller, and replaced unsupported scenery mesh types.
