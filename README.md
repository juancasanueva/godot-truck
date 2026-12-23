# Runaway Rind

Haul ten cheese wheels and four milk churns down an alpine pass in a tired dairy truck. Nothing is
tied down. Drive carefully and everything arrives; drive fast and you will be paid for the time,
if there is anything left in the bed.

An original game made with Godot 4.8 (Forward+) and Blender 5.3.

![The three hauls, from the side and from behind](docs/hauls.jpg)

## Play

After downloading the game, import its assets once. This takes a couple of minutes:

```
godot --headless --path . --import
```

Then start it:

```
godot --path .
```

| | Keyboard | Gamepad |
|---|---|---|
| Drive | → or D | RT |
| Brake, reverse | ← or A | LT |
| Lean the truck back, forward | ↑ ↓ or W S | Left stick |
| Side or chase camera | C | Y |
| Start again | R | X |
| Pause | Esc or P | Start |
| Sound, full screen | M, F11 | |

The clock starts when you first touch the pedal. Gold needs 13 of the 14 pieces within the time
shown; silver needs 10, bronze 5.

**Picture** in the menu changes how many pixels are worked out before the picture is scaled up
to your window: *Light* for integrated graphics that struggle, *Balanced* for recent ones, and
*Full* for a real graphics card.

## How it is put together

| Folder | What is there |
|---|---|
| `route/` | The road as a function of distance, the land around it, its mesh and collision, bridges |
| `truck/` | Four cast wheels, engine and gearbox, and what you see of them |
| `cargo/` | The load, and what counts as lost |
| `haul/` | The three deliveries, their rules, the cameras, and the game flow |
| `scenery/` | Light, sky, ground, mountains, plants, and their shaders |
| `view/` | Signs, delivery note and the display while driving |
| `sound/` | Every sound, and the mix |
| `models/` | Scripts that build the models in Blender and the mountains in numpy |
| `tools/` | Sound synthesis, automatic screenshots, and cost measurements |
| `tests/` | Headless checks |

A haul is a list of sections in `haul/hauls.gd` (`run`, `whoops`, `hollow`, `kicker`, `gap`,
`steps`), so a new road is a few lines of data.

## Check

```
for t in route_profile manifest drivetrain haul; do
  godot --headless --fixed-fps 120 -s tests/$t.gd
done
for haul in 0 1 2; do godot --headless --fixed-fps 120 -s tests/drive.gd -- $haul; done
python3 tests/fetch.py   # the asset download script, offline
```

`tests/drive.gd` drives a whole haul by itself. A careful driver must arrive with a full load on
every road.

## Rebuild the assets

The finished assets are in the repository, so this is only needed after changing a script.

```
python3 tools/sounds.py                    # sound/*.ogg
cd models && OUT=source python3 fetch.py model boulder_01 2k   # one scan, see the list below
bash models/textures.sh                    # scans and bakes to game textures
cd models && python3 massif.py             # mountains
```

`models/*.py` files that begin with "Blender payload" run inside Blender, after `kit.py`.

## Credits

Photographs, scans and skies are from [Poly Haven](https://polyhaven.com) under CC0:
Rocky Trail, Forrest Ground 01, Forest Ground 04, Mossy Rock, Gray Rocks, Snow 02, Pine Bark,
Weathered Planks, Fir Sapling Medium, Fern 02,
Dandelion 01, Periwinkle Plant, Rock Moss Set 01 and 02, Boulder 01, Rock Face 02, Tree Stump 01,
Kloofendal 48d and 38d Partly Cloudy, and Table Mountain 2.

Lettering is [Barlow Condensed](https://github.com/jpt/barlow) by The Barlow Project Authors,
under the SIL Open Font License (`view/fonts/OFL.txt`).

The truck, driver, cargo, bridges, gantry, trees, mountains and all sounds were made for this game.
