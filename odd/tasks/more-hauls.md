# More hauls — many more levels, harder and harder
Objective: grow Runaway Rind from 3 hauls to 15, in five regions of rising difficulty. Branch `feat/more-hauls`, delivery `ask-on-risk`.
Tests: `XDG_DATA_HOME=$(mktemp -d) godot --headless --path . --fixed-fps 120 -s tests/<name>.gd` (one script per process). Render checks need a Wayland window.

## Specs
- S1. "We need many more levels".
- S2. "with increased difficulty": every haul can be finished by a careful driver, and the list gets measurably harder from first to last.
- S3. (standing, from `first-haul.md`) Photorealistic look, Godot 4.8, models through Blender MCP, original work, CC0 assets only, playable on the Radeon 860M.
- S4. (assumption) 15 hauls: five regions of three. The first three hauls keep their roads, times and saved medals.
- S5. (assumption) Difficulty comes from new dangers and loads as well as from size: logs, sagging bridges, broken bridges to jump, ice, and taller loads. Each danger is announced by a sign before it.
- S6. "variaty with the time of day? dat, night, with headlights": the time of day belongs to a haul, not to a landscape. Day, dawn, dusk and night; headlights light the road when it is dark.
- S7. (assumption) One new landscape, winter. All hauls are open from the start; the menu shows one region at a time and how hard it is.

## Tasks
- T1. New road pieces, grip, the fall through a bridge, and loads (S2, S5) — inline — todo
- T2. Twelve new hauls, tuned with scripted drivers (S1, S2, S4) — inline — todo
- T3. Times of day for every landscape, headlights, and winter: skies, ground, trees, snowfall, air (S3, S6, S7) — inline — todo
- T4. Models through Blender MCP: log, warning signs, broken planks (S3, S5) — inline — todo
- T5. Menu by region, display and delivery note for other loads (S4, S7) — inline — todo
- T6. Cost, pictures, README, credits (S3) — inline — todo

## Log
- L1 (2026-12-24) User request, verbatim: "We need many more levels, with increased difficulty"
- L2 (2026-12-24) All tasks inline: they share the road, the truck and one live Blender, and each is judged from renders and drives.
- L3 (2026-12-24) User addition, verbatim: "WE could also add variaty with the time of day? dat, night, with headlights". Replaces the planned night region: S6 rewritten, T3 widened.
