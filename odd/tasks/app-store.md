# App Store release of Runaway Rind 1.0.0
Objective: promotional videos, screenshots and everything else the listing needs, then the upload. Branch feature/app-store, from e60f91a.
Delivery: ask-on-risk. Tests: `godot --headless --fixed-fps 120 -s tests/<name>.gd`. Media goes to the git-ignored build/app-store/.

## Specs
S1 "I want to release the iOS version". Uploading, creating the listing and submitting need the user's word at that point.
S2 "I need promotional videos for iphone and ipad". App previews: 15 to 30 s, H.264 High at most level 4.0, at most 30 fps, 10 to 12 Mbps, stereo AAC 256 kbps, at most 500 MB. iPhone 1920x886, iPad 1600x1200.
S3 "and screenshots for iphone and ipad". At most 10 each, no alpha. iPhone 6.9" 2868x1320, iPhone 6.3" 2622x1206, iPad 13" 2752x2064.
Assumptions: landscape, English, real pictures of the game with its touch controls and the renderer of phones, short captions; the same pictures without captions beside them.

## Tasks
T1 [S2,S3] A tool that films the game by itself: inline, done.
T2 [S3] Screenshots: inline, done.
T3 [S2] App previews: inline, done.
T4 [S1] Text of the listing, privacy answers, what is missing for the upload: inline, done; the privacy page is not online.
T5 [S1] Signed archive and upload: waits for the user.

## Log
L1 (2026-12-27) "I want to release the iOS version and I need promotional videos for iphone and ipad, and screenshots for iphone and ipad"
L2 The game does not run in the simulator, so the pictures are taken on the Mac with the Mobile renderer and --touch, as for Granny vs Zombies 3D.
L3 (2026-12-27) Made: 10 screenshots for each of the three sizes, with captions and without, and two app previews of 27.7 s. `tools/store.py check` passes. Loudness -16.2 LUFS, peak -1.5 dBFS. A landing is heard in the frame in which it is seen.
L4 Open: a page for the privacy policy, the record in App Store Connect and whether the name is free there, the signed upload (T5).
