# Host: agent guide

Godot **4.7.2** (standard build), **GDScript only**, Forward+, Jolt. Open-world body-hopping game.
The source of truth for design is `Host Game Design Document.md`. `main` is the MVP; `product-1` builds the whole document: four quarters, eight missions, three endings.

## Commands

```bash
./verify.sh                    # the gate: import + 9 test parts, four at a time. Run after every change.
./verify.sh bargains systems   # only some parts
```

If `godot` is not on PATH, `verify.sh` falls back to `/Applications/Godot.app`; override with `GODOT=...`.

```bash
# Look at it: renders staged moments to PNG (needs a display). --only limits the set.
/Applications/Godot.app/Contents/MacOS/Godot --path . res://tools/screenshots.tscn -- --out=/abs/dir --only=street,bar
# Places outside Night Shift: add --tour; names are City.places keys; after_<host id> shows a host changed by a Graft
... res://tools/screenshots.tscn -- --tour --out=/abs/dir --only=selin_front,works_gate
```

Do not use `--check-only --script` on game scripts: autoload names do not resolve there. `verify.sh` catches parse errors.

## Layout

| Path | What |
| --- | --- |
| `scripts/main.gd` | Boot order, title, new game, continue. `scenes/main.tscn` is only this script. |
| `scripts/autoload/game.gd` | Run state (Humanity, Power, Panic, clock, Grafts, relations), `incident()`, save, input map, registry of systems |
| `scripts/autoload/sfx.gd` | All sound, synthesised at start-up |
| `scripts/data/hosts.gd` | Authored content: hosts, Bargains, Grafts, barks, radio, memories, animals |
| `scripts/data/missions.gd` | Story missions 2 to 8 as data; the step keys are documented at the top |
| `scripts/settings.gd` | Player preferences (`user://settings.cfg`), separate from the save |
| `scripts/data/mats.gd` | Shared material and mesh caches. Always go through these. |
| `scripts/world/` | `city.gd` (ground, rivers, bridges, the Hill, navmesh, `places`, portals), `quarter_*.gd` and `confluence.gd` (the rest of the map), `seal.gd` (bridge barriers), `barricade.gd` (checkpoint barriers), `door.gd`, `interactable.gd`, `atmosphere.gd`, `kit.gd` (detailed street things and facades made in code, one mesh each) |
| `scripts/actors/` | `person.gd` (every body and its AI), `figure.gd` (looks, poses), `car.gd` |
| `scripts/player/` | `player.gd` (the virus: infect, eject, dormancy, drive, shoot), `camera_rig.gd` |
| `scripts/systems/` | `night_shift.gd` (mission 1), `story.gd` (missions 2 to 8, endings), `company.gd` (trace, Hunters, drones, Burners), `bargains.gd`, `population.gd` (spawns, Panic effects), `voice.gd` |
| `assets/` | CC0 people, cars, animals, trees and benches, already converted, and `furniture/` made by `tools/furniture.py`. Sources and licences in `assets/CREDITS.md`; converter in `tools/import_models.gd` |
| `scripts/ui/` | `hud.gd` (all UI and modals), `overlay.gd` (drawn markers, minimap) |

## How it fits together

- The player has no body. `Player` drives a `Person`; `possess()` switches, and `Game.host_changed` tells everyone.
- Anything visible goes through `Game.incident(kind, pos, base, culprit)`: it finds witnesses, raises Panic, and starts chases. Police hunt the **body** they saw, so changing bodies unseen loses them.
- Touch odds live in one function, `Person.awareness_rate()`. The HUD ring colour uses the same function, so it never lies.
- Every named location is a key in `City.places`. Routines, Bargain steps and missions refer to keys, not coordinates.
- `Hud.choose()` and `Hud.card()` are awaitable and pause the tree. Tests set `Hud.auto_answer`.

- Two pressures: `Game.panic` (public, falls when you lie low) and `Game.trace` (Meridian, rises when you lie low). `Company` spends trace; `City.QUARTERS[].reach` scales Panic by quarter.
- `Story` runs every open mission at once and saves after each step. A step must be restageable from nothing: `resume()` calls `_enter()` on load.
- Rooms off the street map (basement, apartment, bunker, vault) sit at x = -300 and are reached by `City.portal()`. `Story.route()` turns a goal in one into the stairs that lead there.
- Strains (`Player.STRAINS`) unlock at `Game.STRAIN_STEPS` Power, one of two each time.

### Adding content

- **Mission step:** an entry in `Missions.LIST`, plus a `Story` method if it needs a choice. The bot in the `missions` test part will play it without changes.
- **Host:** entry in `Hosts.NAMED` (needs `spawn`, `routine`, `graft`) plus any new `City.places` keys.
- **Bargain:** entry in `Hosts.BARGAINS`, referenced by the host's `bargain`. Steps use `use` (press) or `stay` (seconds). Special rewards go in `Bargains._advance()`.
- **Aftermath:** give the host an `after` block (keys documented at the top of `hosts.gd`): new job, look, routine, and what they say. `Population` swaps them in an hour after the Graft, out of sight, and on load. A routine step may have `yaw`.
- **Graft effect:** give it an id, then check `Game.has_graft(id)` where it applies.
- **Clothes:** `Figure.OUTFITS` maps a job to an outfit; a look may set `outfit` itself. Colours come from `coat`, `cap`, `hair`, `skin`. A new woman's first name goes in `Figure.WOMEN`, or she gets a man's body.
- **Building:** `_block()` for solid ones, `_enterable()` plus `_inner()` and `_door()` for interiors. `City._dress_buildings()` then hangs balconies, ledges, a parapet and roof clutter on every one, clear of its signs. `flats = false` means pilasters instead of balconies.
- **Furniture:** a piece in `tools/furniture.py` (Blender; run it and `tools/pack_furniture.gd`, commands at the top), placed with `City._furnish(piece, pos, footprint, yaw)`. Model it to fill the footprint, front to +Z.
- **Street thing:** a static function in `Kit` that returns one cached mesh, placed with `City._thing(pos, footprint, mesh)`, which also makes it solid. `Kit.LIT` parts glow.

## Rules and traps

- **Every scripted chase needs an entry in `_test_chases`.** It plays them as a slow player with no healing and fails if health drops under 30.
- A step with `need` can never softlock: `Story._ensure()` spawns a replacement when everybody with that access is dead. Add new tags there.
- Nothing long may hang over a place people walk: from this camera it reads as a beam across the screen. Pipes run low, along walls.
- An awning or roof hides anyone north of it. People the player must see stand south or east of cover.
- Traffic further than 130 m from the player is asleep; people further than 75 m tick at 10 Hz.
- The Hunter must stay escapable: `_tick_hunt` paces it between the host's walk and sprint, it staggers after each blow, and Bite throws it off. The `hunter` test part plays the chase as a slow, walking or cornered player. A bot that plays perfectly proves nothing about fairness.
- Find routes with `City.path()`, never `NavigationServer3D.map_get_path()`: its search limit is smaller than the city, and long walks end short.
- Colliders must be made with `City._solid()` or `_prop()`: they also feed the navmesh. There is no other bake input.
- Cars and `Barricade`s are solid but **not** in the navmesh: they are in `Game.obstacles`, and `Person.steer_around()` walks people round them. Anything solid placed while the game runs must register there too, or people will walk into it forever. Bots in tests steer with the same function.
- Thin uprights (lamps, stall poles) use `City._post()`. Anything lower than 1.3 m stops bodies but not sight.
- People are soft to each other (`around_people()`), so nobody can be trapped by a crowd.
- Imported models carry their colours in the vertices: `shaders/paint.gdshader` explains the slots. Tint with `set_instance_shader_parameter("slot1", colour)`, never with a new material. `Kit` meshes use the same material. People and animals use `Mats.living()`, which adds a faint outline at night.
- `Kit.CELL` and the window grid in `shaders/facade.gdshader` must match, or ledges miss their windows. Anything added to a building goes in its `meshes` with `Mats.detail()`, so it fades with the walls.
- `Figure.animate()` steps the walk cycle itself (the player is in manual mode), so people who are not ticked cost nothing. Poses are limb directions in `Figure.LIMBS`, laid over the clip.
- `Car._wheels` order is left front, left rear, right front, right rear.
- Everything moves on y = 0. No gravity, no slopes.
- The camera yaw is locked and looks north-west, so **only south and east faces are ever visible**. Put signs there.
- The basement is at x = -300, off the street map. Use `City.in_basement()`.
- Rats pass under doors and through 0.6 m gaps. Humans need 1.6 m or more to path through.
- `Engine.time_scale` drops during ejection. Divide by it for anything that must run in real time.
- Never save over the player's file from tests or tools: set `Game.save_path` or `Game.save_enabled`.
- Any text naming a Graft's cost appears **after** the choice. The design forbids warning the player.
- Driving is relative to the car: `accelerate`, `brake` (reverses once stopped), `steer_left`, `steer_right`, `handbrake`. R2 is also `fire`, so `Player._trigger_down` stops a shot when you get out with the gas held.
- Input actions are defined in `Game._setup_input()`, not in Project Settings.
- Target machine is an 8 GB M1 Air. Reuse materials, no new shadow-casting lights.

## Decisions the design left open

- Driving has its own controls (gas, brake, steer), at the owner's request. This overrides the document's "same scheme on foot and in vehicles".
- 3 Graft slots, 4 after Red Dawn. Touch 2 s, bite 1 s, coughing range 6 m. Grafts exist for named hosts only.
- Dormancy: usually a rat. Above 25 Humanity there is a rising chance of a dog, cat or pigeon; above 80, rarely a dying human. It costs 3 to 16 hours.
- Strains: Cough or Quiet Fever (30 Power), Blood or Long Fever (50), Echo or Predator (70).
- Subjects 1 to 9 died, 10 to 16 are Hunters, 17 is Ines, 18 to 29 are Burners, 30 was a schoolteacher who now wears Kemal's body.
- Sealed bridges open for police, medical and government bodies, for rats and cats, and after Pavel's or Dragan's Bargain. Sewers (Luka) and the ferry (Nikos) go around them.
- An ending returns to the title with the choice still open, so all three can be seen from one save.

## Not built

Aftermaths for hosts other than Tomasz, Haddad, Dragan, Ivanov and Pavel (the rest keep their old routine after a Graft), per-quarter Panic meters (one city meter, scaled by quarter), a playable metro and trams, Dubois and Rusev as scenes of their own (Dubois is a host, Rusev is only named), voice recordings, export presets.
