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
- T1. New road pieces, grip, the fall through a bridge, and loads (S2, S5) — inline — done (2ff6525; nose and log sizes with T2, 4e8e193)
- T2. Twelve new hauls, tuned with scripted drivers (S1, S2, S4) — inline — done (4e8e193, 0a885f8)
- T3. Times of day for every landscape, headlights, and winter: skies, ground, trees, snowfall, air (S3, S6, S7) — inline — done (99a64b7)
- T4. Models through Blender MCP: log, warning signs, broken planks (S3, S5) — inline — done (99a64b7)
- T5. Menu by region, display and delivery note for other loads (S4, S7) — inline — done (ab04194)
- T6. Cost, pictures, README, credits (S3) — inline — done (ab04194)

## Log
- L1 (2026-12-24) User request, verbatim: "We need many more levels, with increased difficulty"
- L2 (2026-12-24) All tasks inline: they share the road, the truck and one live Blender, and each is judged from renders and drives.
- L3 (2026-12-24) User addition, verbatim: "WE could also add variaty with the time of day? dat, night, with headlights". Replaces the planned night region: S6 rewritten, T3 widened.
- L4 (2026-12-24) Broken bridges need 5.2 + 0.72 x width m/s to clear with a little to spare (measured from 2.5 to 8.5 m). Every jump follows a downhill run of at least 20 m; a test holds that.
- L5 (2026-12-24) The truck could dig its nose into tight bumps and stay there, also in the published hauls. Cause: the square lower corners of the cab and chassis boxes. The nose is now cut away underneath, pinned by a test that fails on the old truck. A first guess (fallen cargo under the truck) was disproved and taken out again.
- L6 (2026-12-24) Difficulty measured with twelve impatient drivers per haul (seven steady from 7.5 to 10.5 m/s that never lean, five in a hurry). Mean share of the load lost: valley 3, 1, 7 %; woods 5, 17, 16 %; pass 26, 17, 32 %; snow 29, 31, 46 %; long road 49, 54, 66 %. By region 4, 13, 25, 35, 56 %. The careful driver finishes all fifteen with at least 88 % aboard.
- L7 (2026-12-24) Building a haul could crash the game, also the published one: the planting threads filled the shared store of models at the same time (2 of 12 builds aborted, others lost models). Models and skins are now gathered before the threads start; 30 builds in a row went through. `tests/world.gd` builds every haul and fails on any error, and was seen to fail with the old way put back.
- L8 (2026-12-24) The moon is painted low behind the scene while its light comes from beside the camera. With the light where the moon stands, the truck was only a black shape.
- L9 (2026-12-24) Snow is a box of flakes that wraps around the truck. Ordinary particles stayed behind as soon as the truck moved.
- L10 (2026-12-24) Gold times for hauls 11 to 15 were tighter than any clean run of the scripted driver, so they were raised: 112, 117, 145, 158 and 156 s. For all fifteen a scripted run has now brought nine tenths home within the time.
- L11 (2026-12-24) Graphics cost at 2560x1440 on Balanced: Sawmill Cut (old) 23.5 ms, Owl Hollow 25.5, Blue Ice 22.5, Last Bell 18.7.
- L12 (2026-12-24) Final checks: route_profile 107, manifest 9, drivetrain 10, haul 34, menu 8, world 30, fetch 7, all passed. The careful driver finishes every haul with at least 91 % aboard. Not tested: a gamepad, and a person's opinion of the difficulty.
- L13 (2026-12-24) Native review of the scenery commit (99a64b7) granted by the user: approved and acknowledged, five small notes. One was a real slip: Sawmill Cut had lost its headlights. That and three small hardenings are fixed in 08d4a83. The fifth (trestles stretched anew for each haul) costs 1.6 ms and stays. After the fix: world 45, route_profile 107, haul 34, menu 8, manifest 9, all passed.
