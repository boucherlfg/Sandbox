# Game Design

## Concept
One-tap 3D stacking game in the style of Ketchapp's Stack: a block slides over the tower, tap to drop it.

## Core loop
Tap to place -> overhang is cut off -> block shrinks -> repeat. Score = blocks placed.

## Platforms
- [x] Android (primary target)
- [ ] iOS

## Controls
Single tap anywhere (touch emulated as left mouse click). Space/Enter on desktop.

## Visuals
Orthographic isometric camera, flat-shaded pastel blocks, hue shifts as the tower grows, background color follows.

## Monetization
None for now.

## Milestones
1. Prototype (this commit): sliding, slicing, game over, best score
2. Polish: perfect streak, sounds, particles, title screen
3. Android build + device testing
4. Release
