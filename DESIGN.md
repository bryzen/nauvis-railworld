# Nauvis Railworld: design

Space Age on one planet. Every other world becomes a distant region of Nauvis, and trains tie the regions together.

## Decisions
- **Regions replace planets.** One per compass direction, 90 degrees apart, rotated by map seed. Centre about 1,500 tiles out, near edge about 1,000.
- **Geography drives hubs.** Only first-stage raw processing is locked to a region. Everything after that works anywhere.
- **Trains get a strong nudge, not a mandate.** Belts and bots are unchanged.
- **Orbit stays** for space science and a future endgame project. No travel.
- **Never:** enemies, military, spoilage, freezing or heating, lightning.
- **Hubs** are named markers with statistics. They demand nothing.

## Built in 0.1
- Volcanic region, using the Vulcanus terrain generator recentred on the region.
- Volcanic refinery (volcanic ground only): lava to molten metal, tungsten ore to carbide and plate.
- Red-science rail, cheaper track, track crew drones, tungsten train tier, express railcars, hub markers.
- Techs that depend on later regions are hidden.

## Built in 0.2
- Scrap ruins, using the Fulgora generator. No lightning, and no cliffs around the islands.
- Scrap breaker (ruins ground only). Everything after scrap works anywhere.
- Superconducting locomotive, needing products of both regions, and rechargeable charge cells.
- Upgrade step in `scripts/setup.lua` that adds new regions to old saves.

## Built in 0.3
- Jungle, using the Gleba generator. No new locked machine: crops only grow on jungle soil.
- No spoilage and no creatures, so `prototypes/jungle-recipes.lua` replaces both. Jungle pods stand in for pentapod and biter eggs.
- Carbon fiber wagons, needing products of the volcanic region and the jungle.

## Built in 0.4
- Frozen region, using the Aquilo generator. The last region: its frontier tech takes the science of the other three.
- Ammonia works (frozen ground or ice platforms only). Ice no longer melts under machines.
- Fusion locomotive, needing products of all four regions.

## Built in 0.5
- Orbital ring, the way to win. Four quarters, 100 sections each by default, one rocket of parts per section.
- Ring docks (space platform only) run recipes with no product. `scripts/ring.lua` counts finished crafts per force.
- Quarters can be built in any order once researched. Each adds 50% to solar output on Nauvis.

## Next
Balance and polish from actual play.

## Code map
- `prototypes/region-noise.lua`: where regions are. `nauvis-map-gen.lua`: what generates in them.
- `prototypes/progression.lua`: tech tree and recipe changes.
- `prototypes/remove-planets.lua`, `remove-hazards.lua`: removals.
- `prototypes/ring.lua`, `scripts/ring.lua`: the endgame project.
- `scripts/`: hubs, express railcars, windows, world setup.
