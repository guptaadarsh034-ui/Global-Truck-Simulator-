# Phase 1 — Android-first technical specification

## Role and quality bar
Build Global Truck Simulator as a Godot 4.3+ Android-first open-world 3D truck simulator. Use strictly typed GDScript and Godot 4 APIs only. Do not use placeholder TODO comments. Source code is committed to the public project repository. Never describe a build as playable, stable, or device-tested until it passes the relevant validation.

## Rendering and performance
- Use the Godot Mobile renderer and Vulkan Mobile backend for Android.
- Target 60 physics ticks per second; measure actual frame rate rather than promising 60 FPS.
- Prefer primitive low-poly meshes, low draw-call counts, vertex colors, simple materials, and bounded chunk streaming.
- Enable touch-from-mouse emulation for desktop input testing.
- Landscape orientation.
- Decouple visuals and physics. All replaceable truck, trailer, terrain, and depot meshes belong under a Node3D named VisualRoot. Physics bodies, collision shapes, wheels, and joints remain independent.

## Truck rig
- truck.tscn and truck.gd.
- VehicleBody3D with six VehicleWheel3D nodes: two steering front wheels and four rear traction wheels.
- Heavy-truck mass and center-of-mass tuning, suspension damping, friction, speed-sensitive steering.
- Diesel torque curve, engine braking, D/R/N selector, automatic transmission and manual sequential +/- shifting.
- Interior cab camera and exterior orbit camera.
- Exterior camera rotates with upper-screen InputEventScreenDrag.

## Articulated trailer
- trailer.tscn and trailer.gd.
- Separate VehicleBody3D with four wheels on two rear axles.
- Animated landing gear legs with corresponding simple collision supports.
- Kingpin Area3D detects the truck hitch; a runtime ConeTwistJoint3D approximates the fifth-wheel connection.
- Touch HUD and keyboard uncouple actions.
- The ConeTwistJoint3D is a prototype joint approximation, not a production fifth-wheel assembly.

## Procedural world
- world_manager.gd uses FastNoiseLite and chunk streaming around the truck.
- Terrain visuals are low-poly ArrayMesh grids with vertex colors.
- Terrain collision MUST use HeightMapShape3D. Do not use ConcavePolygonShape3D for terrain.
- Generate highway segments continuously along the route and place Depot A and Depot B beside the route.
- Keep chunk count bounded and remove distant chunks.

## Touch HUD and economy
- hud.tscn and job_manager.gd.
- CanvasLayer HUD with multi-touch controls so steering and pedals can be held simultaneously.
- Steering modes: left/right touch arrows, accelerometer tilt, and a drag steering zone.
- Analog pressure-style throttle and brake touch zones with drag-adjusted strength; gear up/down; D/N/R; automatic/manual toggle; camera toggle; hitch/unhitch.
- Delivery flow: enter Depot A, collect trailer, follow the 3D route arrow to Depot B, park with trailer attached, and receive cash.
- Collision impacts increase cargo damage and reduce payout.
- Delivery completion must check parking continuously while inside the destination area, not only on the first Area3D body_entered event.

## Scene and project settings
- project.godot selects Mobile renderer, landscape orientation, touch-from-mouse emulation, and 60 physics ticks per second.
- Main scene: Truck, WorldManager, JobManager, HUD, DirectionalLight3D, WorldEnvironment.
- Truck scene: VehicleBody3D, CollisionShape3D, VisualRoot, six wheels, HitchArea, CameraRig with cab and exterior cameras.
- Trailer scene: VehicleBody3D, CollisionShape3D, VisualRoot, KingpinArea, landing gear and four wheels.
- HUD scene: CanvasLayer, telemetry panel, and runtime-created touch controls.

## Validation gates
1. Godot headless editor import and parse validation.
2. Fix every parser, resource, scene-path, and runtime error found.
3. Desktop physics smoke test: drive, steer, shift, brake, camera, hitch, uncouple, and complete a depot delivery.
4. Android debug APK export.
5. Real-device test for simultaneous touch, accelerometer behavior, thermal/performance stability, and terrain streaming.
6. Only after these gates pass may the prototype be described as playable.

## Known prototype caveats
Godot VehicleBody3D/VehicleWheel3D may not provide convincing or stable heavy truck physics for every device. The ConeTwistJoint3D is an approximation. Touch controls need physical-device testing. Mobile performance depends on GPU, driver, resolution, thermal state, and scene complexity. This specification is a target, not evidence that each gate has passed.
