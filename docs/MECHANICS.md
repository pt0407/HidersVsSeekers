# Game Mechanics

## Round Flow

1. **Map Voting** (15s) - Players vote for next map from 4 options
2. **Round Start** - Map loads, teams assigned, players spawn
3. **Round Active** (105s) - Seekers hunt hiders
4. **Ping** (every 30s) - All alive players highlighted for 3s
5. **Round End** - Winners announced, map unloads
6. **Intermission** (10s) - Brief break
7. Back to Map Voting

## Teams

| Team | Role | Loadout |
|------|------|---------|
| Hiders | Survive the timer | Torch (visibility tool) |
| Seekers | Eliminate all hiders | USP pistol with built-in flashlight |
| Spectators | Watch | None |

## Win Conditions

- **Seekers win**: All hiders eliminated
- **Hiders win**: Timer runs out (105 seconds)

## Visibility System (DynamicFog)

- Base visibility: 35 studs (very limited)
- Torch extends visibility
- Bonfire proximity extends visibility
- Seeker gun flashlight cuts through fog
- Per-player (client-side) - each player sees their own fog

## Seeker Mechanics

- Fixed USP weapon (no upgrading)
- Flashlight built into gun (SpotLight on Handle)
- Cannot unequip weapon (forced re-equip)
- Respawn after 3 seconds on death

## Hider Mechanics

- Get a torch for visibility
- Eliminated on death (out for the round)
- Must hide and survive

## Ping System

- Every 30 seconds, all alive players get a Highlight
- Hiders glow green, Seekers glow red
- Lasts 3 seconds
- Broadcasts "PING!" notification

## Map Voting

- 4 map options shown to all players
- 15 second voting period
- Players click to vote (can change vote)
- Live vote counts displayed
- Placeholder maps restart voting if they win
- Abandoned Camp is the only real map currently

## Admin System

- Admins: `pt907`, `ptisaalt`
- Commands via AdminAction RemoteEvent
- Can switch teams, start/stop rounds
- Testing mode bypasses normal round flow

## Testing Mode

- `testingMode = false` by default
- When true: no auto round start, admin-controlled
- Seekers respawn as spectators on death
- Hiders still eliminated on death
