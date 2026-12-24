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

## Next
1. Scrap ruins, jungle and frozen regions, each with a train tier.
2. Orbital endgame project supplied by every region. There is no victory condition until then.

## Code map
- `prototypes/region-noise.lua`: where regions are. `nauvis-map-gen.lua`: what generates in them.
- `prototypes/progression.lua`: tech tree and recipe changes.
- `prototypes/remove-planets.lua`, `remove-hazards.lua`: removals.
- `scripts/`: hubs, express railcars, windows, world setup.
