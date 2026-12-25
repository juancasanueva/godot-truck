# A living world — cows, birds, rain and mud, gusts, a village
Objective: the road gets inhabitants and weather that matter to the driver. Branch `feat/living-world` on top of `feat/more-impact`, delivery `ask-on-risk`.
Tests: `XDG_DATA_HOME=$(mktemp -d) godot --headless --path . --fixed-fps 120 -s tests/<name>.gd` (one script per process). Render checks need a Wayland window.

## Specs
- S1. "**A living world.** Cows on the road, birds taking off, rain and mud, wind on the bridges, and a village at the finish."
- S2. (changed, see the last log entry) Cows are decoration: a few stand beside the road of some hauls and watch the truck go by. Nothing can run into them. The horn, H or B on a gamepad, makes the nearest one answer, and frightens goats a little.
- S3. (assumption) Birds sit by the road and take off as the truck comes near. Cows graze on the pastures.
- S4. (assumption) Some hauls are driven in rain. Mud holds the truck back and gives little grip; a sign warns of it.
- S5. (assumption) On some bridges the wind comes in gusts that push the load sideways and frighten goats. A windsock and what the wind carries along show when to go and when to wait.
- S6. (assumption) Every haul ends at a village with houses, a church and people, lit at night and white in winter. The church bell rings for a good delivery.
- S7. (assumption) What is met on the road is the same in every try, and shown as it was in the replay.
- S8. (standing) Playable on the Radeon 860M, original work, existing saves keep working. Hayloft Run, Sawmill Cut and Scree Pass drive as before, so their best runs still count. A careful driver still earns silver on every haul.

## Tasks
- T1. Cows on the road, and the horn (S2, S7) — inline — done, `9013b6a` and `577aefd`
- T2. Birds, and cows on the pastures (S3) — inline — done, `dcf1196`
- T3. Rain and mud (S4) — inline — done, `be5c2aa`
- T4. Gusts on bridges (S5, S7) — inline — done, `53b59f6`
- T5. The village (S6) — inline — done, `8bc3d7b`
- T6. README and a look at everything (S1, S8) — inline — done, the commit that adds this file
- T7. Cows off the road, as decoration (S2, L8) — inline — done, the commit that adds this line

## Log
- L1 (2026-12-24) User request, about two points of my list of ideas, verbatim: "lets do these 2 first: 3. **More impact.** Add camera shake on hard landings, gamepad vibration, and a driver who reacts when cargo falls. The driver just sits there now, and there's no music while you drive. 4. **A living world.** Cows on the road, birds taking off, rain and mud, wind on the bridges, and a village at the finish." The first one is in `odd/tasks/more-impact.md`.
- L2 (2026-12-24) T1. A cow is a kinematic body with a layer of her own (8). One-sided masks do nothing in Godot's Jolt for kinematic bodies, so truck, cargo and goats carry the layer in their masks. Cows and birds are pure functions of the ticks since they set out, which is what lets the replay show them as they were. RED seen for `tests/cows.gd`; 66 checks pass.
- L3 (2026-12-24) T2. Birds keep away at night, in snowfall and in rain. `Planting.taken` keeps trees, rocks and flowers off ground that belongs to somebody. 23 checks in `tests/birds.gd`.
- L4 (2026-12-24) T3. Rain on Owl Hollow and The Wedding Haul, mud on these two and on Corduroy Road. Gold times raised where the road takes longer now, by as much as a hasty automatic driver loses: Milk Round 65, Late Milking 69, Corduroy Road 86, Owl Hollow 92, Broken Span 84, The Wedding Haul 157, Over the Top 165. 22 checks in `tests/weather.gd`.
- L5 (2026-12-24) T4. Gusts come every 11.5 s for 3.6 s, on one bridge each of Broken Span, Blue Ice, The Cornice, Over the Top and Last Bell. A sideways push alone never took a churn out of the bed, so the wind also lifts a little and takes hold above the middle of a piece. Its strength is set per bridge to what the load there can just not stand: a gust in the middle of the bridge costs two to six pieces, a crossing in the lull none. 22 checks in `tests/gusts.gd`.
- L6 (2026-12-24) T5. The same plan of twelve buildings everywhere, white in winter and lit when the lamps are. `RouteGround` levels the land behind the last 48 m of road, more than 3.6 m from its middle. At 2560x1440 the finish takes 18 to 24 ms a frame against 22 to 35 ms on `main`, since houses stand where trees were. 49 checks in `tests/village.gd`.
- L7 (2026-12-24) T6. The textures of the new signs had been imported without mipmaps and compression; now they are like the others. All 18 test scripts pass with no script error in any log. The careful automatic driver earns silver or gold on all fifteen hauls. Hayloft Run, Sawmill Cut and Scree Pass drive exactly as on `main` (56.8, 69.5 and 86.9 s, nothing lost) and keep their marks 3585714412, 3035614509 and 754159402. Best runs of the other hauls that changed start afresh; medals stay. Not tried: a real gamepad, and how the new sounds are to listen to.
- L8 (2026-12-24) User: "I dont like having cows on the road so you can crash with them. Put them on the side of the road as decoration". The cows of Milk Round, Late Milking, Broken Span, Morning Milk and Over the Top now stand 4 to 5 m from the middle of the road, without a body; their sign, the advice to sound the horn, their walk and their collision layer are gone. Pasture cows no longer stand under bridges. On Late Milking the cows had been what stopped a driver who only holds the gas (up to 5 of 10 goats aboard without them), so the flat stretch for braking became a hill and a descent: 0 of 10 from 12 starts now. Gold times without the wait: Milk Round 56, Late Milking 65, Broken Span 89, Morning Milk 55, Over the Top 104. Cows no longer count in `Hauls.mark`.
