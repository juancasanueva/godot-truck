# Ghost truck — the best run drives along
Objective: replay the best run of a haul as a see-through truck, so there is always something to beat. Branch `feat/ghost-truck`, delivery `ask-on-risk`.
Tests: `XDG_DATA_HOME=$(mktemp -d) godot --headless --path . --fixed-fps 120 -s tests/<name>.gd` (one script per process). Render checks need a Wayland window.

## Specs
- S1. "a see-through copy of your best run that drives alongside you, so you always have something to beat."
- S2. (assumption) Best means what the delivery note calls "Best so far": the highest pay; with equal pay, the faster run. Runs that fail are never kept.
- S3. (assumption) The ghost never hides the player's truck or load, touches nothing, and makes no sound.
- S4. (assumption) The driver reads how many seconds he is ahead or behind at this point of the road, and sees both trucks on the map. One key turns the ghost off, and the choice is remembered.
- S5. (assumption) Runs live beside the saved medals. A damaged file, or a run on a road or with a load that has changed since, is ignored without an error; a crash while saving never damages the old run.
- S6. (standing) Playable on the Radeon 860M, original work, existing saves keep working.

## Tasks
- T1. Recording, playback, file, and which run is better, with tests (S1, S2, S5) — inline — done, 799b2ba and f3dbe81
- T2. The see-through truck and its place in a haul (S1, S3, S6) — inline — done, eb48315
- T3. Saving at the end, the key, the display, README (S2, S4) — inline — done, 018bf79

## Log
- L1 (2026-12-24) User request: "yes, delete the branch and start the ghost truck", to the proposal quoted in S1.
- L2 (2026-12-24) Look. The ghost leaves out what overlaps the driven truck, and fades as a whole when it is nearer to the camera. A pale ghost cannot be seen on sunlit snow, so there it is deep blue and denser; on moonlit snow it glows more. Seen in pictures: grass by day, dusk and night, snow by day and by moonlight, side and chase camera.
- L3 (2026-12-24) A run and a score carry a mark made from the road and the load. Scores of older versions have none and still count.
- L4 (2026-12-24) RED was seen before each part was written. The last tests, for marks and older scores, came after the code; they were shown to fail with the code broken on purpose.
- L5 (2026-12-24) Checks: route_profile 107, manifest 9, drivetrain 10, cargo 17, track 40, haul 54, world 45, menu 21, fetch 7, none failed. Hauls 1, 7 and 11 driven: same result, line for line, as on main at e502420.
- L6 (2026-12-24) Frame time at 1440p: 29.4 and 31.0 ms with the ghost, 29.9 and 30.3 ms without, on a machine busy with other work. No cost measurable.
- L7 (2026-12-24) The Jolt warning about its maximum number of jobs comes now and then on a busy machine, on main too. The leftovers reported on closing are sounds still playing.
