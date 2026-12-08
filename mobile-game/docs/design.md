# Game Design

## Concept
One-tap 3D stacking game in the style of Ketchapp's Stack: a block slides over the tower, tap to drop it.

## Core loop
Tap to place -> overhang is cut off -> block shrinks -> repeat. Score is points: 1 per block, more with upgrades.

## Platforms
- [x] Android (primary target). CI builds a debug-signed APK on every push (`.github/workflows/stack-android.yml`,
  artifact "stack-android-debug"); the web build is on GitHub Pages.
- [ ] iOS

## Feedback
A perfect placement (within tolerance, or snapped by a magnet) flashes a soft plate out from the block's top
face and pops a few sparkles. The effect objects are created once and reused, and drawn once at start to
warm up the renderer, to avoid stutter.

Blocks with an effect also show it: a burst in the block's color where it lands, and a screen flash in that color for
the bigger effects (bomb and reaper also shake the camera; jackpot only when it pays out; speed, zoom, twin, dice,
eraser, doctor, black hole, wish, destiny, extra life and a good treasure chest). Effects that need a perfect placement
only show when it was one. A used wish and a used extra life flash too, and Twin flashes jade when its double pays out.

Every time blocks are added to your bag (a card you chose, the blocks a Cursed Bargain or a cursed chest gives, a
Clutter block adding a normal one), a card pops up over the game for each block, one after the other (up to 3 per
add): the block's icon, its name and a tag: SPECIAL BLOCK, NORMAL BLOCK or CURSED BLOCK. The game keeps running
underneath and the cards never block taps.

## Game over
The camera zooms back to normal size and glides slowly from the top of the tower down to the foundation (2.5 to 9
seconds, longer for taller towers) so you can admire it. Dragging up or down at any time (also during the glide) slides
the view along the tower to look at other levels. A RETRY button restarts (tapping the screen no longer does). The title
screen has a PLAY button instead of "tap to start". Space/Enter still start and retry on a keyboard.
**Codex and saved bests.** A book icon button (top left of the title and game over screens) opens the codex: your best stats
(high score, tallest tower, longest perfect streak, best single block, runs played) and a card for every block you
have discovered, shown as a grid of compact cards (smaller icon and text, only as tall as the description needs) that scrolls up and down. Undiscovered blocks are dark "?" cards. A block is discovered
the first time it is offered on an upgrade card, added to your bag or dealt to you. All of it is saved on the device
(`user://save.cfg`) and kept between runs.
A "Clear data" button next to Close in the codex wipes the best stats and the discovered blocks (it asks for a second tap within
3 seconds first: "Sure? Tap again"). The sound setting is kept.

A bag icon button on the game over screen (top left, under the book and the speaker) shows your blocks with the same scrolling cards as the pause menu
and closes again.

## Card text
Descriptions stay simple: multipliers and extra points may be mentioned (e.g. +1x, +1 point), but no tables or long lists of numbers. Every block description says when it takes effect: "When placed...", "When placed perfectly...", "While on screen..." or
"When taken/arrives" for cursed bargains and cursed blocks.

## Tooltips
Hovering the WISH button explains what a wish is; hovering the LIVES label explains what an extra life is.

## Tap guard and points
A perfect placement scores x(perfect placement multiplier) on the block's own points. That multiplier starts at x1 (no
bonus) and is raised by Metal and Crit blocks. It is applied to
the base amount before the other modifiers: prisms, the Perfect block multiplier, Twin and the Speed score multiplier
then apply on top, while added amounts (such as winning the jackpot pot) are not multiplied.
Taps closer than 0.25 seconds apart are ignored while playing, so a double tap cannot place two blocks. Points shown
anywhere (score, best, toasts, labels) are always rounded up to a whole number.

## Pause
A II button (top right, while playing) pauses everything and shows the blocks you own as the same cards as the upgrade
menu (colored like the block, with "xN" for how many you took), in a row you swipe/scroll left and right (no hint text). The row is as wide as the cards need, up to the screen width, so a large
screen shows all the cards at once. A Cursed Bargain
is not shown itself: the cards show the blocks it gave you instead (good blocks counted with their upgrade, cursed blocks
as their own CURSED cards). Resume continues where you left off.
Upgrade cards are colored with their block's color (dark text on light colors, white on dark).

## Build stamp
A tiny "build YYYY-MM-DD HH:MM UTC" label sits in the bottom right corner. CI writes the time into `scripts/build_info.gd`
before exporting (both the web and Android workflows); in the editor it reads "build dev".

## Top left stats
Stacked in the top left corner (a label only takes room while it applies): HEIGHT (blocks in the tower), the perfect
STREAK, the JACKPOT POT, the CURSED count, the PRISM multiplier and the MAGNET snap range.

## Slide path
A block slides back and forth along its axis, centered on the block below. The half-path is 1.5 x the sliding block's
length along the sliding axis, but never less than 4.5 (the first block's). So bigger blocks (zoom, doctor) travel
further, while smaller ones keep the standard path. The speed scales with the path length (path / 4.5), so a trip
across takes the same time for a standard path and for a longer one.

## Controls
Single tap anywhere (touch emulated as left mouse click). Space/Enter on desktop.

## Visuals
Orthographic isometric camera, flat-shaded pastel blocks, hue shifts as the tower grows, background color follows.

## Upgrades
Block types are drawn from a shuffled bag without replacement (except Destiny draws, which are independent of the bag, see Destiny): a drawn block is out of the bag until it is empty, then every block you own goes back in and is reshuffled. The bag starts with 5 normal blocks.
**Rounds and the shop.** The run is a series of rounds. To win a round you must score a number of points (10 in round 1, then x1.5 each round: 10, 15, 23, 34, 51, ...), counted from the start of the round; a bar and "ROUND n  x / target" show the way. When you reach the target (after a placement, or when Lightning strikes push you over it) the round is won: the sliding block is dropped and a SUCCESS screen says how much money you made this round. It leads to the SHOP: 3 random blocks for sale (not the curse card), each with its price at the bottom ($4 the first time, +$2 for every time you already bought that block, unlimited purchases; a bought block is replaced right away by another random one, never one already for sale; cards grey out when you can't pay). "Next round" continues the same tower at the size it has, with the next target. Blocks no longer come from points: only from the shop and from treasure chests (the "CHOOSE A BLOCK" screen with Skip, shown for treasure). A miss still ends the run. Money (see Money) carries over from round to round and is spent in the shop.
- **Immortal**: adds 1 immortal block to the bag. Immortal blocks are
  golden and never cut: they keep the current tower width, but never less than a quarter of the first block's size (max(current size, 0.25 x first block), per side). They stop wherever you drop them as long as they touch the tower, with no slicing and no
  re-centering. The next block then slides centered on them.
- **Magnet**: adds 1 magnet block (pink) to the bag (unlimited picks). Placed perfectly, it becomes a magnet:
  while it is visible on camera, any block dropped within the snap range of the middle glides to the middle and
  counts as a perfect placement. Each visible magnet adds 0.4 units of range, so they stack. A "MAGNET" label
  shows the range. A magnet block placed imperfectly does nothing special.
- **Perfect**: adds 1 perfect block (blue) to the bag (unlimited picks). Each one placed perfectly raises the
  perfect multiplier by 1x (2x, 3x, 4x, ...) for the rest of the run. The multiplier applies to every block's points
  from then on (together with prisms), not just to perfect blocks. Imperfect perfect blocks change nothing. A
  "PERFECT xN" label in the top left shows it once it is above 1x.
- **Zoom**: adds 1 zoom block (orange) to the bag (unlimited picks). When placed, the whole tower grows by 15% of its initial size (15%, 30%, 45%...) in length
  and width (x and z) for the rest of the run, with no limit. Block height does not change and the camera never
  moves. It scores points equal to the girth of the tower (the top block's average width and length, after the
  stretch) times the multipliers, instead of the base points. Block sizes and positions grow together, later blocks follow the new size, and the slide track follows the size of the sliding block (see below).
- **Prism**: adds 1 prism block (pale white) to the bag (unlimited picks). Every placed prism block that is
  visible on camera adds +1x to a score multiplier applied to the base score of all blocks (0 visible = 1x,
  2 visible = 3x). A "PRISM xN" label shows it while any prism is on screen.
- **Cold**: adds 1 cold block (indigo) to the bag (unlimited picks). Every cold block placed slows the sliding
  block by 15% for the rest of the run (multiplicatively, never below 40% speed). While a placed cold block is on
  screen it also adds to the score multiplier by how slow the game is: each one adds (1 / speed scale - 1), where the
  speed scale comes from cold blocks and black holes (0 with no slowdown, up to +1.5 at the 40% floor). A "COLD +x"
  label shows it. (This was the Snail block, now removed.)
- **Treasure**: adds 1 treasure block (emerald) to the bag (unlimited picks). Placed perfectly (or snapped
  perfectly by a magnet), it immediately offers an upgrade choice ("TREASURE FOUND!"), in addition to the
  scheduled ones. In 20% of those cases the chest is cursed: no choice is offered and 1 random cursed block goes into the bag instead (a red screen flash, a short camera shake and a red "CURSED CHEST!" message say which). Placed imperfectly it is just a normal block.
- **Black Hole**: adds 1 black hole block (dark violet) to the bag (unlimited picks). When placed, while the block is
  visible on screen, it slows the sliding block by up to 2 speed units as the sliding block gets close to the center of the
  top block (full slowdown over the center, fading with distance, about 2.5 units for 37%). The speed never drops below 2.5
  because of it (nor is it slowed if it is already that slow). Several visible black holes each slow by that much. Once the
  block scrolls out of view it stops working.
- **Sacrifice**: adds 1 sacrifice block (crimson) to the bag (unlimited picks). The more of it you cut off,
  the more it pays, in steps of 5% of its width: 5% -> +1 point, 10% -> +3, 15% -> +6, 20% -> +10 (triangular
  numbers). The bonus counts as base points (prism multiplier applies). No cut, no bonus.
- **Combo**: adds 1 combo block (coral) to the bag (unlimited picks). It scores 1 plus your
  current perfect streak (not the base points) (blocks in a row placed perfectly, counting itself if it lands perfectly), times the prism
  multiplier. A "STREAK n" label shows the streak whenever it is above 0; any non-perfect placement resets it.
- **Jackpot**: adds 1 jackpot block (lime) to the bag (unlimited picks). Each one placed has a 25% chance to
  pay out the pot (plus its own points), worth +1x per miss since the last win (the pot x (1 + misses)).
  Otherwise its points go into the pot instead of your score. The pot lasts for the run and a "JACKPOT POT n xM" label
  shows the pot and the multiplier while the pot is above 0.
- **Tower**: adds 1 tower block (teal) to the bag (unlimited picks). It scores as many points as there are
  blocks in the tower (counting itself), times the prism multiplier.
- **Bomb**: adds 1 bomb block (brick red) to the bag (unlimited picks). Placed perfectly, it demolishes the 5 blocks
  right under it (never the foundation): they are removed, each scores the points it earned when placed a second time,
  and the bomb drops onto what is left, trimmed to fit (or disappears if it misses the new top completely). Prisms,
  magnets and black holes among the demolished blocks stop working. Placed imperfectly it is a normal block. HEIGHT,
  the Tower block and prism/magnet visibility follow the shorter tower; upgrade timing follows your score. The slide speed follows blocks placed minus the blocks bombs removed, so a bomb also slows the game back down by the height it removed.
- **Wish**: adds 1 wish block (lavender) to the bag (unlimited picks). Placing it (perfect or not) gives you 1 wish
  point ("+1 WISH") and uses the block up: it is removed from your bag for good. A "WISH n" button (top right, left of the pause button, shown while you have points) spends one point to
  discard the block option you have selected (it goes back to the bottom of the bag) and draw a new one in its place.
- **Option**: adds 1 option block (teal) to the bag (unlimited picks). When placed (perfectly or not), it is used up (removed from your
  bag for good) and gives you one more block option.
- **Metal**: adds 1 metal block to the bag (unlimited picks). Shiny steel, with an ingot icon. When placed
  (perfectly or not), it raises the perfect placement multiplier (x1 to start with) by +1 for
  the rest of the run (x2, x3...), and scores with the new value itself if it was placed perfectly. The block stays in the bag.
- **Crit**: adds 1 crit block (fire red) to the bag (unlimited picks). Placed perfectly, while it is visible on screen, it adds
  +10 to the perfect placement multiplier (x1 base, so x11 with one crit visible; several add up). It takes effect for
  the blocks placed after it. A perfect lightning strike on it counts as one more crit while visible. Otherwise a normal block.
- **Lucky**: adds 1 lucky block (clover green) to the bag (unlimited picks). When placed, it adds +1% to your lucky chance for
  the rest of the run. Every block you place then has that chance to score 5x (applied with the perfect placement
  multiplier, before the other modifiers; "LUCKY! x5" pops up). The chance builds from the blocks after the lucky one.
- **Focus**: adds 1 focus block (deep blue) to the bag (unlimited picks). Placed perfectly, you are dealt 3 more block
  options on the next turn only (on top of the options you have; several add up). Otherwise a normal block.
- **Hand**: adds 1 hand block (peach) to the bag (unlimited picks). When placed, it scores 1 point for every block option
  you have this turn (the cards along the bottom, focus extras included), times the usual amplifiers. A Lightning strike
  on it scores the options you have at that moment.
- **Arrow**: adds 1 arrow block (violet, arrow icon) to the bag (unlimited picks). It rewards going straight (not to be
  confused with Speed, which changes the game's pace). When placed, it raises your arrow bonus by 1, forever. Every block
  you place scores the arrow bonus as extra points (times the usual amplifiers), minus 1 for each time the block turned
  around at either end of the track before you placed it (never below 0). The arrow block scores with its own +1. A
  Lightning strike on it adds 1 more to the bonus.
- **Golden**: adds 1 golden block (shiny gold, coin icon) to the bag (unlimited picks). When placed, it gives you $2. A Lightning
  strike on it gives $2 again.
- **Diamond**: adds 1 diamond block (ice blue, gem icon) to the bag (unlimited picks). When placed perfectly, it is used up (removed
  from your bag for good) and every perfect placement from then on gives you $1 more (several add up; the diamond's own perfect
  placement already pays). Placed imperfectly it does nothing and stays in the bag. A perfect Lightning strike on it adds $1 more
  per perfect placement, without removing anything.
- **Block options**: each turn you are dealt as many blocks as you have options (you start with 1), drawn from the bag
  (lockdown and destiny still apply). If the bag runs out while dealing, it is refilled (minus the blocks already in
  your hand) so you always get the full number. They show as a slim strip of compact cards (about 130 px tall, 450 px wide) in the bottom left, so the bottom right
  stays free for tapping to place blocks; the row scrolls sideways (drag it) when it does not fit. Touches on the strip select or scroll, they never place a block. The selected card is a bit wider and outlined in white;
  all cards show an icon and a name. The selected block's description shows as a caption above the strip for about 2 seconds
  on each new turn and each new selection, then fades. Tap a card to select it: the sliding block turns into it, keeping its
  place on the track. The options you did not play go back into the bag at random positions.
- **Karma**: adds 1 karma block (plum) to the bag (unlimited picks). It scores as many points as the number of cursed
  blocks you have placed this run (0 if none yet), times the prism multiplier. A "CURSED n" label in the top left counts them.
- **Recycle**: adds 1 recycle block (olive) to the bag (unlimited picks). When placed, it adds a copy of the most recent
  special block in the tower (cursed blocks and other recycle blocks are skipped) to your bag (the copy's card pops up
  and it is counted with that block's upgrade). The recycle block itself stays in the bag. Nothing to copy yet: it only
  scores like a normal block.
- **Lightning**: adds 1 lightning block (electric yellow) to the bag (unlimited picks). When placed perfectly, it
  retriggers up to the last 3 special blocks you placed that are still visible on screen (demolished or off-screen ones
  are skipped), one after the other (about half a second apart, each with a flash and a toast). Retriggered: rock, cold,
  speed, perfect, Twin, destiny, wish, extra life, eraser, reaper, karma, tower, combo, zoom, elite, socialist, dice,
  jackpot, sacrifice, black hole, recycle, doctor (the top block grows), treasure (an upgrade offer opens, even
  mid-slide: the sliding block goes back in the bag), bomb (only if it was placed perfectly, even if it was destroyed since: the
  top block acts as the bomb and blows up the 5 blocks under it), prism and magnet (the block counts as one more prism / magnet while visible). Perfect-only blocks only
  retrigger if they were placed perfectly. Only immortal blocks have nothing to retrigger. A perfectly placed lightning
  block in that list retriggers the 3 visible special blocks before it as well, so lightning blocks compound (depth and
  total strikes are capped). Placed imperfectly it does nothing.
- **Extra Life**: adds 1 extra life block (pale pink) to the bag (unlimited picks). Placing it (perfect or not) gives
  you 1 extra life and uses the block up: it is removed from your bag for good, so the pick is spent (a "LIVES n" label shows them; they stack). The next time you would die (a
  block that misses the tower), that block just falls away and a new one starts, but using the life has a price: the
  slide speed drops 25% for the rest of the run, and the top block of the tower grows to at least 50% of the first block's size (per axis; it never shrinks).
- **Dice**: adds 1 dice block (cream) to the bag (unlimited picks). Rolls 1 to 6 when placed and scores that many times
  the base points (times prism). Average 3.5x.
  Every dice block still visible on screen retriggers: each adds its own roll to the total, shown in the toast ("DICE 4 + 2").
- **Twin**: adds 1 twin block (jade, two identical blocks icon; this was the Midas block before) to the bag (unlimited picks). The next
  block you place after it scores double, special blocks too (their own score is doubled). A "TWIN" label shows while the
  double is waiting. Twin blocks placed one after the other accumulate: each doubles the next block again (two in a row = x4, and
  so on).
- **Eraser**: adds 1 eraser block (pale teal) to the bag (unlimited picks). Placed, it removes one random cursed block
  from your bag (and from the pause list), or does nothing if there is none. It scores 1 point (times multipliers) for every cursed block eraser blocks have
  removed this run, counting this one.
- **Doctor**: adds 1 doctor block (rose) to the bag (unlimited picks). Placed perfectly, it grows in length and width by
  10% of the first block's size (not of its current size; the first block is zoomed with the tower), plus 10% for each extra life you have. Placed imperfectly it does nothing special.
- **Destiny**: adds 1 destiny block (violet) to the bag (unlimited picks). Placed perfectly, the next N blocks are
  guaranteed to be good special blocks (never normal or cursed), where N is 1 plus the number of
  wishes you hold at that moment. Several add up. A "DESTINY n" label counts them down. These blocks do not come from the bag: each is picked at random with
  replacement among all the good special blocks you own, and the bag is left untouched.
- **Reaper**: adds 1 reaper block (near black) to the bag (unlimited picks). Placed perfectly, it destroys one random block
  from your bag for good (also from the pause list) and doubles the base score of every block, forever, for each block removed. (Nothing is destroyed or doubled if
  the bag has nothing to reap.)
- **Elite**: adds 1 elite block (navy) to the bag (unlimited picks). Scores 1 point (times the multipliers) for every
  special block on screen, itself included. Special means any block that isn't a normal one.
- **Socialist**: adds 1 socialist block (raspberry) to the bag (unlimited picks). Scores 1 point (times the
  multipliers) for every normal block on screen, the foundation included.
- **Speed**: adds 1 speed block (cyan) to the bag (unlimited picks). Placed, it speeds the slide up 10% for the rest of
  the run (stacking, up to 2.5x). Once you have placed one, every block's score is multiplied by the current slide
  speed rounded up (cold blocks and the growth with height count, black holes do not), so the faster the game gets, the
  more each block is worth. A "SPEED scores xN" label shows the multiplier.
- **Cursed Bargain** (a risky card, unlimited): adds 3 random special blocks to the bag, plus 1 random bad outcome,
  and flashes what you got. The bad outcome is either a **Negative** block (takes away 2x the normal points; the
  score never goes below 0), a **Small** block (arrives 10% smaller than the block behind it; one that lands fully
  on the tower is not cut), or a **Lockdown** block: once placed, the next 5 blocks can only be normal (the bag is untouched, so your
  special blocks are delayed, not lost). A "LOCKDOWN N left" label counts it down.
  The **Monster** block (green) always takes exactly 3 taps, hit or miss. It does not speed up. A missed
  (non-perfect) tap cuts it: the part hanging off the tower falls away and it carries on smaller (no points are lost).
  Every perfect tap pays 2x the base points when it is slain. The third tap places it like a normal block (cut if needed, snapped if perfect).
  The **Clutter** block (brown) is another bad outcome: when placed, it adds 1 normal block to your bag for good, so
  special blocks come up a little less often. It counts as a cursed block.
New upgrades are added to the `UPGRADES` table in `scripts/main.gd`.
  The **Midas** block (muted gold, crown icon) is another bad outcome and counts as cursed. When placed, every block option you are dealt
  on the next turn turns into a golden block: each pays $2 when placed and loses its own effect (the blocks it replaces are used up
  for now, they do not go back into the bag).
  The **Shackle** block (dusty rose) is another bad outcome: when placed it is used up (removed from your bag for good).
  If it was placed imperfectly, you also lose one block option (never below one). It scores like a normal block.
  The **Sleepy** block (dusty periwinkle, moon icon) is another bad outcome and counts as cursed. While it is on screen
  (like a prism), every block you place scores 0.75x its points; each visible sleepy block applies it, so they multiply
  (two = 0.56x). It applies to its own placement too, after Twin, before the jackpot and negative handling.

## Money
Money ("$ N", top left HUD under HEIGHT and on the game over screen; resets each run, carries over between rounds, is spent in the
shop) has only these sources, nothing is paid per block and perfect placements pay nothing by themselves:
- **End of a round**: $5 plus floor(log2(par - blocks placed this round)) dollars, where par is the round's target counted in blocks
  (target 10 = par 10 blocks). Finishing in 6 of 10 blocks pays 5 + log2(4) = $7; at par or over there is no bonus. The success
  screen shows the breakdown.
- **Golden** blocks (when placed, $2) and **Diamond** blocks (see their entries).

## Seeded runs
A seed box on the title screen and the game over screen sets the seed of the next run (a number, or any text, which is
hashed); empty means a random seed. On the game over screen the empty seed box shows the seed the run used (greyed, "Seed 123456"), so you can type it
back to replay it; an empty box still means a new random seed. A seed fixes the bag order, hand deals, upgrade offers, bargains and every dice roll, so the same
seed starts identically; the run only diverges once you make different choices, since those change which random
numbers are drawn next. Sound and camera shake use their own random numbers so they never disturb a seeded run.
Seeded runs still count toward your saved bests.

## Monetization
None for now.

## Milestones
1. Prototype (this commit): sliding, slicing, game over, best score
2. Polish: perfect streak, sounds, particles, title screen
3. Android build + device testing
4. Release

## Speed ceiling
The slide speed is 2.5 x 3^(blocks / 50), multiplied by the slows (cold blocks, used extra lives) and the speed boost,
and only then capped at 20. Slows therefore only delay when the game reaches the ceiling; they can never hold it below
the ceiling forever.

## HUD and menus

The HUD (score, best, upgrade progress, status labels, pause and wish buttons, block option cards) is only shown while
playing. It is hidden on the title screen, in the upgrade offer, in the pause menu and at game over, so those menus only show
their own buttons and cards. The game over screen shows "GAME OVER" with your final score and the best score under it.

The count on a card ("x3") is shown at the bottom of the card, in the upgrade offer (how many you will have after taking
it), the pause menu and the game over bag. There are no levels any more.

## Sound

Sound effects are synthesized in code (`scripts/sfx.gd`, no audio files): short tones and noise bursts built into
AudioStreamWAV at startup and played through a pool of 8 players, so they overlap and keep playing in menus.
Sounds: a thud for a normal placement, a duller one for a cut, a chime for a perfect placement that climbs a pentatonic scale
with your perfect streak, game over (falling tones), the upgrade offer and pick, wish, extra life, lucky, bomb, lightning,
monster hit, a card added to your bag, option select, and menu clicks. A speaker icon button (top left of the title and
game over screens, under the book, and next to Resume in the pause menu) mutes everything (a crossed-out speaker when
muted); the choice is saved with the other settings.

Music (`scripts/music.gd`) is a calm, slightly dreamy chiptune loop (Am - F - C - G, 84 bpm, four bars) also synthesized in code,
rendered a little each frame at startup and started when ready. It has four layers that play in sync: a pad and a soft bass
always, an arpeggio that fades in after about 10 blocks and a melody after about 22, so it gets busier as the run goes on.
It calms down again in menus. The SOUND button mutes it together with the effects.
