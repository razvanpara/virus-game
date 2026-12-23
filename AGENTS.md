# Host: agent guide

Godot **4.7.2** (standard build), **GDScript only**, Forward+, Jolt. Open-world body-hopping game.
The source of truth for design is `Host Game Design Document.md`. This repo implements its **MVP plan** section.

## Commands

```bash
./verify.sh                    # the gate: import + 5 test parts in parallel, ~15 s. Run after every change.
./verify.sh bargains systems   # only some parts
```

If `godot` is not on PATH, `verify.sh` falls back to `/Applications/Godot.app`; override with `GODOT=...`.

```bash
# Look at it: renders staged moments to PNG (needs a display). --only limits the set.
/Applications/Godot.app/Contents/MacOS/Godot --path . res://tools/screenshots.tscn -- --out=/abs/dir --only=street,bar
```

Do not use `--check-only --script` on game scripts: autoload names do not resolve there. `verify.sh` catches parse errors.

## Layout

| Path | What |
| --- | --- |
| `scripts/main.gd` | Boot order, title, new game, continue. `scenes/main.tscn` is only this script. |
| `scripts/autoload/game.gd` | Run state (Humanity, Power, Panic, clock, Grafts, relations), `incident()`, save, input map, registry of systems |
| `scripts/autoload/sfx.gd` | All sound, synthesised at start-up |
| `scripts/data/hosts.gd` | **All authored content**: hosts, Bargains, Grafts, barks, radio, memories |
| `scripts/data/mats.gd` | Shared material and mesh caches. Always go through these. |
| `scripts/world/` | `city.gd` (geometry, navmesh, named places), `door.gd`, `interactable.gd`, `atmosphere.gd` |
| `scripts/actors/` | `person.gd` (every body and its AI), `figure.gd` (looks, poses), `car.gd` |
| `scripts/player/` | `player.gd` (the virus: infect, eject, dormancy, drive, shoot), `camera_rig.gd` |
| `scripts/systems/` | `night_shift.gd`, `bargains.gd`, `population.gd` (spawns, Panic effects), `voice.gd` |
| `scripts/ui/` | `hud.gd` (all UI and modals), `overlay.gd` (drawn markers, minimap) |

## How it fits together

- The player has no body. `Player` drives a `Person`; `possess()` switches, and `Game.host_changed` tells everyone.
- Anything visible goes through `Game.incident(kind, pos, base, culprit)`: it finds witnesses, raises Panic, and starts chases. Police hunt the **body** they saw, so changing bodies unseen loses them.
- Touch odds live in one function, `Person.awareness_rate()`. The HUD ring colour uses the same function, so it never lies.
- Every named location is a key in `City.places`. Routines, Bargain steps and missions refer to keys, not coordinates.
- `Hud.choose()` and `Hud.card()` are awaitable and pause the tree. Tests set `Hud.auto_answer`.

### Adding content

- **Host:** entry in `Hosts.NAMED` (needs `spawn`, `routine`, `graft`) plus any new `City.places` keys.
- **Bargain:** entry in `Hosts.BARGAINS`, referenced by the host's `bargain`. Steps use `use` (press) or `stay` (seconds). Special rewards go in `Bargains._advance()`.
- **Graft effect:** give it an id, then check `Game.has_graft(id)` where it applies.
- **Building:** `_block()` for solid ones, `_enterable()` plus `_inner()` and `_door()` for interiors.

## Rules and traps

- The Hunter must stay escapable: `_tick_hunt` paces it between the host's walk and sprint, it staggers after each blow, and Bite throws it off. The `hunter` test part plays the chase as a slow, walking or cornered player. A bot that plays perfectly proves nothing about fairness.
- Colliders must be made with `City._solid()` or `_prop()`: they also feed the navmesh. There is no other bake input.
- Everything moves on y = 0. No gravity, no slopes.
- The camera yaw is locked and looks north-west, so **only south and east faces are ever visible**. Put signs there.
- The basement is at x = -300, off the street map. Use `City.in_basement()`.
- Rats pass under doors and through 0.6 m gaps. Humans need 1.6 m or more to path through.
- `Engine.time_scale` drops during ejection. Divide by it for anything that must run in real time.
- Never save over the player's file from tests or tools: set `Game.save_path` or `Game.save_enabled`.
- Any text naming a Graft's cost appears **after** the choice. The design forbids warning the player.
- Input actions are defined in `Game._setup_input()`, not in Project Settings.
- Target machine is an 8 GB M1 Air. Reuse materials, no new shadow-casting lights.

## Decisions the design left open

3 Graft slots, fixed. Touch 2 s, bite 1 s, coughing range 6 m. Dormancy is always a rat. A save starts you as a rat by the payphone. Grafts exist for named hosts only; strangers are left clean automatically.

## Not built (outside the MVP)

Dormancy time skip, other quarters and story missions, the Company beyond one scripted Hunter, Panic 4 to 6, cough and blood infection, language Grafts, pigeon and dog bodies.
