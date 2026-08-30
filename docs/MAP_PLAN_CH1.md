# Map Plan - Chapter 1: Abandoned Camp

## Overview

A military camp in a forest that has been overrun by the mist. Soldiers are dead, equipment is scattered, and the forest is dense and dark.

## Layout (Top-Down)

```
          [TREE BORDER - north edge, z ~ -100]
          
    FOREST ZONE NW        FOREST ZONE NE
    (dense trees,         (dense trees,
     bushes, rocks)        bushes, rocks)
    
              [BONFIRE]
              
    ┌─────────────────────────────────┐
    │         CAMP CLEARING            │
    │                                  │
    │   T1    T2      T5 (rotated)     │
    │        [BIG BLOOD PILE]          │
    │   T3    T4      + dead soldiers  │
    │        + rifles on ground        │
    │                                  │
    │   [JEEP1]    [JEEP2]   [JEEP3]   │
    │                                  │
    │   [SANDBAGS]  [SANDBAGS]         │
    │                                  │
    │         [WATCHTOWER]             │
    └─────────────────────────────────┘
    
         [BONFIRE]        [BONFIRE]
         
    FOREST ZONE SW        FOREST ZONE SE
    (dense trees,         (dense trees,
     bushes, rocks)        bushes, rocks)
    
          [TREE BORDER - south edge, z ~ 500]
          
[TREE BORDER - west]              [TREE BORDER - east]
```

## Map Dimensions

- Grass: 750 x 650 studs
- Center: (31, 200)
- Ground Y: 1.0

## Zones

### 1. Tree Border (Map Edge)
Dense tree line around all 4 edges of the map. Prevents players from seeing "outside" and creates a claustrophobic forest feel. No gaps.

### 2. Forest Zones (4 quadrants)
- Dense trees with varied sizes
- Bushes for hiding (no collision - players can walk into them)
- Rocks and fallen logs for cover
- Plants/flowers for ground detail
- Should feel like you're deep in a forest

### 3. Camp Clearing (Center)
The massacre site. Open area with:
- **5 tents** clustered close together (where soldiers lived)
- **9 dead soldiers** scattered around the tents
- **1 big blood pile** in the center of the tent cluster
- **Blood pools** next to each soldier
- **12 rifles** scattered on the ground
- **3 jeeps** parked at angles around the camp
- **1 watchtower** on the east side
- **4 sandbag barricades** for cover
- **3 bonfires** around the camp perimeter

## Hiding Spots

| Spot | Location | Quality |
|------|----------|---------|
| Inside/between tents | Camp center | Good - breaks line of sight |
| Behind sandbags | Camp perimeter | Good - low cover |
| Behind jeeps | Camp center | Medium - visible from above |
| In bushes | Forest zones | Great - invisible if still |
| Behind trees | Forest zones | Good - breaks line of sight |
| Behind rocks | Forest zones | Medium |
| Behind watchtower | East side | Medium |
| In tree border | Map edges | Great - very dark |

## Lighting

- Night atmosphere (02:00 TimeOfDay)
- Misty fog (FogStart 25, FogEnd 90)
- Dark ambient (45, 50, 60)
- Bonfires provide light circles
- Seeker guns have built-in flashlights
- Hiders get torches

## Assets Needed

See [Asset Wishlist](ASSET_WISHLIST.md) for the full list of assets we need to source.
