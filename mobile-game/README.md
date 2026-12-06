# Stack

A small 3D stacking game for mobile, built with **Godot 4.3+** (GL Compatibility renderer, portrait).

Tap to drop the sliding block onto the tower. Any overhang is sliced off, so the
block gets smaller as you go. Land within a small tolerance for a "perfect"
placement that keeps full size. Miss entirely and it's game over.

## Run

1. Install [Godot 4.3+](https://godotengine.org/download).
2. Import `project.godot` and press **F5**. Click (or press Space) to tap.

## Layout

| Path | Purpose |
|------|---------|
| `project.godot` | Project settings (portrait, touch-as-mouse, mobile-friendly renderer) |
| `scenes/main.tscn` | Single scene; just attaches the script |
| `scripts/main.gd` | All game logic: sliding block, slicing, debris, camera, UI, saved best score |
| `icon.svg` | App icon |
| `art/` | SVG icons for upgrades (shown on upgrade cards and on top of special blocks) |
| `docs/design.md` | Design notes |

## Tuning

Constants at the top of `scripts/main.gd`: `START_SIZE`, `SLIDE_RANGE`,
`PERFECT_TOLERANCE`, `BASE_SPEED`, `MAX_SPEED`.

## Exporting to a phone

**Android:** the project already has an "Android" export preset, and CI builds a debug-signed APK on every push
(`.github/workflows/stack-android.yml`). Download it from the run's artifacts ("stack-android-debug") and sideload it.
To export locally: Editor > Manage Export Templates, set the Android SDK + JDK in Editor Settings, then Project >
Export > Android.

**iOS:** add an iOS preset in Project > Export (needs a Mac with Xcode).

## Status

Written without being able to launch Godot in the authoring environment, so it
has not been run yet. Expect to fix small issues on first launch.

## Ideas / next steps

- Perfect-streak bonus (regrow the block) and a sound/haptic on perfect
- Sound effects and music
- Smoother background gradient, particle effects on placement
- Title screen, settings, share score

## Web build & Pages

`.github/workflows/stack-web.yml` exports the game to web (preset in
`export_presets.cfg`) and deploys it to GitHub Pages at `/stack/` whenever
`mobile-game/**` changes on `main`. One-time setup: repo Settings > Pages >
Source: **GitHub Actions**.

Live build: https://boucherlfg.github.io/Sandbox/stack/
