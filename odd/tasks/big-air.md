# Big air — hills that make the truck fly
Objective: hauls that are more fun, with big hills, real flights and landings that a good driver survives with the load. Branch `feat/big-air` from `main` 0005ecb, delivery `ask-on-risk`.
Tests: `XDG_DATA_HOME=$(mktemp -d) godot --headless --path . --fixed-fps 120 -s tests/<name>.gd` (one script per process). Render checks need a Wayland window.

## Specs
- S1. "has bigger bumps/hills and so the car flyes a lot more, which makes it more fun... Can we improve our levels to be more fun?"
- S2. (assumption) Flying and winning must go together: a driver after gold flies often, and a flight that is landed well keeps the load. A bad landing still loses it.
- S3. (assumption) First region first, to be played by the user before the other hauls change.
- S4. (standing) A careful driver gets silver or better on every haul, gold is reachable, regions stay in order of difficulty, playable on the Radeon 860M, original roads of our own.
- S5. "I have tested the levels by goinf all the way at full speed (pressing right arrow not stop) but I do manage to finish with most of the cargo... it should not be the case!" So: the gas pedal alone does not earn a medal on any haul.

## Tasks
- T1. Measure flights, and find hills, engine and hold of the load that work (S1, S2) — inline — done, ca8ba2e
- T2. The Valley with big hills, camera and display of a flight (S1, S2, S3) — inline — done, ca8ba2e and bca2c5f; waits to be played by the user
- T5. Flat out with one key has to lose the load (S5) — inline — done, 665afb8
- T3. The other regions, after the user has played T2 (S1, S4, S5) — inline — done, a82219b and 4a16755
- T4. README, tests, drives, cost (S4) — inline — done, 4b76548

## Log
- L1 (2026-12-24) User request, in short: another truck game has bigger bumps and hills, so the truck flies a lot more, which makes it more fun; can our levels be made more fun the same way?
- L2 (2026-12-24) Measured before any change. A driver after gold (haste 1.4): 25 to 32 km/h, 1 % of the time in the air, 0 to 3 flights over 0.2 s on a haul. Flat out: 14 to 28 % in the air, up to 23 m, and 0 to 2 of 14 pieces left. Flying and winning exclude each other.
- L3 (2026-12-24) Proportions of the other game, looked at for scale only: hills of 2.4 to 3.7 m about every 18 m, up to 60 km/h, and a light force that holds the load to the bed while the truck is in the air.
- L4 (2026-12-24) Recipe. New section "hill" (a cosine up and down, top at 46 %), 20 to 26 m long and 1.8 to 3.8 m high, in rows of two or three, then a kicker of 32 to 36 m with a drop of 4 to 5 m. After a big jump at least 15 m of smooth road before the next hazard. The engine did not need more power.
- L5 (2026-12-24) `Cargo.CLING` 2.5 m/s² and `CLING_DRAG` 2.0 per second keep the load together in the air and 0.35 s after it. Without them the same hills cost 5 to 14 of 14 pieces however well they were flown. Stronger values (3/3 and 6/6) forgave careless flying too much.
- L6 (2026-12-24) Measured on Hayloft Run: 12 m/s, 7 flights over 0.4 s, 14 of 14; flat out with good hands 12 s of 39 in the air, 13 of 14; clumsy hands (0.25 s late) at 14 m/s 0 of 14. All 3 Valley hauls: careful driver 100 %, gold can be flown, clumsy flying costs gold (`tests/drive.gd flying`, `clumsy`).
- L7 (2026-12-24) All 20 suites pass, the careful driver earns silver or better on all 21 hauls. Marks of the 18 other hauls are unchanged; the best runs of the three Valley hauls start afresh. `tests/cows.gd` now pins the mark of a plain road instead of that of Hayloft Run.
- L8 (2026-12-24) User: "I have tested the levels by goinf all the way at full speed (pressing right arrow not stop) but I do manage to finish with most of the cargo... it should not be the case!"
- L9 (2026-12-24) Confirmed: Hayloft Run with only the gas, 12 runs of 12 delivered with 65 % of the load on average, best 13 of 14. One automatic run had lost most of it, so one run says nothing: every such claim now needs several starts.
- L10 (2026-12-24) Gas in the air lifts the nose (`Truck.KICK` 24000 N·m), the brake lowers it (12000), leaning went from 27000 to 32000 to stay stronger. Weaker values (12000) made flat out even easier, 90 %, because a raised nose helps on the next slope. Shares of the load on Hayloft Run over 12 starts: only the gas 19 %, one key but off the gas in the air 69 %, flat out with perfect levelling 62 to 75 %, off the gas in the air and levelled 93 to 96 % and as fast as flat out.
- L11 (2026-12-24) `tests/drive.gd reckless` now only holds the gas, from three starts, and must keep less than 40 %: 14, 4 and 13 % in the Valley. Played in the real game with the key held down: nothing left after 37 s. All suites pass, careful driver silver or better on all 21. A type error in the display was only found by the menu suite, so that one runs after every change to view/.
- L12 (2026-12-24) User: "yes, rebuild the other six regions the same way", after playing the Valley with the fix of T5.
- L13 (2026-12-24) What the 18 roads taught. The biggest hills fly less, because the climb eats the speed; a crest a little later (`top` 0.52) gives it back. Short bumps over 0.65 m empty the truck at once at 12 m/s, so they are lower now. Three hills in a row and then a hollow is what good hands manage and clumsy hands do not. Hills that follow a slow climb let the gas pedal alone get away with it (Scree Pass 42 %, up to 9 of 14), so there is a descent before them. Logs want rounder hills (`top` 0.46), or one that slides takes all the others along.
- L14 (2026-12-24) Flaw in the milk: over a crest the vat felt an upward pull of 1.4 m/s² for 0.15 s and lost 500 of 900 litres, as if it had been turned over. Now milk only leaves when it has had time to rise to the rim (`Milk.LEAP`). It was the braking and the squeeze at the foot of a hill that spilled it anyway, and that stays. Milk roads lost their wind (it never pushed the milk) and a cow that stood hidden behind a hilltop.
- L15 (2026-12-24) Only the gas, 12 starts on each of the 18: 0 to 6 % of the load. A normal player (gas on the ground, none in the air, level) flies 5 to 20 times on a haul, up to 21 m. Gold times are about 6 % above a good flight at 12 m/s.
- L16 (2026-12-24) `tests/drive.gd`: `flying`, `clumsy` and `reckless` now hold on all 21 hauls, the last two over three starts, and `reckless` must not earn any medal. The flying driver takes its foot off the gas in the air, waits for a lull before a windy bridge and lets milk roll. All suites pass. 1440p: Last Bell 26 to 30 ms a frame, the rainy Wedding Haul 35 ms (a rainy night took 37 before).
- L17 (2026-12-24) At the start the game named the last haul before the menu came up. The user asked for "Loading" instead; a haul picked on the board is still named while it loads. The user then opened the game with the new roads and asked to commit, push and merge to main.
