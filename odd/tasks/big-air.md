# Big air — hills that make the truck fly
Objective: hauls that are more fun, with big hills, real flights and landings that a good driver survives with the load. Branch `feat/big-air` from `main` 0005ecb, delivery `ask-on-risk`.
Tests: `XDG_DATA_HOME=$(mktemp -d) godot --headless --path . --fixed-fps 120 -s tests/<name>.gd` (one script per process). Render checks need a Wayland window.

## Specs
- S1. "has bigger bumps/hills and so the car flyes a lot more, which makes it more fun... Can we improve our levels to be more fun?"
- S2. (assumption) Flying and winning must go together: a driver after gold flies often, and a flight that is landed well keeps the load. A bad landing still loses it.
- S3. (assumption) First region first, to be played by the user before the other hauls change.
- S4. (standing) A careful driver gets silver or better on every haul, gold is reachable, regions stay in order of difficulty, playable on the Radeon 860M, original roads of our own.

## Tasks
- T1. Measure flights, and find hills, engine and hold of the load that work (S1, S2) — inline — open
- T2. The Valley with big hills, camera and display of a flight (S1, S2, S3) — inline — open
- T3. The other regions, after the user has played T2 (S1, S4) — inline — open
- T4. README, tests, drives, cost (S4) — inline — open

## Log
- L1 (2026-12-24) User request: "The Last Drop game https://tazz-lastdrop.vercel.app/ has bigger bumps/hills and so the car flyes a lot more, which makes it more fun... Can we improve our levels to be more fun?"
- L2 (2026-12-24) Measured before any change. A driver after gold (haste 1.4): 25 to 32 km/h, 1 % of the time in the air, 0 to 3 flights over 0.2 s on a haul. Flat out: 14 to 28 % in the air, up to 23 m, and 0 to 2 of 14 pieces left. Flying and winning exclude each other.
- L3 (2026-12-24) Proportions of the other game, looked at for scale only: hills of 2.4 to 3.7 m about every 18 m, up to 60 km/h, and a light force that holds the load to the bed while the truck is in the air.
