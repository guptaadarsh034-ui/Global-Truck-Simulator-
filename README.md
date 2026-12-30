# Global Truck Simulator

An open-world 3D truck simulator built with **Godot 4.x** and **GDScript**, beginning in India and designed to expand to roads and regions around the world.

> Explore the roads. Deliver the cargo. Build your journey.

## Project status

**Early foundation / prototype architecture.** This repository is not yet a playable game and does not contain a release APK. The initial architecture covers a heavy-truck controller, drivetrain, air brakes, trailer coupling, road/world systems, traffic AI, delivery zones, and a simulator HUD. These systems still need to be validated and integrated in the Godot editor before they can be called playable.

## Planned features

- Heavy truck handling with configurable torque, gears, suspension, steering, and air brakes
- Detachable articulated cargo trailers
- Modular roads, streamed terrain chunks, and route-based traffic
- Pickup/drop-off jobs, delivery rewards, and vehicle-damage penalties
- Cockpit and chase cameras
- Android-first touch controls and performance profiles
- India-first map design, with future international regions

## Getting started

1. Install a current **Godot 4.x** release with the standard renderer.
2. Clone or download this repository.
3. Open `project.godot` in Godot.
4. Review the scenes under `scenes/` and scripts under `scripts/`.
5. Run the project only after resolving any editor parse or scene-validation errors; this foundation is not yet a verified playable build.

## Development roadmap

1. Validate and stabilize the foundation in Godot 4.x.
2. Build a controllable truck test yard and tune vehicle physics.
3. Complete trailer coupling, cargo jobs, and HUD integration.
4. Add road/terrain streaming and traffic route authoring.
5. Add mobile controls, graphics settings, and Android export automation.
6. Build and test Android APKs on real devices.

## Contributions

Issues and pull requests are welcome. Please include the Godot version, device/platform, reproduction steps, and relevant logs when reporting a bug.

## License

A license has not yet been selected. Until one is added, do not assume the source is licensed for redistribution or commercial reuse.
