# Global Truck Simulator

An India-first open-world 3D truck simulator prototype built with Godot 4.3+ and GDScript.

## Phase 1 status

This is a primitive development prototype, not a finished or verified release. It includes a six-forward-speed/reverse truck drivetrain, primitive truck and trailer scenes, runtime fifth-wheel joint, procedural terrain chunks, a highway strip, two depot trigger zones, and a basic delivery payout/HUD loop. It still requires editor validation and real physics testing on desktop and Android.

## Open the project

1. Install Godot 4.3 or newer (standard build).
2. Clone this repository and open project.godot in Godot.
3. Let the editor import resources, then run scenes/world/main.tscn.
4. Check the Output and Debugger panels for parser, scene, and physics warnings.

Input actions are registered by scripts/input_setup.gd at startup. You do not need to add them manually.

## Controls

| Key | Action |
|---|---|
| W | Throttle |
| S | Brake |
| A / D | Steer left / right |
| E | Shift up |
| Q | Shift down |
| C | Switch cab / exterior camera |
| T | Uncouple trailer |

Start in neutral. Press E once to select first gear, then use W to move. Gear selection is manual. Reverse is selected by shifting down from neutral (Q).

## Scene hierarchy

### Truck scene
- Truck — VehicleBody3D (truck.gd)
  - CollisionShape3D
  - VisualRoot (Node3D): Chassis and Cab (MeshInstance3D)
  - Six VehicleWheel3D nodes: two steering front wheels and four rear traction wheels
  - HitchArea (Area3D) / CollisionShape3D
  - CameraRig (Node3D): InteriorCamera and ExteriorCamera

### Trailer scene
- Trailer — VehicleBody3D (trailer.gd)
  - CollisionShape3D
  - VisualRoot (Node3D): CargoBody, LandingGearLeft, LandingGearRight
  - KingpinArea (Area3D) / CollisionShape3D
  - Four VehicleWheel3D nodes across two rear axles

### Main world scene
- Main (Node3D): Truck, WorldManager, JobManager, HUD, DirectionalLight3D, WorldEnvironment

### HUD scene
- HUD (CanvasLayer): RootPanel, Margin, VBox, speed/RPM/gear/trailer/cash/route Labels, RPMBar

## Architecture notes
- Visual meshes are children of VisualRoot; physics shapes and wheels remain separate.
- Terrain chunks use FastNoiseLite, SurfaceTool, and ConcavePolygonShape3D, with a flat highway ribbon.
- Trailer coupling creates a ConeTwistJoint3D between truck and trailer. Press T to uncouple.
- Truck and trailer collision impulses feed cargo damage and reduce delivery reward.
- Current limits: straight test highway, simple depot pads, basic 3D direction marker, simple animated landing-leg colliders (not a full hydraulic support simulation), no mobile touch controls or traffic yet. The project has not been validated in the Godot editor.

## License
No license has been selected. Do not assume redistribution or commercial-use permission until a license is added.
