# Runaway Rind on iPhone and iPad
Objective: the same game, from the same repository and Godot project, playable by touch on iPhone and iPad.
Branch `feature/ios-port`, on top of `build/desktop-release` (188a982). Delivery: ask-on-risk. Tests: `godot --headless --fixed-fps 120 -s tests/<name>.gd`.

## Specs
S1. "I would like to also have this game for iOS (iPhone and iPad) like we did with the granny3d game". One repository, one Godot project, one codebase; an Xcode project for both device families, landscape in both directions, generated from an export preset. Not published, as in that port.
S2. iOS draws with the Mobile renderer; desktop keeps Forward+ and looks as before. Every haul has to be readable on it: no missing textures, no blown out sky, no shader errors.
S3. A haul can be driven from start to end by touch alone: gas, brake, lean back, lean forward, horn, camera, start again, ghost, pause, and leaving a film or the closing scene early. Two thumbs work at once, and nothing stays pressed after a pause, a cancelled touch, or leaving the app.
S4. Menus work by touch: signs large enough for a thumb, licenses that scroll with a finger, no sign that quits the app. Nothing that matters lies under the notch, the rounded corners or the home indicator, at phone and tablet shapes.
S5. The tips and hints name the touch controls while the game is played by touch, and the keyboard or gamepad when those are used, also on an iPad.
S6. Leaving the app pauses the haul and loses no progress. Hard landings are felt on an iPhone, unless "Shaking" is off.
S7. Keyboard, mouse and gamepad on desktop work as before.
S8. A script and the README tell how to make the Xcode project, with the corrections Godot's export needs (as in Granny's docs/ios.md).

Assumptions: bundle id `com.github.juancasanueva.runawayrind.ios`, after Granny's pattern; team Z3S5JK8E38, as committed there; version 1.0.0; an app icon is needed, since iOS has no default one.

## Tasks
T1 [S1,S2] Export preset, mobile renderer and textures, app icon: inline, done (d747ee5, picture settings in e41f5d9 and b9051b4).
T2 [S3,S5,S7] Touch controls and the words that go with them: inline, done (e41f5d9, 7235d2e).
T3 [S4,S7] Menus and display for thumbs and safe areas: inline, done (e41f5d9, 7235d2e).
T4 [S6] Leaving the app, and vibration: inline, done (e41f5d9).
T5 [S1,S8] Xcode project script, documentation, device build: inline, done (d747ee5).
T6 [S1-S8] Independent verification (risk items 3 and 5: shared input and display code, export and release): verifier, done on b9051b4; its findings are fixed in 7235d2e.

## Log
L1. 2026-12-26, the user: "I would like to also have this game for iOS (iPhone and iPad) like we did with the granny3d game"
L2. Granny's port (docs/ios.md and odd/tasks/ios-port.md there) is the model: same project, Mobile renderer on iOS, touch layer, `--touch` preview on desktop, project-only export, three corrections in Xcode after each export. Its simulator check needed a self-built ARM64 engine library, because the official one is x86_64 only, and the Compatibility renderer. Here the Mobile renderer is checked on the Mac instead, and the device library with an Xcode build.
L3. No writer reason applies: the units share haul/main.gd and view/hud.gd, so the parent writes inline.
L4. Checks of T1-T5: every test and all 21 automatic drives pass, except `timber` (0.23 m and not 0.08), which fails at 188a982 as well. "Resources still in use at exit" is printed at 188a982 too. tests/touch.gd was written before the code, but never seen failing without it. An unsigned Release build for a generic iOS device succeeds. The exported iOS pack draws all 21 hauls with the Mobile renderer of the Mac. The Linux and macOS packs are identical and hold desktop textures only.
L5. Verifier on b9051b4: S1, S2, S3, S6, S7 and S8 pass, S4 and S5 in part. Found: signs of a pause and after a haul 69 units tall on 16:9 phones and iPads; no hint how to skip a film after a change from touch to keys; the licenses always asked for a finger, and slid on under a finger at rest; on a phone the pedals covered the road; a notch that iOS reports late would be missed. Each got a check in tests/touch.gd that failed first (24 failures), then passed (570 checks) with 7235d2e. The view of a phone is raised by a tenth of its height for the pedals; on steep descents they still cover some of the road far ahead.
L6. Left out on purpose: curl's exit code 22 is no longer excused when templates are downloaded. The verifier damaged a download and it was fetched again all the same.
L7. Not verified: anything on a real iPhone or iPad (feel, frame rate, heat, vibration, real safe areas, signing). None was connected, and the simulator has no Mobile renderer.
L8. Native review (risk, resilience, reliability) of the final tree without the imported textures, which are too large for it: approved and acknowledged, no blocking finding. Its two suggestions are now checks in tests/touch.gd: the signs as they come up after a haul, and the button for the ghost on every shape (658 checks pass).
L9. Next: the user runs it on an iPhone and an iPad from Xcode, and decides about pushing and merging `build/desktop-release` and this branch.
