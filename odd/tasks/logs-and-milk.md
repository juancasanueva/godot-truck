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
- T1. Logs: physics, open tailgate, film, tests (S1, S3) — inline — open
- T2. Milk: waves, spilling, weight on the truck, film, tests (S2, S3) — inline — open
- T3. Models: logs, folded tailgate with chains, copper vat, milk surface and drops (S1, S2, S7) — inline — open
- T4. Display, delivery note, sounds, driver (S6, S7) — inline — open
- T5. Two regions with six hauls, tuned with the automatic drivers (S5, S7) — inline — open
- T6. Wetter rain: splashes and puddles that spray (S4) — inline — open
- T7. README, pictures, cost, fresh clone, all tests (S7) — inline — open

## Log
- L1 (2026-12-24) User request: "yes, start with the logs and the milk tank", to the proposal quoted in S1 to S4 and the question "Shall I start with the logs and the milk tank, plus the wetter rain?".
- L2 (2026-12-24) All tasks inline: they share the cargo code, one live Blender, and are judged from renders and drives.
- L3 (2026-12-24) Design. Logs lie loose on the bed with the tailgate folded down, so that hard acceleration uphill lets them slide out and braking sends them forward again. The milk is a one-dimensional wave model in a round vat, whose width changes along the truck; what stands above the rim runs over it. A long tank would lose most of its milk on every slope, a round one of 1.6 m does not.
