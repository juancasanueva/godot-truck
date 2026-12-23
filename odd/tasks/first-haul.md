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
- T1. Project skeleton, route profile and terrain with collision (S1, S3) — inline — done (9ac52d5)
- T2. Truck physics, drivetrain and loose cargo (S1) — inline — done (9ac52d5, 895dbbe)
- T3. Truck, driver and cargo models through Blender MCP (S2, S4, S5) — inline — done (3e8a81a, 7516923, 895dbbe)
- T4. Spruces, rocks, plants and props from CC0 scans through Blender MCP (S2, S4, S5) — inline — done (3e8a81a, 1975b8f, b29c231)
- T5. Ground shader, grass, forest, mountains, sky and light (S2, S6) — inline — done (1975b8f, b29c231, b08167e)
- T6. Run rules, HUD, menu, cameras, effects (S1, S5, S7) — inline — done (fffb606, b08167e)
- T7. Original synthesised audio (S5) — inline — done (4895df0)
- T8. Performance pass, README, credits (S3, S6) — inline — done (b29c231, 7f3aa61, bd1f057)

## Log
- L1 (2026-12-23) User request, verbatim: "I want to create a clone of https://smuggletruck.com/ but in 3d like this one https://tazz-lastdrop.vercel.app/ [two screenshots] . Make it photorealistic, with vbery nice graphics quality using Godot4.8 like we did for the flight sim. Use blender MCP for the models."
- L2 (2026-12-23) Decision: build an original game in the same genre instead of a clone; told to the user up front. Setting: an alpine pass, a cab-over 4x4 truck, cheese wheels and milk churns as cargo.
- L3 (2026-12-23) All tasks inline: the Blender MCP is one live instance, the machine runs one heavy job at a time, and every step is judged from renders.
- L4 (2026-12-23) First engine frames showed grass missing behind the truck (`pow` with a negative base), trees inside the sky photographs, and a load hidden by the bed sides. Fixed: squared terms, ground-free skies, two boards per side instead of three.
- L5 (2026-12-23) Cost on the Radeon 860M at 1600x900: forest 44.7 to 21.7 ms, pasture 26.4 to 16.7 ms. Trees beyond 30 m of the road are pictures, stones use their coarsest mesh. At 2560x1440 on Balanced the played game measured 21 ms (about 47 frames per second) in the pasture. Another session shared the GPU during some measurements.
- L6 (2026-12-23) Checks: route_profile 27, manifest 9, drivetrain 10, haul 23, all passed. Careful drives finish all three hauls with 14 of 14 aboard (57.0, 70.1, 88.9 s); reckless drives finish with 6, 1 and 1 (31.7, 50.5, 69.1 s). Sound peaks between -13 and -5 dB; nobody has listened to it yet, and a gamepad has not been tried.
- L7 (2026-12-23) Risk: none of items 1-5; the rules are pinned by tests, but pictures and sound have no automated check. Review assessment over 9ac52d5..HEAD: high (shell script and process calls in `models/`), so a native review is due; it waits for the user's consent.
- L8 (2026-12-23) The user granted a native review of 3e8a81a (the asset scripts, reliability lens). It found two defects in `models/fetch.py`: a failed download left an empty file that later runs took for a finished one, and the sky format argument was never read. Both fixed with an offline test, `tests/fetch.py` (4 of 7 checks failed before the fix, 7 of 7 pass after). The review approved the fix and is acknowledged. Eight other notes are open and optional: `textures.sh` hides failed conversions, `fetch.py` accepts an unknown kind and compares paths loosely, `imports.py` rewrites whole import files, `kit.py` holds an absolute path, the truck bakes are applied by hand, `boughs.py` and `gltf.py` do not check their input. The commits after 3e8a81a have not been reviewed.
