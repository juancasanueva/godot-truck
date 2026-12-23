# First haul — playable photorealistic cargo truck game
Objective: an original side-on 3D physics hauling game, "Runaway Rind". Branch `feat/first-haul`, delivery `ask-on-risk`.
Tests: `XDG_DATA_HOME=$(mktemp -d) godot --headless --path . -s tests/<name>.gd` (one script per process). Render checks need a Wayland window.

## Specs
- S1. "in 3d like this one": a side-on physics truck game in full 3D, over rough ground, with loose cargo that can be lost and a finish that counts what is left.
- S2. "Make it photorealistic, with vbery nice graphics quality".
- S3. "using Godot4.8 like we did for the flight sim": Godot 4.8 Forward+, headless test scripts, Blender build scripts kept in `models/`.
- S4. "Use blender MCP for the models."
- S5. (constraint) Original work: own name, truck, setting, cargo, levels, HUD and audio. Nothing taken from the two linked games. Third-party assets are CC0 only and credited.
- S6. (assumption) Playable smoothly on this machine: Radeon 860M integrated GPU.
- S7. (assumption) Three routes, side and chase cameras, keyboard and gamepad.

## Tasks
- T1. Project skeleton, route profile and terrain with collision (S1, S3) — inline — open
- T2. Truck physics, drivetrain and loose cargo (S1) — inline — open
- T3. Truck, driver and cargo models through Blender MCP (S2, S4, S5) — inline — open
- T4. Spruces, rocks, plants and props from CC0 scans through Blender MCP (S2, S4, S5) — inline — open
- T5. Ground shader, grass, forest, mountains, sky and light (S2, S6) — inline — open
- T6. Run rules, HUD, menu, cameras, effects (S1, S5, S7) — inline — open
- T7. Original synthesised audio (S5) — inline — open
- T8. Performance pass, README, credits (S3, S6) — inline — open

## Log
- L1 (2026-12-23) User request, verbatim: "I want to create a clone of https://smuggletruck.com/ but in 3d like this one https://tazz-lastdrop.vercel.app/ [two screenshots] . Make it photorealistic, with vbery nice graphics quality using Godot4.8 like we did for the flight sim. Use blender MCP for the models."
- L2 (2026-12-23) Decision: build an original game in the same genre instead of a clone; told to the user up front. Setting: an alpine pass, a cab-over 4x4 truck, cheese wheels and milk churns as cargo.
- L3 (2026-12-23) All tasks inline: the Blender MCP is one live instance, the machine runs one heavy job at a time, and every step is judged from renders.
