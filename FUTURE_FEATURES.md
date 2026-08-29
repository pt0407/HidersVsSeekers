# Future Features

## Hider Damage States & Procedural Limping

When a hider is shot, their animation and movement speed change based on how many times they've been hit. Hiders have 120 HP and survive 3 gunshots.

### State 1: Healthy (0 hits)
- Normal idle/walk/run animations
- Full movement speed (16 walk, 32 sprint)

### State 2: Limping (1 hit)
- Switch to limping animation set (custom keyframe animations)
- Movement speed reduced to **0.85x** of normal
  - Walk: ~13.6 (16 * 0.85)
  - Sprint: ~27.2 (32 * 0.85)
- Limping animations: asymmetric leg movement, body lean, reduced stride length
- Could add subtle screen shake or vignette for the injured player

### State 3: Crawling (2 hits)
- Switch to crawling animation set (custom keyframe animations)
- Movement speed reduced to **0.60x** of normal
  - Walk: ~9.6 (16 * 0.60)
  - Sprint: ~19.2 (32 * 0.60)
- Crawling animations: prone position, dragging body forward with arms
- Camera lowered to ground level (first person)
- Possibly leave a blood trail on the ground

### State 4: Dead (3 hits)
- Hider is eliminated
- Corpse ragdoll (or death animation) plays
- Body remains in the world as a corpse
- Blood pool/particles emit from the corpse (bleeding out effect)
- Player is moved to spectators

### Implementation Notes
- Track hit count per hider via `HitCount` IntValue (already exists in ACS_Client.Variaveis)
- On each hit, check hit count and swap animation set + adjust WalkSpeed
- Custom keyframe animations need to be created in Roblox Animation Editor for:
  - `limp_idle`, `limp_walk`, `limp_run`
  - `crawl_idle`, `crawl_walk`, `crawl_run`
  - `death_fall` (corpse pose)
- The HiderAnimations script will need a state machine to swap between animation sets
- Sprint system needs to account for current damage state when calculating speeds

---

## Melee Weapons

Add melee weapons for seekers as a secondary or alternative to guns.

### Abandoned Camp: Axe
- Forest ranger theme — a wood axe makes sense for the setting
- Custom melee animations needed:
  - `melee_idle` (holding axe ready)
  - `melee_swing` (overhead chop / horizontal slash)
  - `melee_inspect` (optional flavor animation)

### Melee Mechanics
- Short range (3-5 studs)
- High damage (enough to kill or severely wound in 1-2 hits)
- Swing cooldown (~1-2 seconds)
- Hit detection via raycast or region3 from the character forward
- Plays swing animation, then checks for hits at the swing's apex frame

### Sharp Melee: Limb Severing

If a player's **killing blow** is dealt by a sharp melee weapon (axe, knife, machete, etc.):

- The limb that was hit last is **severed/decapitated** from the corpse
- The severed limb drops as a physical part with the corpse
- Blood particles emit from the severed stump
- This is a cosmetic gore effect on the corpse only (player is already dead)

### Severing Implementation Notes
- On kill via melee, determine which body part the raycast hit (Head, Torso, LArm, RArm, LLeg, RLeg)
- For R6 characters: detach the Motor6D connecting that limb
  - Head -> "Neck"
  - Left Arm -> "Left Shoulder"
  - Right Arm -> "Right Shoulder"
  - Left Leg -> "Left Hip"
  - Right Leg -> "Right Hip"
- Clone the limb part, set it as unanchored, add blood ParticleEmitter
- Leave the severed limb near the corpse with slight velocity
- Add a blood decal/particle at the stump on the torso
- Only applies to the killing blow (last hit), not every melee hit

### Melee Weapon Data Structure
```
MeleeWeapon = {
    Name = "Axe",
    Damage = 80,           -- high damage, 1-2 hit kill
    Range = 5,             -- studs
    SwingTime = 1.2,       -- seconds per swing
    IsSharp = true,        -- enables limb severing on kill
    Animation = "rbxassetid://XXXXX",  -- swing animation
}
```

---

## Other Planned Features

### Blood Trails
- When a hider is in limping or crawling state, leave a trail of blood decals/particles on the ground
- Seekers can follow blood trails to track injured hiders
- Trail fades after 15-30 seconds

### Corpse System
- Dead hiders leave a corpse in the world (not just disappear)
- Corpse has collision and can be inspected
- Corpse emits blood particles for a short duration
- Corpse despawns after round ends

### Custom Animation Sets Needed
All animations should be created in Roblox Animation Editor as keyframe animations and uploaded as assets:

| Animation | Purpose |
|-----------|---------|
| `healthy_idle` | Default hider idle (current) |
| `healthy_walk` | Default hider walk |
| `healthy_run` | Default hider sprint |
| `limp_idle` | Limping idle (1 hit) |
| `limp_walk` | Limping walk |
| `limp_run` | Limping sprint |
| `crawl_idle` | Crawling idle (2 hits) |
| `crawl_walk` | Crawling movement |
| `death_fall` | Death animation -> corpse pose |
| `melee_idle` | Holding axe |
| `melee_swing` | Axe swing attack |
