# Runaway Rind

Haul cheese, eggs, live goats, long logs and an open vat of milk over the Alps in a tired dairy truck.
Nothing is tied down.
Drive carefully and everything arrives. For gold you have to take the hills fast enough to fly, and land
well enough to have something left in the bed.

Twenty-one hauls in seven regions, each region harder than the one before: from a summer pasture at
noon to a snowstorm at midnight, by headlight, over logs, ice and mud, past cows that watch you go by,
and across bridges with the middle missing. A village waits at the end of each.

**Web page:** [runaway-rind.juancasanueva.com](https://runaway-rind.juancasanueva.com)

An original game made with Godot 4.8 and Blender 5.3, for Linux, Windows, macOS, iPhone and iPad.

![Six of the twenty-one hauls: pasture at dusk, woods and pass at dawn, moonlight, snow, and a snowstorm at night](docs/hauls.jpg)

## Play

After downloading the game, import its assets once. This takes a while, because every texture is made for
desktops and for phones:

```
godot --headless --path . --import
```

Then start it:

```
godot --path .
```

| | Keyboard | Gamepad |
|---|---|---|
| Drive; in the air it lifts the nose | → or D | RT |
| Brake, reverse; in the air it lowers the nose | ← or A | LT |
| Lean the truck back, forward | ↑ ↓ or W S | Left stick |
| Horn | H | B |
| Side or chase camera | C | Y |
| Start again | R | X |
| Ghost on or off | G | LB |
| Skip the slow motion | Enter | A |
| Pause | Esc or P | Start |
| Sound, full screen | M, F11 | |

In the menu, left and right change the region. Every haul is open from the start. The tip of a sign
tells how hard the road is, as on real Alpine signs: yellow, then white-red-white, then
white-blue-white.

The clock starts when you first touch the pedal. Gold needs nine tenths of the load within the time
shown; silver needs seven tenths, bronze a third.

To land a jump:

1. Take the foot off the gas at the top of the hill.
2. The truck follows the curve of its flight. Lean it until it lies like the slope it is going to land on.
3. Give gas again when the wheels are down.

On your first drives the game tells you all this at the moment it matters, and slows time down while you learn
to lean. Each tip goes away once you have done what it says a few times. **Settings** turns them off, or on again.

![Two tips: a sign on the road where to let go of the gas, and two lines that show how the truck lies and how the road does](docs/tips.jpg)

The engine is much stronger than the hills allow. Whoever holds the gas all the way comes down so hard that
the springs hit their stops, and every such crash throws part of the load off the truck. The display counts how
far and how long you fly, and the delivery note keeps the longest flight.

![Two jumps: over a hill in the summer pasture, and down a snowy slope with everything still aboard](docs/air.jpg)

What is in the bed changes how to drive:

| Load | What to watch |
|---|---|
| Cheese and churns | Only what falls off is lost |
| Eggs | A hard landing breaks them, even if they stay in the truck |
| Goats | Bumps frighten them, and a frightened goat jumps out. The bar under each one shows its fear; drive smoothly and it calms down. They do not like the horn |
| Logs | They stick out over the open tailgate, and creep back with every bump and on every climb. The bar under each one shows how far. Take hills with a run-up, and brake gently now and then to send them forward |
| Milk | It has no lid. It leans when you brake, and short waves in the road rock it until it runs over. Let the truck roll over the hills instead of braking. The display shows it as it moves, and the litres that are left |

![A frightened goat jumping down from the truck, and crates of eggs after a hard landing](docs/loads.jpg)

![Logs over the open tailgate through a puddle, and milk running over the edge of its vat after hard braking](docs/freight.jpg)

Your best delivery of every haul is kept, and drives along the next time as a truck you can see
through. The display tells how far ahead of it or behind it you are. Best means best paid: first the
load, then the time.

![Behind the ghost of the best run, on a pasture at dusk and up an icy slope by moonlight](docs/ghost.jpg)

When a haul is lost, or three pieces or more go at once, the worst moment is shown again in slow
motion before the delivery note. After that, or after a smaller loss, "Watch it again" shows it as
often as you like.

![Two moments in slow motion: the truck falling through a broken bridge, and goats jumping out by moonlight](docs/replay.jpg)

Red triangles beside the road warn of what comes next:

| Sign | What to do |
|---|---|
| Logs | Cross them slowly, or the load jumps |
| Sagging bridge | Let the truck roll through slowly |
| Broken bridge | Reach the speed on the blue plate before the edge |
| Ice | Brake before it, not on it |
| Mud | Keep your foot down: it holds the wheels back and gives them little grip |
| Windsock | Gusts cross the bridge. Wait while the windsock stands out, and cross in the lull |

![Cows beside the road at dusk, mud in the rain, a windsock at a bridge, and the village at night in the snow](docs/world.jpg)

The people of the village come out to see what you bring. They cheer a load that is worth a medal, and
the church bell rings for it.

The driver minds his load. He looks back when something falls, holds his head when it is a lot, and
waves when he delivers. Hard landings shake him, the picture and the gamepad.

![The driver looking back at his load, holding his head, and waving after a good delivery](docs/driver.jpg)

There is a tune for the day, one for the night and one for snow. It falls quiet when something is
lost, and waits when you do.

**Settings** in the menu has five signs, and remembers them:

| Sign | What it changes |
|---|---|
| Picture | How many pixels are worked out before the picture is scaled up to your window: *Light* for integrated graphics that struggle, *Balanced* for recent ones, and *Full* for a real graphics card |
| Sound | Everything you hear |
| Music | Only the music |
| Shaking | The shaking picture, and the vibration of the gamepad |
| Tips | The tips for new drivers, from the beginning or not at all |

**Logbook** in the menu adds up all your hauls: how many you delivered, lost or gave up, how far you drove
and flew, and everything that was lost on the way, down to the litre. Behind it are twelve **badges** for
things worth trying, from a herd that never got frightened to a hundred goats that did. The delivery note
tells when you win one.

![The page of badges, three of them won, and a delivery note with two new ones](docs/badges.jpg)

After the last haul, "The Way Home" takes the truck back at sunset, with nothing aboard but a goat who would
not get off, while everything you delivered, lost and won passes by once more. From then on the logbook has a
sign that shows it again.

![Four moments of the way home: pulling away into the sunset, what was lost, what was won, and the village waving the truck in](docs/home.jpg)

**About** in the menu tells who made what, and holds the licenses of everything in the game and the way to its [privacy policy](https://runaway-rind.juancasanueva.com/privacy).

## How it is put together

| Folder | What is there |
|---|---|
| `route/` | The road as a function of distance, the land around it, its mesh and collision, bridges |
| `truck/` | Four cast wheels, engine and gearbox, what you see of them, the driver, the water and dust off the wheels, and the ghost of the best run |
| `cargo/` | The load, what counts as lost, eggs that break, goats that jump, logs that creep and milk that rocks |
| `haul/` | The twenty-one deliveries, their rules, the tips for new drivers, the closing scene, the recording and replay of runs, the logbook, the badges, the cameras, the gamepad's vibration, and the game flow |
| `scenery/` | Light, sky, ground, mountains, plants, rain and its puddles, snow and wind, cows, birds, the village, and their shaders |
| `view/` | Signs, delivery note, the controls on a touch screen, the logbook, badges and About pages, the pages of the closing scene and the display while driving |
| `sound/` | Every sound, the music, and the mix |
| `models/` | Scripts that build the models in Blender and the mountains in numpy |
| `tools/` | Sound synthesis, the scores of the music, automatic screenshots, cost measurements, the app icon, the release scripts, the one for iPhone and iPad, and the pictures and videos for the App Store |
| `tests/` | Headless checks |

A haul is a list of sections in `haul/hauls.gd` (`run`, `hill`, `whoops`, `hollow`, `kicker`, `gap`,
`steps`, `logs`, `jump`, `ice`, `mud`) with a landscape, an hour of the day and a load, so a new road
is a few lines of data. A `gap` with `wind` gets gusts; `cows` lists where some stand beside the road to look at, and `rain` and
`snowfall` say how hard it falls. What is met on the road is the same in every try. A jump needs a downhill `run` of at least 20 m before it; a check makes sure.
Loads are lists of places in the bed, in `LOADS` of `cargo/cargo.gd`.

## Check

```
for t in route_profile manifest drivetrain springs cargo timber milk track reel replay driver impact music cows birds weather gusts village haul lessons logbook badges homeward world menu touch; do
  godot --headless --fixed-fps 120 -s tests/$t.gd
done
for haul in $(seq 0 20); do godot --headless --fixed-fps 120 -s tests/drive.gd -- $haul; done
python3 tests/fetch.py   # the asset download script, offline
```

`tests/drive.gd` drives a whole haul by itself. A word after the number of the haul changes the driver:

| Word | How it drives | What has to come out |
|---|---|---|
| none | Carefully | Silver or better |
| `flying` | Fast, and lands its jumps well | Gold |
| `clumsy` | Faster still, and corrects too late in the air | No gold |
| `reckless` | Never lets go of the gas | No medal at all |
| `badges` | As it takes; picks its own hauls | Every badge that takes skill on a single haul |

Leave out the number to drive all of them, which takes a while.

## Release

```
ASC_KEY_PATH=~/.private_keys/AuthKey_XXXXXXXXXX.p8 ASC_KEY_ID=XXXXXXXXXX ASC_ISSUER_ID=<issuer-uuid> \
  tools/release.sh
```

This runs on a Mac and builds the committed state of the game for Linux, Windows and macOS. The Mac app is signed
with a Developer ID and notarized by Apple, which needs an App Store Connect API key. The packages and their
checksums end up in `build/v<version>/`. The first run downloads the export templates and imports everything, which
takes a while; later ones reuse both. `tools/release.sh --unsigned` leaves the Mac package out, needs no
key, and writes to `build/v<version>-unsigned/`.

Before it, raise `config/version` in `project.godot`, and commit. After it, tag that commit and upload the packages:

```
git tag -a v1.0.1 -m "Runaway Rind v1.0.1" && git push origin v1.0.1
gh release create v1.0.1 --verify-tag --title "Runaway Rind v1.0.1" --notes-file notes.md build/v1.0.1/*
```

The icons are pictures of the game itself. After a change to `tools/icon.gd`, `godot -s tools/icon.gd -- .` takes them
again: `docs/icon.png` for iPhone and iPad, `docs/icon_macos.png`, and `view/icon.png` for Windows, Linux and the window.

Files the game reads as they are, like the licenses and the heights of the mountains, are only in a build when
`include_filter` in `export_presets.cfg` names them. A new one goes there, for all four platforms, and in `RAW` of
`tools/build.sh`, which checks it.

## iPhone and iPad

```
tools/ios.sh
```

This makes an Xcode project of the committed state of the game, `build/ios/RunawayRind.xcodeproj`. It needs a Mac with
Xcode, shares the imported assets and export templates with `tools/release.sh`, and needs no credentials. Every run
replaces the project, so changes made in Xcode are lost.

1. Open the project. Under **Signing & Capabilities** of the app, check the team and the bundle ID.
2. Choose a connected iPhone or iPad with Developer Mode on, and **Product → Run**.

The game is the same one, with these differences:

| | iPhone and iPad |
|---|---|
| Right thumb | Gas and brake |
| Left thumb | Lean the truck back and forward, horn |
| Upper right | Pause, camera, start again, and the ghost once there is a best run |
| Picture | Godot's Mobile renderer, scaled up by MetalFX. Plain haze stands in for the mist, and there is no screen-space shade, whatever the **Picture** sign says |
| Shaking | A phone vibrates at hard landings and when something falls. An iPad has nothing to vibrate with |
| Leaving the app | Pauses the haul |

A keyboard or a gamepad works as well: the buttons on the screen go away when it is used, and come back at the next touch.

To see all this on a desktop, start the game with `godot --path . --rendering-method mobile -- --touch`. A mouse can press the signs,
but the pedals need a touch screen. `tools/play.gd` takes pictures of it in the shape of any device. The simulator does
not work: Godot 4.8 has no Mobile renderer for it.

The pictures and videos for the App Store are the game driving by itself, on the roads and at the moments that
`tools/store.json` names. The text of the listing is in `docs/app-store.md`. With Pillow, ffmpeg and `build/src` from
one of the release scripts:

```
python3 tools/store.py film                # the takes, about 4 GB
python3 tools/store.py pictures            # build/app-store/screenshots
python3 tools/store.py preview             # build/app-store/previews
python3 tools/store.py check               # all of it, and the text, against Apple's limits
```

No two takes are quite the same, so look at the results after filming again.

## Rebuild the assets

The finished assets are in the repository, so this is only needed after changing a script.

```
python3 tools/sounds.py                    # sound/*.ogg
python3 tools/music.py                     # sound/ride_*.ogg
cd models && OUT=source python3 fetch.py model boulder_01 2k   # one scan, see the list below
bash models/textures.sh                    # scans and bakes to game textures
cd models && python3 massif.py             # mountains
```

`models/*.py` files that begin with "Blender payload" run inside Blender, after `kit.py`; the first line
of each says what else it needs.
Before both goes one line that tells where the project is: `REPO = "/path/to/godot-truck/"`.

## Credits

Photographs, scans and skies are from [Poly Haven](https://polyhaven.com) under CC0:
Rocky Trail, Forrest Ground 01, Forest Ground 04, Mossy Rock, Gray Rocks, Snow 02, Pine Bark,
Weathered Planks, Stacked Stone Wall, Fir Sapling Medium, Fern 02,
Dandelion 01, Periwinkle Plant, Rock Moss Set 01 and 02, Boulder 01, Rock Face 02, Tree Stump 01,
Kloofendal 48d and 38d Partly Cloudy, Table Mountain 2, Belfast Sunset, Qwantani Dawn,
Qwantani Moon Noon, and Snow Field 2.

Lettering is [Barlow Condensed](https://github.com/jpt/barlow) by The Barlow Project Authors,
under the SIL Open Font License (`view/fonts/OFL.txt`).

The truck, driver, cargo, animals, village and its people, bridges, signs, gantry, trees, mountains, music
and all sounds were made for this game.

## License

The game is free to use, change and share under the [MIT License](LICENSE): the code, and everything listed
above as made for it. Keep the copyright notice with your copy. What is from Poly Haven stays CC0, and
Barlow Condensed stays under the SIL Open Font License.
