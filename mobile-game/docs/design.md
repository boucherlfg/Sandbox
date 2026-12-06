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
- **Immortal Block**: adds 1 immortal block to the bag. Can be taken any number of times. Immortal blocks are
  golden and never cut: they keep the current tower width. They stop wherever you drop them as long as they touch the tower, with no slicing and no
  re-centering. The next block then slides centered on them.
- **Magnet Block**: adds 1 magnet block (pink) to the bag (max 3 levels). A magnet block snaps to the middle as a
  perfect placement (gliding there, not teleporting) if at least 50% of it lands on the tower.
- **Perfect Block**: adds 1 perfect block (blue) to the bag (max 3 levels). Each one placed perfectly raises the
  perfect multiplier by 0.5x (1.5x, 2x, 2.5x, ...) and scores that many points. Imperfect placements score 1 and
  change nothing. Other blocks always score 1. Scores can be fractional.
- **Zoom Block**: adds 1 zoom block (orange) to the bag (max 3 levels). When placed, the camera zooms in 10%
  for the rest of the run (down to 60% of the default view), but never so far that the sliding block's path no
  longer fits on screen. That limit follows the current block size, so smaller blocks allow more zoom.
- **Prism Block**: adds 1 prism block (pale white) to the bag (max 3 levels). While a placed prism block is
  visible on camera, normal blocks that arrive gain the abilities of every special block type you have unlocked
  (immortal, magnet, perfect, zoom). Each applies once, no stacking. Boosted blocks show the prism icon.
- **Rock Block**: adds 1 rock block (gray) to the bag (max 3 levels). When placed, the base score of every block
  rises by 1 for the rest of the run (the rock itself scores the new base). Perfect multipliers apply on top.
Upgrades are offered by blocks placed, not by score. New upgrades are added to the `UPGRADES` table in `scripts/main.gd`.

## Monetization
None for now.

## Milestones
1. Prototype (this commit): sliding, slicing, game over, best score
2. Polish: perfect streak, sounds, particles, title screen
3. Android build + device testing
4. Release
