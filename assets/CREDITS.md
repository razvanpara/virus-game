# Imported models

Everything here is CC0 (public domain): free for any use, no credit required. Credit is given anyway.
The files are not the originals. `tools/import_models.gd` merges, recolours and re-rigs them.

| Files | From | Author | Source |
| --- | --- | --- | --- |
| `people/man_*` | Ultimate Modular Men (7 of 11 models) | Quaternius | https://poly.pizza/bundle/Ultimate-Modular-Men-Pack-ZiH8muWqwQ |
| `people/woman_*` | Ultimate Modular Women (3 of 10 models) | Quaternius | https://poly.pizza/bundle/Ultimate-Modular-Women-Pack-aCBDXDdTNN |
| `people/dog.scn`, `people/cat.scn` | Animated Animales Low Poly | Quaternius | https://opengameart.org/content/animated-animales-low-poly |
| `people/rat.res` | Street Rat | Sean Buckley, Poly Haven | https://polyhaven.com/a/street_rat |
| `cars/sedan, hatch, police, taxi` | LowPoly Cars | Quaternius | https://opengameart.org/content/lowpoly-cars |
| `cars/ambulance, van` | LowPoly Public Transport | Quaternius | https://opengameart.org/content/lowpoly-public-transport |
| `world/tree_*`, `world/birch_*` | Low Poly Nature Pack | Quaternius | https://opengameart.org/content/low-poly-nature-pack-1 |
| `world/bench.res` | Painted Wooden Bench | Poly Haven | https://polyhaven.com/a/painted_wooden_bench |
| Parts of `furniture/*` | Furniture Pack 1.0 | Kenney | https://opengameart.org/content/furniture-kit |

Most of `furniture/` (hospital, laboratory, bars, factory, playground, sheds) was modelled for this game in Blender by
`tools/furniture.py`, which also recolours and combines Kenney's chairs, kitchen, beds, sofa, television, radio and books.
Lamps, petrol pumps, stalls, trams, containers and building details are not imported: `scripts/world/kit.gd` makes them.

**Women's pack:** Poly Pizza lists five of its ten models as CC-BY 3.0, although the author's own page
(https://quaternius.com/packs/ultimatemodularwomen.html) gives the whole pack as CC0. Only models marked CC0
in both places are used: Casual, Adventurer and Formal.

## Rebuilding

Furniture: unpack Kenney's kit anywhere, then

    Blender -b --factory-startup -P tools/furniture.py -- <kit>/Models <dir>
    Godot --headless --path . -s tools/pack_furniture.gd -- <dir>

Everything else:

The originals are not in the repository. Put them in a scratch Godot project under the paths at the top of
`tools/import_models.gd` (`p/` for people, `m/` for cars and animals, `n/` for trees and the bench), import it, then run:

    Godot --headless --path <scratch> -s import_models.gd -- <scratch>/out

Copy `car_<kind>.scn` to `assets/cars/<kind>.scn`, `tree_*`, `birch_*` and `bench` to `assets/world/`, and the rest to `assets/people/`.
