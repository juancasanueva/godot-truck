# Logs and milk — two loads with rules of their own
Objective: long logs and an open milk vat, each with new hauls, then wetter rain. Branch `feat/logs-and-milk` from `main` 9d37547, delivery `ask-on-risk`.
Tests: `XDG_DATA_HOME=$(mktemp -d) godot --headless --path . --fixed-fps 120 -s tests/<name>.gd` (one script per process). Render checks need a Wayland window.

## Specs
- S1. "**Long logs** stick out over the back, swing on bumps and drag the truck backwards on steep climbs."
- S2. "**An open milk tank** sloshes when you brake or accelerate, and you lose milk little by little instead of piece by piece."
- S3. "Each would get its own new hauls, so the fifteen you know stay as they are." Checks: the marks of the fifteen hauls do not change, and the automatic driver gets the same times and loads on them as before.
- S4. "**Wetter rain.** I'd make the splashes easier to see and add puddles that spray when you drive through."
- S5. (assumption) Two new regions of three hauls, one for each load, placed by difficulty: logs after Spruce Woods, milk after High Pass.
- S6. (assumption) The driver can read both rules on the screen: how far every log has slid, and the milk moving in the vat with the litres left.
- S7. (standing) Photorealistic look, models through Blender MCP, original work, CC0 assets only, playable on the Radeon 860M. A careful driver gets silver or better on every haul, gold is reachable, and the regions stay in order of difficulty. The film, the ghost, the sounds and the delivery note work with the new loads.

## Tasks
- T1. Logs: physics, open tailgate, film, tests (S1, S3) — inline — done — dc0cf80, tuned in b8a8fa6
- T2. Milk: waves, spilling, weight on the truck, film, tests (S2, S3) — inline — done — dc0cf80, tuned in b8a8fa6
- T3. Models: logs, folded tailgate with chains, copper vat, milk surface and drops (S1, S2, S7) — inline — done — ccd3a10, bd4d5c2
- T4. Display, delivery note, sounds, driver (S6, S7) — inline — done — 6f9c8be
- T5. Two regions with six hauls, tuned with the automatic drivers (S5, S7) — inline — done — b8a8fa6
- T6. Wetter rain: splashes and puddles that spray (S4) — inline — done — 84e76a4
- T7. README, pictures, cost, fresh clone, all tests (S7) — inline — done — f76927b and the commit after it

## Log
- L1 (2026-12-24) User request: "yes, start with the logs and the milk tank", to the proposal quoted in S1 to S4 and the question "Shall I start with the logs and the milk tank, plus the wetter rain?".
- L2 (2026-12-24) All tasks inline: they share the cargo code, one live Blender, and are judged from renders and drives.
- L3 (2026-12-24) Design. Logs lie loose on the bed with the tailgate folded down, so that hard acceleration uphill lets them slide out and braking sends them forward again. The milk is a one-dimensional wave model in a round vat, whose width changes along the truck; what stands above the rim runs over it. A long tank would lose most of its milk on every slope, a round one of 1.6 m does not.
- L4 (2026-12-24) What the logs do: bumps, acceleration and climbs let them creep back, braking sends them forward, a run-up over a hill helps. With one friction for all, they fell out together; bark now grips (a viscous and a static part) and every log a little differently, so they leave one by one. Short waves of 6 to 7 m and steps shake them out, and climbs steeper than about 11 on 36 m stall the truck.
- L5 (2026-12-24) What the milk does: waves in the road of 7 to 9 m rock it until it runs over, waves of 13 m do not. It calms down with a time of 1.6 instead of 0.75, or a careful driver lost too much.
- L6 (2026-12-24) Difficulty, as the share that twelve impatient drivers lose: Barn Beams 11 %, Skid Road 20 %, The Long Drag 36 %; Morning Milk 13 %, Full to the Brim 36 %, Moon Milk 30 %. That puts the Timber Line between Spruce Woods (17 %) and High Pass (24 %), and the Milky Way between High Pass and Snow Country (35 %). A careful driver keeps 11 of 11 logs, and 90, 82 and 73 of 90 of the milk. Gold was driven on all six.
- L7 (2026-12-24) models/warnings.py hid the module of that name from numpy; it is now models/road_signs.py.
- L8 (2026-12-24) The log had no knock in the sound table, which only the real game showed. A test now asks for a sound of every kind of load. A slosh is heard when a wave turns after a real swing, not when the truck stands on a slope.
- L9 (2026-12-24) Puddles are drawn from a strip along the road, one lookup instead of a loop, and are not part of the road itself: no drive changes. The rainy night at 1440p takes 37 ms, and took 38 ms before.
- L10 (2026-12-24) Final checks: 20 test scripts and the download script pass; the careful driver earns silver or better on all 21 hauls; the fifteen older hauls keep their marks and give the same times and loads as on ee1bdfe; a fresh clone imports without errors; a round in the real renderer shows no warning before it quits. Not tried: a real gamepad.
