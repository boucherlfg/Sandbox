# Game Design

## Concept
One-tap 3D stacking game in the style of Ketchapp's Stack: a block slides over the tower, tap to drop it.

## Core loop
Tap to place -> overhang is cut off -> block shrinks -> repeat. Score is points: 1 per block, more with upgrades.

## Platforms
- [x] Android (primary target)
- [ ] iOS

## Controls
Single tap anywhere (touch emulated as left mouse click). Space/Enter on desktop.

## Visuals
Orthographic isometric camera, flat-shaded pastel blocks, hue shifts as the tower grows, background color follows.

## Upgrades
Block types are drawn from a shuffled bag (no replacement, refilled when empty) that starts with 20 normal blocks.
Every 10 blocks (then every 12, 14, ...) the game pauses and offers up to 3 random upgrades, or Skip.
- **Immortal Block**: adds 1 immortal block to the bag (max 3 levels). Immortal blocks are golden and full-size.
  They stop wherever you drop them as long as they touch the tower, with no slicing and no re-centering.
  The next block then slides centered on them.
- **Magnet Block**: each time, adds 5 magnet blocks (pink) to the bag (max 3 levels). Drop one within the snap
  range of the middle and it snaps there as a perfect placement. Each level grows the range: 0.3, 0.5, 0.8 units.
- **Perfect Block**: each time, adds 3 perfect blocks (blue) to the bag (max 3 levels). Place one perfectly
  and it scores 2x, then 3x, then 5x points. Other blocks always score 1.
Upgrades are offered by blocks placed, not by score. New upgrades are added to the `UPGRADES` table in `scripts/main.gd`.

## Monetization
None for now.

## Milestones
1. Prototype (this commit): sliding, slicing, game over, best score
2. Polish: perfect streak, sounds, particles, title screen
3. Android build + device testing
4. Release
