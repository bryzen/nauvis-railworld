# Nauvis Railworld

A Factorio 2.1 Space Age mod where you never leave the starting planet. The other planets become distant regions of Nauvis, and trains tie them together into one network of cities that trade with your home base.

There are no enemies and no military items. Nothing spoils, and nothing freezes or needs heating.

## Regions

Each region lies in its own compass direction, about 1,500 tiles from the start by default. The directions depend on the map seed. Raw materials, regional science and a few signature products are made in their own region. Everything else can be built anywhere.

| Region | Based on | What you go there for |
|---|---|---|
| Volcanic | Vulcanus | Lava, tungsten, calcite, sulfuric acid |
| Scrap ruins | Fulgora | Scrap, holmium, heavy oil |
| Jungle | Gleba | Yumako, jellynut and everything grown from them |
| Frozen | Aquilo | Ammonia, lithium, fluorine, oil |

## Cities

Build a city hub in a region and it becomes a city: it uses up goods from home, and sends finished products back.

- Trains unload into the hub, which keeps room for each good it needs.
- A supplied city grows through five levels. Each level adds 10% productivity to that region's own recipes, and more buildings.
- Higher levels also ask for goods from other regions.
- If supplies run short, growth and the bonus pause. A city never shrinks, and keeps its level if you move its hub.
- The trade window shows what every city needs, lacks and ships.

| City | Needs from home | Later also needs | Makes |
|---|---|---|---|
| Volcanic | Water barrels, plastic, electronic circuits | Advanced circuits, superconductors, carbon fiber | Volcanic science, tungsten, foundries, big mining drills |
| Scrap ruins | Plastic, copper plates, steel | Electric engines, tungsten plate, bioflux | Electromagnetic science, superconductors, electromagnetic plants |
| Jungle | Steel, concrete, electronic circuits | Advanced circuits, tungsten carbide, superconductors | Agricultural science, carbon fiber, bioflux |
| Frozen | Steel, concrete, copper plates | Plastic, carbon fiber, tungsten plate | Cryogenic science, quantum processors, fusion power cells, lithium |

## Trains and hubs

- Rail research comes early, and track is cheaper.
- Track crew drones lay long rail lines for you early in the game.
- Four later train upgrades: tungsten trains, superconducting locomotives, carbon fiber wagons and fusion locomotives.
- Express railcars need no fuel and carry you between hubs.
- Hub markers name an area and track what it makes, receives and ships.

## Endgame

Build a ring around Nauvis. Each quarter uses parts from one region, launched by rocket and assembled on a space platform. Every finished quarter raises solar power on Nauvis, and completing all four wins the game.

## Controls

| Keys | Action |
|---|---|
| Ctrl + Shift + E | Call an express railcar |
| Ctrl + Shift + H | Open the hub directory |
| Ctrl + Shift + T | Open the city trade window |
| Ctrl + Shift + O | Open the orbital ring progress window |

Each one also has a toolbar button, and becomes available with its research.

## Install

You need Factorio 2.1 with the Space Age expansion. The mod isn't on the mod portal.

1. Download this repository (**Code > Download ZIP**) and unzip it.
2. Copy the inner `nauvis-railworld` folder, the one that contains `info.json`, into your Factorio mods folder. On Windows that is `%APPDATA%\Factorio\mods`.
3. Start Factorio, enable the mod and start a new game.

Use a new game, not an existing Space Age save: the mod removes the other planets.

## Settings

- **Region distance** and **Region radius** (startup): set these before starting a game, and don't change them for an existing save.
- **Hub radius** (per map): how far a hub marker reaches.
- **City demand** (per map): how much cities use up. The default is 100%.
- **Orbital ring sections per quarter** (per map): how big the endgame project is. The default is 100.

## Status

All regions and the endgame are playable, but the balance hasn't been tested in a full playthrough yet. [DESIGN.md](DESIGN.md) explains the design and the code layout, and the [changelog](nauvis-railworld/changelog.txt) lists what each version added.

## License

[MIT](LICENSE). Factorio and its graphics belong to Wube Software. This mod refers to the game's own files and doesn't include them.
