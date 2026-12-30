# Phase 2 — mobile realism and performance specification

## Phase 2 source systems
- `scripts/vehicle/visual_rig_binder.gd`: generic VisualRoot wheel and steering-wheel binding plus spring-damper cabin motion. Optional model node naming: Wheel_FL, Wheel_FR, Wheel_RL1, Wheel_RR1, Wheel_RL2, Wheel_RR2, Wheel_TL1, Wheel_TR1, Wheel_TL2, Wheel_TR2, SteeringWheel, CabinPivot.
- `scripts/vehicle/truck.gd`: pneumatic air reservoir, emergency brake threshold, differential-lock traction adjustment, and RPM/throttle-dependent fuel consumption.
- `scripts/vehicle/trailer.gd`: configurable cargo mass. Empty gross mass starts at 5,000 kg; maximum gross mass is 35,000 kg.
- `scripts/vehicle/truck_lighting.gd`: low/high beams, brake/reverse lights, turn indicators and throttle-scaled exhaust smoke.
- `scripts/vehicle/diesel_audio_controller.gd`: procedural engine, turbo and air-brake audio generated through AudioStreamGenerator.
- `scripts/world/day_night_controller.gd`: physical sky, 24-hour sun rotation, ACES tonemapping and distance fog.
- `scripts/ui/graphics_settings.gd`: Low/Medium/High/Ultra profiles, FSR scaling, FPS caps, shadow toggle/range and chunk radius.
- `scripts/world/world_manager.gd`: WorkerThreadPool terrain-data generation and MultiMesh roadside batching.

## Mobile shaders
- `shaders/mobile_wet_asphalt.gdshader`: rain_wetness, roughness variation, stylized tire tracks and animated procedural ripple highlights.
- `shaders/mobile_truck_paint.gdshader`: metallic paint, clear coat, Fresnel edge highlight and lower-body procedural dirt.

## Android target
Renderer: Godot Mobile / Vulkan. Target frame pacing: 60 FPS on capable devices, with 30 FPS Low profile. FSR 1.0 scaling profiles: 0.65, 0.75, 0.88 and 1.0. Shadow distance and streamed chunk radius reduce with lower profiles.

A 60 FPS cap is not a guarantee of 60 FPS. GPU driver, thermal throttling, device resolution, lighting, physics contacts and scene complexity affect frame time. The ReflectionProbe is configured for a one-time capture to avoid continuous update cost. Headlight shadow casting is disabled. Terrain arrays are generated on worker threads; scene nodes and physics shapes are created on the main thread.

## Validation still required
- Godot headless import, parser and scene startup validation.
- Shader compilation under Mobile renderer.
- Real GLB binding test with the naming convention above.
- Android export and physical-device profiling on Adreno and Mali hardware.
- Verify air-brake pressure recovery and emergency braking, differential-lock traction, trailer loaded mass and generated audio.
- Measure 16.67 ms frame-time budget under worst-case chunk streaming. No platform-wide locked 60 FPS claim is valid before this work.
