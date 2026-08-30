# Hiders vs Seekers

A Roblox horror-themed hide-and-seek game set in an abandoned military camp during a mist outbreak.

## Overview

Players are split into **Hiders** and **Seekers**. Hiders must survive the round while Seekers hunt them down with firearms in a dark, foggy forest camp. The map features a military massacre site, dense forest, and limited visibility due to a toxic mist.

## Game Features

- **ACS Gun System** - Seekers use firearms (fixed USP with flashlight) to hunt hiders
- **Dynamic Fog** - Per-player visibility system; torches and bonfires extend sight range
- **Night Atmosphere** - Dark, misty lighting with atmospheric fog
- **Map Voting** - Players vote for the next map between rounds
- **Ping System** - Periodic player location reveals
- **Admin Commands** - Team switching, round control, testing mode

## Tech Stack

- **Roblox Studio** (Luau)
- **ACS Engine** (gun combat system)
- Custom RoundManager, MapBoundary, DynamicFog scripts

## Repository Structure

```
HidersVsSeekers/
├── docs/           # Game design docs, lore, map plans
├── src/            # Exported Luau scripts
│   ├── ServerScripts/   # Server-side scripts (RoundManager, etc.)
│   ├── ClientScripts/   # Client-side scripts (DynamicFog, etc.)
│   └── GUIs/            # GUI scripts (Announcement, Voting)
├── assets/         # Asset references and lists
└── README.md
```

## Documentation

- [Lore & Story](docs/LORE.md)
- [Map Plan - Chapter 1: Abandoned Camp](docs/MAP_PLAN_CH1.md)
- [Game Mechanics](docs/MECHANICS.md)
- [Asset Wishlist](docs/ASSET_WISHLIST.md)

## Status

Work in progress. Map assets being collected and layout being planned.
