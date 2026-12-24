# Goats and eggs — loads that change how you drive
Objective: two new kinds of cargo with rules of their own, on the roads that exist. Branch `feat/goats-and-eggs`, delivery `ask-on-risk`.
Tests: `XDG_DATA_HOME=$(mktemp -d) godot --headless --path . --fixed-fps 120 -s tests/<name>.gd` (one script per process). Render checks need a Wayland window.

## Specs
- S1. "Goats that shift their weight and jump out if you scare them."
- S2. "Eggs or glass that break on hard landings, even if they stay in the truck." (assumption: eggs, not glass)
- S3. "they'd work on the roads we already have": existing hauls get the new loads; no new roads. (assumption) Hayloft Run, Sawmill Cut and Scree Pass stay as they are.
- S4. (standing) Photorealistic look, models through Blender MCP, original work, CC0 assets only, playable on the Radeon 860M. Every haul can be finished by a careful driver, gold is reachable, and the regions stay in order of difficulty.
- S5. (assumption) The driver can read both rules on the screen: what is on board, which goats are nervous, which crates are broken.

## Tasks
- T1. Kinds of cargo as data, the breaking of eggs, the behaviour of goats, with tests (S1, S2) — inline — done (f5ac520, 0bbb277)
- T2. Models through Blender MCP: egg crate whole and broken, goat (S4) — inline — done (e25a025)
- T3. The goat in the game: gait, fur, looks; the splash of a broken crate (S1, S2, S4) — inline — done (0bbb277, e25a025)
- T4. Sounds: bleats, bells, cracking eggs (S4, S5) — inline — done (5c5333d)
- T5. Display, delivery note, README (S5) — inline — done (b66c1b0, 6f812bb)
- T6. New loads on five hauls, tuned with the scripted drivers; pictures and cost (S3, S4) — inline — done (6f812bb)

## Log
- L1 (2026-12-24) User request: "yes, start with the goats and eggs", to the proposal quoted in S1 to S3.
- L2 (2026-12-24) All tasks inline: they share the cargo code, one live Blender, and are judged from renders and drives.
- L3 (2026-12-24) T1: RED then GREEN. A goat near the side hit the boards on its way up: "every goat that jumps clears the side" was 4 of 9, now all. Crates broke all at once at one speed; the weakest now takes 2.8 m/s and the strongest 5.3.
- L4 (2026-12-24) Loads: Milk Round eggs and churns, Late Milking and Goat Stair ten goats, Corduroy Road twelve crates, Over the Top cheese, churns and goats. Eggs were tried on Over the Top and dropped: even the careful driver broke all of them. Gold times: Corduroy Road 79 to 85 s, Goat Stair 114 to 120 s, Over the Top 158 to 162 s.
- L5 (2026-12-24) Difficulty with the same twelve impatient drivers as before, share of the load lost: Milk Round 2 %, Late Milking 5 %, Corduroy Road 29 %, Goat Stair 28 %, Over the Top 53 %. By region 3, 17, 24, 35, 56 %. The careful driver keeps everything on the first four and 12 of 14 on Over the Top.
- L6 (2026-12-24) Checks: route_profile 107, drivetrain 10, manifest 9, cargo 17, haul 42, menu 8, world 45 passed, 0 failed; all fifteen hauls driven; import and tests repeated in a fresh clone. Cost at 2560x1440 as on main: 22 to 23 ms on both changed hauls that were compared.
- L7 (2026-12-24) Not checked: how the sounds are to the ear (only levels and spectra), and a gamepad.
