# Spill replay — the moment it went wrong, slowly
Objective: after a haul, show again the moment the load was lost, in slow motion and from a good angle. Branch `feat/spill-replay`, delivery `ask-on-risk`.
Tests: `XDG_DATA_HOME=$(mktemp -d) godot --headless --path . --fixed-fps 120 -s tests/<name>.gd` (one script per process). Render checks need a Wayland window.

## Specs
- S1. "when you lose a load, the game shows the moment again, slowly and from a good angle."
- S2. (assumption) It is shown after the haul has ended, never while driving. The moment is the crash that ended the haul, or else the two seconds in which most was lost.
- S3. (assumption) It starts by itself when the haul was lost, or when three or more pieces went at once. A smaller loss is not shown unasked. Whenever there is a moment to show, a sign at the end offers it again.
- S4. (assumption) One key skips it, starting again works at once, and the keys for driving never skip it, since they are still being pressed.
- S5. (assumption) It shows what happened, not something like it: places, wheels, goats, breaking eggs and sounds come from the recording. Result, pay, medal and best run are not touched, and afterwards everything lies where it lay.
- S6. (standing) Playable on the Radeon 860M, original work, existing saves keep working. The recording has a limit, however long the haul takes.

## Tasks
- T1. The recording, and finding the moment, with tests (S2, S6) — inline — done, 368ebee
- T2. Playing it back: bodies, goats, eggs, sounds, slow motion, camera (S1, S5) — inline — done, d7f9aa2
- T3. The flow at the end, the key, the picture frame, README (S3, S4) — inline — done, b66ff17

## Log
- L1 (2026-12-24) User request: "yes, delete the branch and start the replay", to the proposal quoted in S1.
- L2 (2026-12-24) The real truck and load play themselves: frozen, led through the film tick by tick, and let go again with the places and speeds they had. So wheels, goats, dust and engine need no second version. The clock of the engine is slowed; a tick then lasts a shorter time, so playback mixes two recorded ticks.
- L3 (2026-12-24) The film holds 100 to 200 seconds, at most 15 MB; writing a tick takes 14 microseconds, playing one 30.
- L4 (2026-12-24) Look, from pictures of nine spills on seven hauls: low behind the truck on the side where the load falls, high behind it when it falls on the far side. At night the film has a lamp of its own. A rollover ends shortly after the truck lies still.
- L5 (2026-12-24) RED was seen before each part. Checks: route_profile 107, manifest 9, drivetrain 10, cargo 17, track 40, reel 49, replay 25, haul 54, world 45, menu 34, none failed. Hauls 2, 8 and 13 driven: same result, line for line, as on main at d8ea81c.
- L6 (2026-12-24) On the screen at 1440p: 7.2 s for a load of 12, 28.5 ms a frame on a busy machine, worst 35 ms; the speed shown differs from the speed on the film by 0.01 m/s (median).
- L7 (2026-12-24) Sounds were checked for being played, not for how they sound slowed down. A truck wedged in the first, narrow hole of Broken Span is not lost: it stays stuck until the player starts again, as before.
