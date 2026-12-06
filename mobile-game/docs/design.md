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
Every 10 blocks (then every 12, 14, ...) the game pauses and offers up to 3 random upgrades, or Skip.
- **Immortal Block**: +5% chance per level (max 3 levels, 15%) that the next block is an immortal block:
  golden and full-size. It stops wherever you drop it as long as it touches the tower, with no slicing and no
  re-centering. The next block then slides centered on it.
- **Magnet Block**: once taken, 20% of blocks are magnet blocks (pink). Drop one within the snap range of the
  middle and it snaps there as a perfect placement. Range grows each level: 0.3, 0.5, 0.8 units (3 levels).
- **Perfect Bonus**: perfect blocks score 2x, then 3x, then 5x points (3 levels).
Upgrades are offered by blocks placed, not by score. New upgrades are added to the `UPGRADES` table in `scripts/main.gd`.

## Monetization
None for now.

## Milestones
1. Prototype (this commit): sliding, slicing, game over, best score
2. Polish: perfect streak, sounds, particles, title screen
3. Android build + device testing
4. Release
