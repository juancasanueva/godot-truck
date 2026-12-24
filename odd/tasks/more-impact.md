# More impact — shake, vibration, a driver with feelings, music
Objective: make the driving felt: hard landings shake the picture and the gamepad, the driver reacts to what happens to his load, and music plays on the road. Branch `feat/more-impact`, delivery `ask-on-risk`.
Tests: `XDG_DATA_HOME=$(mktemp -d) godot --headless --path . --fixed-fps 120 -s tests/<name>.gd` (one script per process). Render checks need a Wayland window.

## Specs
- S1. "**More impact.** Add camera shake on hard landings, gamepad vibration, and a driver who reacts when cargo falls. The driver just sits there now, and there's no music while you drive."
- S2. (assumption) The picture shakes by how hard the truck is knocked, so a careful drive stays calm. It is also shaken, less, when a spill is shown again.
- S3. (assumption) The gamepad vibrates only for someone who plays with one: a thump on hard landings, a light rumble on rough ground. It stops at a pause and at the end.
- S4. (assumption) The driver looks back when something falls, puts a hand to his head when it is bad, braces on hard landings, and is glad at a good delivery. He does the same again when a spill is shown again.
- S5. (assumption) The music is original, made by `tools/sounds.py`, one piece each for day, night and snow. It gives way when something is lost, and ends with the haul.
- S6. (assumption) Shaking and music can each be turned off, and the choice is remembered. Sound off silences music too.
- S7. (standing) Playable on the Radeon 860M, original work, existing saves keep working. Driving itself does not change.

## Tasks
- T1. Knocks, shaking picture, vibration, and the page of settings, with tests (S2, S3, S6) — inline — done, `ea449e6`
- T2. The driver's skeleton and reactions (S4) — inline — done, `571e7e8`
- T3. Music (S5, S6) — inline — done, `5f8b67b`
- T4. README and a look at everything (S1, S7) — inline — done, the commit that adds this file

## Log
- L1 (2026-12-24) User request, about two points of my list of ideas, verbatim: "lets do these 2 first: 3. **More impact.** Add camera shake on hard landings, gamepad vibration, and a driver who reacts when cargo falls. The driver just sits there now, and there's no music while you drive. 4. **A living world.** Cows on the road, birds taking off, rain and mud, wind on the bridges, and a village at the finish." The second one gets its own document.
- L2 (2026-12-24) T1. A knock is how much speed the truck loses or gains within 0.04 s, felt from 1 m/s on. On Hayloft Run a careful driver feels none, a brisk one 5, a reckless one 37. The menu's own signs for picture and sound moved to a page "Settings". Tests seen to fail first; impact 18, menu 43.
- L3 (2026-12-24) T2. The driver is one mesh in the model, so his parts are found and given joints when the truck is built (14 ms). What he feels goes on the film of the run and is acted again in the replay. Tests seen to fail first; driver 16, replay 25.
- L4 (2026-12-24) T3. Three pieces written as notes in `tools/music.py`, two parts each. Checked by numbers only, not by ear: no long note on a strong beat falls outside its chord, about -12 LUFS each, and on the road the music is 6 to 8 dB below the engine and wheels. It drops 10 dB when something is lost. Tests seen to fail first; music 16, menu 48.
- L5 (2026-12-24) T4. All tests pass: route_profile 107, manifest 9, drivetrain 10, cargo 17, track 40, reel 49, replay 25, impact 18, driver 16, music 16, haul 54, menu 48, world 45, and the download script. Hauls 2, 4, 8 and 13 drive to the tenth of a second as on main. A frame at 1440p takes 21.8 ms before and after. Not tried: a real gamepad.
