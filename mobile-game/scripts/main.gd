extends Node3D
## Stack: tap to drop the sliding block onto the tower. Overhang is sliced off;
## miss completely and the game ends. Everything is built in code so the scene
## file stays trivial.

const BLOCK_HEIGHT := 0.5
const MONEY_COLOR := Color(0.55, 0.95, 0.5)
# The block options along the bottom left: a slim strip, so the bottom right stays free for taps.
const HAND_STRIP_WIDTH := 450.0
const HAND_STRIP_HEIGHT := 130.0
const HAND_CAPTION_WIDTH := 560.0
const HAND_CAPTION_SECONDS := 2.2
const START_SIZE := Vector2(3.0, 3.0)
# The slide speed is for a block with the reference half-path (the first block's); other blocks
# move proportionally faster or slower in world units, so a trip across takes the same time
# whatever the size of the block.
const SLIDE_REFERENCE_RANGE := 4.5
const SLIDE_RANGE_FACTOR := 1.5  # The block slides this many of its own lengths either side of the tower top.
const PERFECT_TOLERANCE := 0.12
const BASE_SPEED := 2.5       # Slide speed (units/sec) for the first block.
const SPEED_GROWTH_FACTOR := 3.0  # The speed is multiplied by this...
const SPEED_GROWTH_BLOCKS := 50   # ...every this many blocks.
const MAX_SPEED := 20.0       # Cap on the slide speed (reached around block 95 with these values).
# Game over fly-down: the camera glides from the top of the tower to the foundation.
# Its duration grows with the tower's height (GAME_OVER_SECONDS_PER_UNIT per world unit,
# kept between the min and max). GAME_OVER_ZOOM scales the view during the fly-down:
# 1.0 is the normal size, larger zooms out.
const GAME_OVER_SECONDS_PER_UNIT := 0.15
const GAME_OVER_MIN_SECONDS := 2.5
const GAME_OVER_MAX_SECONDS := 9.0
const GAME_OVER_ZOOM := 1.0
const VIEW_HEIGHT := 12.0  # World units visible vertically (minimum).
const VIEW_WIDTH := 9.0   # World units visible horizontally (minimum).
# Immortal blocks: golden, never cut, and easy to land. Gained through upgrades.
const IMMORTAL_COLOR := Color(1.0, 0.82, 0.25)

# Magnet blocks: pink. A magnet block placed perfectly becomes a magnet: while it is
# visible on camera, any block dropped within the snap range of the middle glides
# to the middle and counts as a perfect placement. Each visible magnet adds
# MAGNET_SNAP_PER_BLOCK to the range, so they stack.
const MAGNET_COLOR := Color(0.95, 0.45, 0.8)
const MAGNET_SNAP_PER_BLOCK := 0.4  # World units of snap range per visible magnet; block width is 3.
const MAGNET_SNAP_TIME := 0.15  # Seconds for the block to glide into place.

# Perfect blocks: blue. Place one perfectly (within PERFECT_TOLERANCE of the
# middle) to raise the perfect multiplier by PERFECT_MULT_STEP and score that
# multiplier times the points. The multiplier starts at 1x and lasts for the run.
const PERFECT_COLOR := Color(0.35, 0.8, 1.0)

# Zoom blocks: orange. When one is placed, the whole tower grows in length and width (x and
# z) for the rest of the run, by ZOOM_STRETCH_STEP of the INITIAL size each time (additive: 15%, 30%, 45%...), like a zoom that leaves block height
# alone, so the camera never moves. Positions grow with the sizes, later blocks follow the
# new size, and the slide track grows too. There is no cap. A zoom block
# scores points equal to the girth of the tower after it grows (times the multipliers).
const ZOOM_COLOR := Color(1.0, 0.6, 0.25)
# Every block, whatever its type, scores x PERFECT_PLACE_MULT on its own points when placed
# perfectly, before the other modifiers. It starts at x1 (no bonus): Metal and Crit raise it.
const PERFECT_PLACE_MULT := 1.0
const BuildInfo := preload("res://scripts/build_info.gd")
const Sfx := preload("res://scripts/sfx.gd")
const Music := preload("res://scripts/music.gd")
const ZOOM_STRETCH_STEP := 0.15  # Of the initial size, added by each zoom block.
const ZOOM_STRETCH_TIME := 0.25  # Seconds for existing blocks to grow.

# Rock blocks: gray. When one is placed, the base score of every block goes up by
# ROCK_BASE_STEP for the rest of the run (the rock block itself scores the new base).
const ROCK_COLOR := Color(0.62, 0.57, 0.52)
const ROCK_BASE_STEP := 1

# Cold blocks: indigo. Every cold block you place slows the sliding block for the
# rest of the run: each multiplies its speed by COLD_SLOW_FACTOR, never below
# COLD_MIN_SPEED_SCALE. While a placed cold block is on screen it also adds to the score
# multiplier according to how slow the game is: 1 / speed scale - 1 each (no slowdown, no bonus).
const COLD_COLOR := Color(0.45, 0.55, 1.0)
const COLD_SLOW_FACTOR := 0.85
const COLD_MIN_SPEED_SCALE := 0.4

# Cursed blocks (the "bad" blocks). They arrive in the bag through the Cursed Bargain
# card. A cursed block is a block with a nasty twist, shown with an icon:
#   Negative: scores NEGATIVE_MULT times the normal points, but as a loss.
#   Small:    arrives SMALL_SHRINK smaller than the block behind it.
#   Monster:  takes exactly MONSTER_TAPS taps. A missed tap cuts it,
#             and every perfect tap is paid out when it is slain. The last tap places it
#             like a normal block.
#   Clutter:  when placed, adds CLUTTER_ADD normal block(s) to the bag for good.
#   Lockdown: for the next LOCKDOWN_BLOCKS blocks, only normal blocks arrive (the bag
#             is left untouched, so your special blocks are delayed, not lost).
const NEGATIVE_COLOR := Color(0.24, 0.26, 0.34)
const NEGATIVE_ICON := "res://art/negative.svg"
const NEGATIVE_MULT := 2  # A negative block takes away this many times the normal points.
const SMALL_COLOR := Color(0.45, 0.58, 0.62)
const SMALL_ICON := "res://art/small.svg"
const SMALL_SHRINK := 0.1  # A small block is this much smaller than the one behind it.
const MONSTER_COLOR := Color(0.45, 0.72, 0.3)
const MONSTER_ICON := "res://art/monster.svg"
const MONSTER_TAPS := 3  # It always takes exactly this many taps, hit or miss.
const MONSTER_HIT_REWARD := 2    # Paid when it is slain, per perfect tap: this many times the base points.
const CLUTTER_COLOR := Color(0.5, 0.42, 0.35)
const CLUTTER_ICON := "res://art/clutter.svg"
const CLUTTER_ADD := 1
# Shackle: when placed it is used up (gone from the bag for good). If it was placed
# imperfectly, you lose one block option (never going below one).
const SHACKLE_COLOR := Color(0.58, 0.32, 0.42)
const SHACKLE_ICON := "res://art/shackle.svg"
# Sleepy: while it is visible (on screen), every block you place scores SLEEPY_MULT times its
# points. Each visible sleepy block applies it, so several multiply together. It counts as cursed.
const SLEEPY_COLOR := Color(0.5, 0.5, 0.78)
const SLEEPY_ICON := "res://art/sleepy.svg"
const SLEEPY_MULT := 0.75
const LOCKDOWN_COLOR := Color(0.82, 0.78, 0.62)
const LOCKDOWN_ICON := "res://art/lockdown.svg"
const LOCKDOWN_BLOCKS := 5

# Sacrifice blocks: crimson. The more of the block you cut off, the more points it
# scores. Every SACRIFICE_STEP_PERCENT of the block's width that is cut off is one
# more "step", and n steps are worth 1 + 2 + ... + n points: 5% -> +1, 10% -> +3,
# 15% -> +6, 20% -> +10, and so on. The bonus counts as base points, so the prism
# multiplier applies to it. A block that isn't cut (a perfect placement) gets nothing.
const SACRIFICE_COLOR := Color(0.85, 0.15, 0.2)
const SACRIFICE_STEP_PERCENT := 5.0

# Black hole blocks: dark violet. While a placed black hole is visible, it slows the sliding block
# by up to BLACKHOLE_SLOW (speed units) as the sliding block gets close to the center of the top block
# (Gaussian: at BLACKHOLE_RADIUS from the center the slowdown has fallen to about 37%). The speed never
# drops below BLACKHOLE_MIN_SPEED because of it. Several visible holes each slow by that much.
const BLACKHOLE_COLOR := Color(0.28, 0.12, 0.45)
const BLACKHOLE_SLOW := 2.0
const BLACKHOLE_RADIUS := 2.5
const BLACKHOLE_MIN_SPEED := 2.5

# Combo blocks: coral. Scores the base points plus your current perfect streak (how many
# blocks in a row were placed perfectly, counting this one if it lands perfectly). The
# streak is always shown on screen. A non-perfect placement resets it to 0.
const COMBO_COLOR := Color(1.0, 0.5, 0.4)

# Jackpot blocks: lime. A jackpot block has a JACKPOT_CHANCE to pay out the whole pot (plus
# its own points). Otherwise its points go into the pot instead of your score. The pot is
# kept for the run and shown on screen while it is above 0. The payout is multiplied by the
# number of misses since the last win (10 misses in a row = 10x the pot).
const JACKPOT_COLOR := Color(0.7, 0.9, 0.2)
const JACKPOT_CHANCE := 0.25

# Tower blocks: teal. Scores as many points as there are blocks in the tower (counting
# itself), times the prism multiplier.
const TOWER_COLOR := Color(0.2, 0.7, 0.75)

# Bomb blocks: brick red. Placed perfectly, a bomb demolishes the BOMB_BLOCKS blocks right under
# it (never the foundation): they are removed from the tower, and you score the points they
# earned when they were placed a second time. The bomb then drops onto what is left (trimmed
# to fit, or gone if it misses completely). Their effects (prism, magnet, black hole) go too.
const BOMB_COLOR := Color(0.6, 0.18, 0.12)
const BOMB_BLOCKS := 5

# Wish blocks: lavender. Placed perfectly, a wish block gives you 1 wish point. The WISH
# button (top right, left of pause) spends a point to change the block that is sliding right
# now into any other regular block type (cursed blocks and wish blocks are not on offer).
const WISH_COLOR := Color(0.8, 0.62, 1.0)

# Karma blocks: plum. Scores as many points as the number of cursed blocks you have placed
# this run (times the prism multiplier). Shown on screen as CURSED n.
const KARMA_COLOR := Color(0.62, 0.3, 0.55)
const CURSED_COUNT_COLOR := Color(0.75, 0.6, 0.9)

# Extra life blocks: pale pink. Placed, one gives you an extra life: the next time you would
# die (a block that misses the tower), that block just falls away and you carry on. Lives
# stack and are shown on screen.
const EXTRALIFE_COLOR := Color(1.0, 0.7, 0.78)

# Dice blocks: cream. Roll 1 to 6 when placed and score that many times the base points
# (times prism). The average is 3.5x, so better than a normal block, with some variance.
const DICE_COLOR := Color(0.95, 0.95, 0.78)
const DICE_SIDES := 6

# Twin blocks: jade. The next block you place after a Twin scores double. That
# applies to any block, special ones included (their own score is doubled), and a Twin
# placed right after another Twin is doubled too and passes the touch on.
const TWIN_COLOR := Color(0.3, 0.72, 0.62)
const TWIN_MULT := 2.0
# Midas (cursed): when placed, every option you are dealt next turn turns into a golden block
# (it pays GOLDEN_PAY dollars and loses its own effect).
const MIDAS_COLOR := Color(0.7, 0.57, 0.2)
const MIDAS_ICON := "res://art/midas.svg"

# Eraser blocks: pale teal. Placed, it removes one random cursed block from your bag.
const ERASER_COLOR := Color(0.6, 0.85, 0.85)


# Doctor blocks: rose. Placed perfectly, the block grows in length and width by DOCTOR_GROWTH
# plus DOCTOR_GROWTH_PER_LIFE for every extra life you have, as a share of the INITIAL block size
# (the first block of the tower, zoom included), added to its current size.
const DOCTOR_COLOR := Color(0.9, 0.3, 0.45)
const DOCTOR_GROWTH := 0.10
const DOCTOR_GROWTH_PER_LIFE := 0.10

# Destiny blocks: violet. Placed perfectly, the next N blocks are guaranteed to be good
# special blocks (while the bag has some), where N is the number of wishes you have right
# now. Several add up.
const DESTINY_COLOR := Color(0.45, 0.3, 0.8)

# Reaper blocks: near black. Placed perfectly, it destroys one random block from your bag for good and
# doubles the base score of every block, for good, for each block removed.
const REAPER_COLOR := Color(0.1, 0.1, 0.14)
const REAPER_BASE_MULT := 2

# Elite blocks: navy. Scores one point (times the multipliers) for every special block on
# screen, itself included. A special block is any block that isn't a normal one.
const ELITE_COLOR := Color(0.2, 0.2, 0.6)

# Socialist blocks: raspberry. Scores one point (times the multipliers) for every normal
# block on screen, the foundation included.
const SOCIALIST_COLOR := Color(0.8, 0.1, 0.35)

# Speed blocks: cyan. Placed, a speed block speeds the slide up by SPEED_BLOCK_STEP for the
# rest of the run (they stack, up to SPEED_BLOCK_MAX in total). Once you have placed one,
# every block's score is multiplied by the current slide speed rounded up, so the faster
# the game gets, the more each block is worth.
const SPEED_COLOR := Color(0.1, 0.85, 0.9)
# Lightning blocks: electric yellow. When placed, they strike the last LIGHTNING_STRIKES special
# blocks you placed again, one after the other, repeating their effects (see _reactivate).
# A lightning in that list strikes the blocks before it too, so lightning blocks compound.
# Taps closer together than this are ignored while playing (no accidental double taps).
const TAP_COOLDOWN_MSEC := 250
# Recycle blocks: olive. When placed, a recycle block adds a copy of the last special block in the
# tower (not cursed, not a recycle) to your bag. It stays in the bag itself.
const RECYCLE_COLOR := Color(0.6, 0.6, 0.2)

# Option blocks: teal. When placed, an option block is used up (gone from the bag for good)
# and gives you one more block option: each turn you are dealt that many blocks from the bag
# and choose which one slides in by tapping its card.
const OPTION_COLOR := Color(0.25, 0.85, 0.8)

# Metal blocks (BlockType.PRECISION): steel, shiny. When placed, a precision block raises the
# perfect placement multiplier (x1 to start with) by PRECISION_STEP
# for the rest of the run.
const PRECISION_COLOR := Color(0.7, 0.74, 0.8)
const PRECISION_STEP := 1.0

# Crit blocks: fire red. When placed perfectly, while a crit block is visible it adds CRIT_BONUS to the
# perfect placement multiplier (x1 to start with). Several add up.
const CRIT_COLOR := Color(1.0, 0.3, 0.05)
const CRIT_BONUS := 10.0

# Lucky blocks: clover green. When placed, each one adds LUCKY_STEP to your chance of a lucky
# block: whenever you place a block, it has that chance to score LUCKY_MULT times (applied with the
# perfect placement multiplier, before other modifiers).
const LUCKY_COLOR := Color(0.1, 0.65, 0.25)
const LUCKY_STEP := 0.01
const LUCKY_MULT := 5.0

# Focus blocks: deep blue. Placed perfectly, a focus block gives you FOCUS_OPTIONS extra block
# options on the next turn only.
const FOCUS_COLOR := Color(0.1, 0.45, 0.6)
const FOCUS_OPTIONS := 3

# Hand blocks: peach. When placed, a hand block scores 1 point for every block option you have
# this turn (the cards along the bottom), times the usual amplifiers.
const HAND_COLOR := Color(0.9, 0.62, 0.45)

# Arrow blocks: violet. When placed, an arrow block raises your arrow bonus by 1, forever. Every
# block you place scores that many extra points (times the usual amplifiers), minus 1 for every
# time its block turned around at the end of the track before you placed it.
const ARROW_COLOR := Color(0.7, 0.55, 1.0)
const ARROW_STEP := 1

# Golden blocks: shiny gold. When placed, a golden block gives you GOLDEN_PAY dollars.
const GOLDEN_COLOR := Color(0.95, 0.75, 0.15)
const GOLDEN_PAY := 2
# Diamond blocks: ice. When placed perfectly, a diamond block is used up (removed from your bag)
# and from then on every perfect placement gives you DIAMOND_STEP more dollars.
const DIAMOND_COLOR := Color(0.55, 0.95, 1.0)
const DIAMOND_STEP := 1
# At the end of a round you are paid ROUND_CLEAR_PAY, plus log2(par - blocks placed) dollars
# (rounded down) where par is the round's target counted in blocks. This is the only income besides
# golden and diamond blocks.
const ROUND_CLEAR_PAY := 5
const LIGHTNING_COLOR := Color(1.0, 0.93, 0.3)
const LIGHTNING_STRIKES := 3
const LIGHTNING_DELAY := 0.45      # Seconds between strikes.
const LIGHTNING_MAX_DEPTH := 3     # How deep lightning blocks may chain.
const LIGHTNING_MAX_STRIKES := 30  # Safety cap for one placement.
const SPEED_BLOCK_STEP := 1.1
const SPEED_BLOCK_MAX := 2.5

# Using an extra life has a price: the game slows down by LIFE_SLOW (for the rest of the run)
# and the top block becomes at least LIFE_MIN_SIZE_FRACTION of the first block's size (per axis). Extra lives are
# only gained by placing an extra life block (perfect or not; the block is then used up).
const LIFE_SLOW := 0.25
const IMMORTAL_MIN_SIZE_FRACTION := 0.25  # An immortal block is at least this much of the first block.
const LIFE_MIN_SIZE_FRACTION := 0.5  # Using a life: the top block is at least this much of the first block.

# Treasure blocks: emerald. Placed perfectly, a treasure block gives you an upgrade
# choice right away (on top of the regular scheduled ones).
const TREASURE_COLOR := Color(0.2, 0.8, 0.5)
const TREASURE_CURSE_CHANCE := 0.2  # Chance a perfectly placed treasure block gives a cursed block instead of the reward.

# Prism blocks: pale white. Placed prism blocks that are visible on camera multiply
# the base score of every block: 1x plus PRISM_MULT_STEP per visible prism block.
const PRISM_COLOR := Color(0.85, 0.92, 1.0)

# Block types come from a shuffled bag that is drawn without replacement and
# refilled when empty. It starts with BAG_START_NORMAL normal blocks; upgrades
# add special blocks to it.
enum BlockType { NORMAL, IMMORTAL, MAGNET, PERFECT, ZOOM, PRISM, ROCK, COLD, TREASURE, BLACKHOLE, SACRIFICE, NEGATIVE, LOCKDOWN, SMALL, MONSTER, COMBO, JACKPOT, TOWER, BOMB, WISH, KARMA, EXTRALIFE, DICE, TWIN, ERASER, CLUTTER, DOCTOR, DESTINY, REAPER, ELITE, SOCIALIST, SPEED, LIGHTNING, RECYCLE, OPTION, SHACKLE, PRECISION, CRIT, LUCKY, FOCUS, HAND, ARROW, SLEEPY, GOLDEN, DIAMOND, MIDAS }
const BAG_START_NORMAL := 5
const BAG_IMMORTAL_PER_UPGRADE := 1  # Added each time Immortal Block is taken.
const BAG_MAGNET_PER_UPGRADE := 1    # Added each time Magnet Block is taken.

# Rounds: you must score ROUND_BASE_TARGET points (x ROUND_GROWTH for every round after) to win a
# round. Winning shows how much money you made, then a shop where money buys blocks; the next
# round continues the same tower. Blocks come only from the shop and from treasure chests.
const ROUND_BASE_TARGET := 10.0
const ROUND_GROWTH := 1.5
# A shop block costs SHOP_BASE_PRICE, plus SHOP_PRICE_STEP for every time you already bought it.
const SHOP_BASE_PRICE := 4
const SHOP_PRICE_STEP := 2
const CHOICES_PER_OFFER := 3
const PERFECT_MULT_STEP := 1.0       # Added to the multiplier per perfect block placed perfectly.
const BAG_PERFECT_PER_UPGRADE := 1   # Added each time Perfect Block is taken.
const BAG_ZOOM_PER_UPGRADE := 1      # Added each time Zoom Block is taken.
const BAG_ROCK_PER_UPGRADE := 1      # Added each time Rock Block is taken.
const BAG_PRISM_PER_UPGRADE := 1     # Added each time Prism Block is taken.
const BAG_COLD_PER_UPGRADE := 1      # Added each time Cold Block is taken.
const BAG_TREASURE_PER_UPGRADE := 1  # Added each time Treasure Block is taken.
const BAG_TOWER_PER_UPGRADE := 1     # Added each time Tower Block is taken.
const BAG_BOMB_PER_UPGRADE := 1      # Added each time Bomb is taken.
const BAG_WISH_PER_UPGRADE := 1      # Added each time Wish is taken.
const BAG_KARMA_PER_UPGRADE := 1     # Added each time Karma is taken.
const BAG_EXTRALIFE_PER_UPGRADE := 1
const BAG_DICE_PER_UPGRADE := 1
const BAG_TWIN_PER_UPGRADE := 1
const BAG_ERASER_PER_UPGRADE := 1
const BAG_DOCTOR_PER_UPGRADE := 1
const BAG_DESTINY_PER_UPGRADE := 1
const BAG_REAPER_PER_UPGRADE := 1
const BAG_ELITE_PER_UPGRADE := 1
const BAG_SOCIALIST_PER_UPGRADE := 1
const BAG_SPEED_PER_UPGRADE := 1
const BAG_LIGHTNING_PER_UPGRADE := 1
const BAG_RECYCLE_PER_UPGRADE := 1
const BAG_OPTION_PER_UPGRADE := 1
const BAG_PRECISION_PER_UPGRADE := 1
const BAG_CRIT_PER_UPGRADE := 1
const BAG_LUCKY_PER_UPGRADE := 1
const BAG_FOCUS_PER_UPGRADE := 1
const BAG_HAND_PER_UPGRADE := 1
const BAG_ARROW_PER_UPGRADE := 1
const BAG_GOLDEN_PER_UPGRADE := 1
const BAG_DIAMOND_PER_UPGRADE := 1
# Whenever blocks are added to your bag, a card pops up over the game for each one (special,
# normal or cursed), one after the other.
const GAIN_MAX_SHOWN := 3     # Cards shown at most per add (a card per block).
const GAIN_HOLD := 0.55       # Seconds a card stays when it is alone...
const GAIN_HOLD_FAST := 0.3   # ...and when several are waiting.
const BAG_COMBO_PER_UPGRADE := 1     # Added each time Combo Block is taken.
const BAG_JACKPOT_PER_UPGRADE := 1   # Added each time Jackpot Block is taken.
const BAG_BLACKHOLE_PER_UPGRADE := 1 # Added each time Black Hole Block is taken.
const BAG_SACRIFICE_PER_UPGRADE := 1 # Added each time Sacrifice Block is taken.

# Cursed Bargain card: adds CURSE_GOOD_COUNT random special blocks and
# CURSE_BAD_COUNT random cursed blocks to the bag.
const CURSE_GOOD_COUNT := 3
const CURSE_BAD_COUNT := 1
const GOOD_TYPES := [
	BlockType.IMMORTAL, BlockType.MAGNET, BlockType.PERFECT, BlockType.ZOOM, BlockType.PRISM,
	BlockType.ROCK, BlockType.COLD, BlockType.TREASURE, BlockType.BLACKHOLE, BlockType.SACRIFICE,
	BlockType.COMBO, BlockType.JACKPOT, BlockType.TOWER,
	BlockType.BOMB, BlockType.WISH, BlockType.KARMA,
	BlockType.EXTRALIFE, BlockType.DICE, BlockType.TWIN, BlockType.ERASER,
	BlockType.DOCTOR, BlockType.DESTINY, BlockType.REAPER, BlockType.ELITE, BlockType.SOCIALIST, BlockType.SPEED, BlockType.LIGHTNING, BlockType.RECYCLE, BlockType.OPTION, BlockType.PRECISION, BlockType.CRIT, BlockType.LUCKY, BlockType.FOCUS, BlockType.HAND, BlockType.ARROW, BlockType.GOLDEN, BlockType.DIAMOND,
]
# What the curse can add. Each outcome puts `count` blocks of `type` in the bag.
const BAD_OUTCOMES := [
	{ "type": BlockType.NEGATIVE, "count": 1, "name": "Negative", "icon": NEGATIVE_ICON },
	{ "type": BlockType.LOCKDOWN, "count": 1, "name": "Lockdown", "icon": LOCKDOWN_ICON },
	{ "type": BlockType.SMALL, "count": 1, "name": "Small", "icon": SMALL_ICON },
	{ "type": BlockType.MONSTER, "count": 1, "name": "Monster", "icon": MONSTER_ICON },
	{ "type": BlockType.CLUTTER, "count": 1, "name": "Clutter", "icon": CLUTTER_ICON },
	{ "type": BlockType.SHACKLE, "count": 1, "name": "Shackle", "icon": SHACKLE_ICON },
	{ "type": BlockType.SLEEPY, "count": 1, "name": "Sleepy", "icon": SLEEPY_ICON },
	{ "type": BlockType.MIDAS, "count": 1, "name": "Midas", "icon": MIDAS_ICON },
]
const BLOCK_NAMES := {
	BlockType.IMMORTAL: "Immortal", BlockType.MAGNET: "Magnet", BlockType.PERFECT: "Perfect",
	BlockType.ZOOM: "Zoom", BlockType.PRISM: "Prism", BlockType.ROCK: "Rock", BlockType.COLD: "Cold",
	BlockType.TREASURE: "Treasure", BlockType.BLACKHOLE: "Black Hole", BlockType.SACRIFICE: "Sacrifice", BlockType.COMBO: "Combo", BlockType.JACKPOT: "Jackpot", BlockType.TOWER: "Tower", BlockType.BOMB: "Bomb", BlockType.WISH: "Wish", BlockType.KARMA: "Karma", BlockType.EXTRALIFE: "Extra Life", BlockType.DICE: "Dice", BlockType.TWIN: "Twin", BlockType.ERASER: "Eraser", BlockType.DOCTOR: "Doctor", BlockType.DESTINY: "Destiny", BlockType.REAPER: "Reaper", BlockType.ELITE: "Elite", BlockType.SOCIALIST: "Socialist", BlockType.SPEED: "Speed", BlockType.LIGHTNING: "Lightning", BlockType.RECYCLE: "Recycle", BlockType.OPTION: "Option", BlockType.PRECISION: "Metal", BlockType.CRIT: "Crit", BlockType.LUCKY: "Lucky", BlockType.FOCUS: "Focus", BlockType.HAND: "Hand", BlockType.ARROW: "Arrow", BlockType.GOLDEN: "Golden", BlockType.DIAMOND: "Diamond",
}
const UPGRADE_COLORS := {
	"immortal": IMMORTAL_COLOR,
	"magnet": MAGNET_COLOR,
	"perfect": PERFECT_COLOR,
	"zoom": ZOOM_COLOR,
	"prism": PRISM_COLOR,
	"rock": ROCK_COLOR,
	"cold": COLD_COLOR,
	"treasure": TREASURE_COLOR,
	"blackhole": BLACKHOLE_COLOR,
	"sacrifice": SACRIFICE_COLOR,
	"combo": COMBO_COLOR,
	"jackpot": JACKPOT_COLOR,
	"tower": TOWER_COLOR,
	"bomb": BOMB_COLOR,
	"wish": WISH_COLOR,
	"karma": KARMA_COLOR,
	"extralife": EXTRALIFE_COLOR,
	"dice": DICE_COLOR,
	"twin": TWIN_COLOR,
	"eraser": ERASER_COLOR,
	"doctor": DOCTOR_COLOR,
	"destiny": DESTINY_COLOR,
	"reaper": REAPER_COLOR,
	"elite": ELITE_COLOR,
	"socialist": SOCIALIST_COLOR,
	"speed": SPEED_COLOR,
	"lightning": LIGHTNING_COLOR,
	"recycle": RECYCLE_COLOR,
	"option": OPTION_COLOR,
	"precision": PRECISION_COLOR,
	"crit": CRIT_COLOR,
	"lucky": LUCKY_COLOR,
	"focus": FOCUS_COLOR,
	"hand": HAND_COLOR,
	"arrow": ARROW_COLOR,
	"golden": GOLDEN_COLOR,
	"diamond": DIAMOND_COLOR,
	"curse": Color(0.55, 0.12, 0.2),
}
const PRISM_MULT_STEP := 1           # Multiplier added per visible prism block.
const UNLIMITED := -1  # max_level value for upgrades that can be taken forever.
const UPGRADES := {
	"immortal": {
		"name": "Immortal",
		"icon": "res://art/immortal.svg",
		"max_level": UNLIMITED,
	},
	"magnet": {
		"name": "Magnet",
		"icon": "res://art/magnet.svg",
		"max_level": UNLIMITED,
	},
	"rock": {
		"name": "Rock",
		"icon": "res://art/rock.svg",
		"max_level": UNLIMITED,
	},
	"zoom": {
		"name": "Zoom",
		"icon": "res://art/zoom.svg",
		"max_level": UNLIMITED,
	},
	"curse": {
		"name": "Cursed Bargain",
		"icon": "res://art/curse.svg",
		"max_level": UNLIMITED,
	},
	"sacrifice": {
		"name": "Sacrifice",
		"icon": "res://art/sacrifice.svg",
		"max_level": UNLIMITED,
	},
	"blackhole": {
		"name": "Black Hole",
		"icon": "res://art/blackhole.svg",
		"max_level": UNLIMITED,
	},
	"jackpot": {
		"name": "Jackpot",
		"icon": "res://art/jackpot.svg",
		"max_level": UNLIMITED,
	},
	"speed": {
		"name": "Speed",
		"icon": "res://art/speed.svg",
		"max_level": UNLIMITED,
	},
	"doctor": {
		"name": "Doctor",
		"icon": "res://art/doctor.svg",
		"max_level": UNLIMITED,
	},
	"destiny": {
		"name": "Destiny",
		"icon": "res://art/destiny.svg",
		"max_level": UNLIMITED,
	},
	"reaper": {
		"name": "Reaper",
		"icon": "res://art/reaper.svg",
		"max_level": UNLIMITED,
	},
	"elite": {
		"name": "Elite",
		"icon": "res://art/elite.svg",
		"max_level": UNLIMITED,
	},
	"socialist": {
		"name": "Socialist",
		"icon": "res://art/socialist.svg",
		"max_level": UNLIMITED,
	},
	"recycle": {
		"name": "Recycle",
		"icon": "res://art/recycle.svg",
		"max_level": UNLIMITED,
	},
	"option": {
		"name": "Option",
		"icon": "res://art/option.svg",
		"max_level": UNLIMITED,
	},
	"precision": {
		"name": "Metal",
		"icon": "res://art/metal.svg",
		"max_level": UNLIMITED,
	},
	"crit": {
		"name": "Crit",
		"icon": "res://art/crit.svg",
		"max_level": UNLIMITED,
	},
	"lucky": {
		"name": "Lucky",
		"icon": "res://art/lucky.svg",
		"max_level": UNLIMITED,
	},
	"focus": {
		"name": "Focus",
		"icon": "res://art/focus.svg",
		"max_level": UNLIMITED,
	},
	"hand": {
		"name": "Hand",
		"icon": "res://art/hand.svg",
		"max_level": UNLIMITED,
	},
	"arrow": {
		"name": "Arrow",
		"icon": "res://art/arrow.svg",
		"max_level": UNLIMITED,
	},
	"golden": {
		"name": "Golden",
		"icon": "res://art/golden.svg",
		"max_level": UNLIMITED,
	},
	"diamond": {
		"name": "Diamond",
		"icon": "res://art/diamond.svg",
		"max_level": UNLIMITED,
	},
	"lightning": {
		"name": "Lightning",
		"icon": "res://art/lightning.svg",
		"max_level": UNLIMITED,
	},
	"extralife": {
		"name": "Extra Life",
		"icon": "res://art/extralife.svg",
		"max_level": UNLIMITED,
	},
	"dice": {
		"name": "Dice",
		"icon": "res://art/dice.svg",
		"max_level": UNLIMITED,
	},
	"twin": {
		"name": "Twin",
		"icon": "res://art/twin.svg",
		"max_level": UNLIMITED,
	},
	"eraser": {
		"name": "Eraser",
		"icon": "res://art/eraser.svg",
		"max_level": UNLIMITED,
	},
	"karma": {
		"name": "Karma",
		"icon": "res://art/karma.svg",
		"max_level": UNLIMITED,
	},
	"wish": {
		"name": "Wish",
		"icon": "res://art/wish.svg",
		"max_level": UNLIMITED,
	},
	"bomb": {
		"name": "Bomb",
		"icon": "res://art/bomb.svg",
		"max_level": UNLIMITED,
	},
	"tower": {
		"name": "Tower",
		"icon": "res://art/tower.svg",
		"max_level": UNLIMITED,
	},
	"combo": {
		"name": "Combo",
		"icon": "res://art/combo.svg",
		"max_level": UNLIMITED,
	},
	"treasure": {
		"name": "Treasure",
		"icon": "res://art/treasure.svg",
		"max_level": UNLIMITED,
	},
	"cold": {
		"name": "Cold",
		"icon": "res://art/cold.svg",
		"max_level": UNLIMITED,
	},
	"prism": {
		"name": "Prism",
		"icon": "res://art/prism.svg",
		"max_level": UNLIMITED,
	},
	"perfect": {
		"name": "Perfect",
		"icon": "res://art/perfect.svg",
		"max_level": UNLIMITED,
	},
}
const SAVE_PATH := "user://save.cfg"

enum State { READY, PLAYING, UPGRADE, PAUSED, OVER, SUCCESS, SHOP }

var state: State = State.READY
var score := 0.0 # Points shown to the player (and saved as the best). Can be fractional.
var removed_height := 0  # Blocks demolished by bombs this run; the speed forgets them.
var money := 0  # Dollars: from round payouts, golden and diamond blocks. Spent in the shop.
var blocks := 0  # Blocks placed; drives speed, colors and when upgrades are offered.
var best := 0.0
# Saved between runs: the codex and the other "best" stats.
var discovered: Dictionary = {}     # codex key (block id) -> true
var stat_best_blocks := 0           # Tallest tower (blocks placed).
var stat_best_streak := 0           # Longest streak of perfect placements.
var stat_best_block := 0.0          # Most points from a single block.
var stat_runs := 0                  # Runs played.
var codex_open := false
var sfx: Sfx             # Sound effects (sfx.gd).
var music: Music         # Background music (music.gd).
var sound_on := true     # Saved: the sound toggle.
var sound_button: Button
var pause_sound_button: Button  # Sound toggle inside the pause menu.
var codex_button: Button
var perfect_mult := 1.0  # Multiplier on every block's points; perfect blocks placed perfectly raise it for the rest of the run.

# Tower bookkeeping: each entry is { "pos": Vector3 (center), "size": Vector2 (x, z) }.
var tower: Array[Dictionary] = []
var moving: MeshInstance3D
var moving_axis := 0          # 0 = slides along X, 1 = slides along Z
var moving_dir := 1.0
var moving_size := START_SIZE
var debris: Array[Dictionary] = []
var moving_immortal := false
var moving_magnet := false
var moving_perfect := false
var moving_zoom := false
var moving_rock := false
var base_points := 1  # Points a normal block scores; Rock blocks raise it.
var moving_prism := false
var moving_cold := false
var moving_treasure := false
var moving_combo := false
var moving_tower := false
var moving_bomb := false
var moving_wish := false
var moving_karma := false
var moving_extralife := false
var moving_dice := false
var moving_twin := false
var moving_eraser := false
var moving_clutter := false
var moving_shackle := false
var moving_sleepy := false
var moving_midas := false
var gold_next := false  # A cursed Midas was placed: the next hand turns to gold.
var moving_doctor := false
var moving_destiny := false
var moving_reaper := false
var moving_elite := false
var moving_socialist := false
var moving_speed := false
var moving_lightning := false
var moving_recycle := false
var moving_option := false
var moving_precision := false
var moving_crit := false
var moving_lucky := false
var moving_focus := false
var moving_hand := false
var moving_arrow := false
var moving_golden := false
var moving_diamond := false
var diamond_reward := 0  # Dollars every perfect placement gives (diamond blocks raise it).
var round_blocks := 0    # Blocks placed this round (the speed bonus counts them).
var arrow_bonus := 0  # Extra points every block scores for going straight (see ARROW_COLOR).
var moving_bounces := 0  # Times the moving block has turned around at the end of the track.
var focus_bonus := 0  # Extra block options on the next turn only.
var lucky_chance := 0.0  # Chance that a placed block scores LUCKY_MULT times.
var perfect_place_mult := PERFECT_PLACE_MULT  # What a perfect placement multiplies a block's points by.
var option_count := 1          # Blocks you are dealt each turn; you play one of them.
var hand: Array[int] = []      # This turn's block options (BlockType each).
var hand_bag: Array[bool] = [] # Whether each option was drawn from the bag (so it can go back).
var hand_sel := 0              # Which option is sliding.
var draw_from_bag := true      # Whether the last _draw_block_type() came out of the bag.
var hand_row: HBoxContainer
var hand_scroll: ScrollContainer
var hand_caption: Label
var hand_caption_tween: Tween
var over_label: Label
var hud_layer: Control  # The HUD: hidden while a menu is open (title, upgrade, pause, game over).
var last_tap_msec := 0
var special_history: Array = []  # Replayable special blocks placed this run: { type, perfect, points }.
var run_gen := 0  # Bumped on every restart so old lightning strikes stop.
var speed_boost := 1.0  # Slide speed multiplier from speed blocks.
var life_slow := 1.0    # Slide speed multiplier from used extra lives (below 1).
var speed_blocks := 0   # Speed blocks placed this run.
var speed_label: Label
var moving_type := 0  # BlockType of the sliding block.
var destiny_left := 0  # Blocks that are guaranteed to be good special blocks.
var destiny_label: Label
var snail_label: Label
var lives := 0  # Extra lives: each saves you from one death.
var twin_stack := 0  # Twin blocks placed in a row: the next block scores x2 for each.
var erased_count := 0  # Cursed blocks removed by eraser blocks this run.
var lives_label: Label
var perfect_label: Label
var twin_label: Label
var cursed_placed := 0  # Cursed blocks placed this run.
var cursed_label: Label
var wish_points := 0
var wish_button: Button
var moving_jackpot := false
var jackpot_pot := 0.0  # Points stored by jackpot blocks that missed.
var jackpot_misses := 0  # Misses since the last win; multiplies the payout.
var pot_label: Label
var perfect_streak := 0  # Blocks in a row placed perfectly.
var streak_label: Label
var height_label: Label
var money_label: Label
var moving_blackhole := false
var moving_sacrifice := false
var moving_negative := false
var moving_lockdown := false
var moving_small := false
var moving_monster := false
var monster_hp := 0  # Taps left.
var monster_hits := 0  # Perfect taps so far.
var lockdown_left := 0  # Blocks left that can only be normal.
var lockdown_label: Label
var vfx_plate: MeshInstance3D       # Reused perfect-placement flash plate.
var vfx_plate_mat: StandardMaterial3D
var vfx_sparks: CPUParticles3D       # Reused perfect-placement sparkle burst.
var vfx_tween: Tween
var toast_text := ""  # Message to flash when play resumes after an upgrade choice.
var blackholes: Array[Vector3] = []  # World positions of placed black holes.
var treasure_pending := false      # A treasure block was just placed perfectly.
var pending_offers: Array[String] = []  # Titles of upgrade offers still to show.
var cold_count := 0  # Cold blocks placed this run.
var magnet_label: Label
var prism_label: Label
var over_time := -1.0    # Seconds since game over (-1 = not over).
var over_duration := 3.0
var over_from_y := 0.0
var view_scale := 1.0    # Camera view scale (1 = normal).
var slide_range := 4.5  # Half the slide path of the current block: SLIDE_RANGE_FACTOR x its length.
var z_stretch := 1.0  # Total length/width stretch applied by zoom blocks so far.
var upgrade_levels: Dictionary = {}  # upgrade id -> times taken (blocks a curse gave count too)
var cursed_taken: Dictionary = {}    # cursed outcome name -> times received
var bag_template: Dictionary = {}    # BlockType -> how many are in a full bag
var bag: Array[int] = []             # Block types still to be drawn this round
var round_num := 1                  # Current round (1 = the first).
var round_target := ROUND_BASE_TARGET  # Points to make this round.
var round_start_score := 0.0        # Score when this round began.
var round_earned := 0               # Money made this round.
var shop_bought: Dictionary = {}    # upgrade id -> times bought in the shop (prices rise with it)
var shop_offers: Array[String] = [] # What the shop sells this time.
var upgrade_root: Control
var upgrade_box: VBoxContainer
var pause_button: Button
var play_button: Button   # Title screen.
var seed_edit: LineEdit   # Seed of the next run (title and game over screens). Empty = random.
var run_seed := 0         # Seed of the current run.
var fx_rng := RandomNumberGenerator.new()  # Randomness that must not touch the run's seeded dice (shake, new seeds).
var retry_button: Button  # Game over screen.
var over_manual := false  # Game over: the player is sliding the view up and down the tower.
var over_cam_y := 0.0     # Game over: the height the camera looks at.
var bag_button: Button  # Game over screen: shows what was in your bag.
var bag_open := false
var pause_root: Control
var pause_dim: ColorRect  # The dark layer behind the pause/bag/wish panels.
var pause_box: VBoxContainer

var camera: Camera3D
var env: Environment
var tower_root: Node3D
var score_label: Label
var hint_label: Label
var gain_panel: PanelContainer  # Pop-up card for a block you gained.
var gain_swatch: ColorRect
var gain_icon: TextureRect
var gain_name: Label
var gain_tag: Label
var gain_queue: Array[int] = []
var gain_busy := false
var curse_flash: ColorRect  # Full screen red flash when a chest turns out cursed.
var shake := 0.0  # Camera shake strength, fades out.
var best_label: Label
var upgrade_label: Label
var upgrade_bar: ProgressBar


func _ready() -> void:
	sfx = Sfx.new()
	add_child(sfx)
	music = Music.new()
	add_child(music)
	_load_best()
	sfx.enabled = sound_on
	music.enabled = sound_on
	_build_world()
	_build_ui()
	_setup_vfx()
	_reset()
	# Draw the effect once, almost invisible, so the renderer builds its shaders now
	# instead of stuttering the first time you land a perfect block.
	_perfect_vfx(Vector3.ZERO, START_SIZE, Color.WHITE, 0.02)


# ---------------------------------------------------------------- setup ----

func _build_world() -> void:
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(1, 1, 1)
	env.ambient_light_energy = 0.55
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -35, 0)
	sun.light_energy = 0.9
	add_child(sun)

	camera = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.keep_aspect = Camera3D.KEEP_HEIGHT
	camera.size = VIEW_HEIGHT
	camera.near = 0.1
	camera.far = 200.0
	add_child(camera)

	tower_root = Node3D.new()
	add_child(tower_root)


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	layer.process_mode = Node.PROCESS_MODE_ALWAYS  # The UI keeps working while the game is paused.
	add_child(layer)

	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(root)

	score_label = Label.new()
	score_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	score_label.offset_top = 80
	score_label.offset_bottom = 240
	score_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	score_label.add_theme_font_size_override("font_size", 120)
	score_label.add_theme_color_override("font_color", Color(1, 1, 1, 0.95))
	score_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(score_label)

	best_label = Label.new()
	best_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	best_label.offset_top = 30
	best_label.offset_bottom = 80
	best_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	best_label.add_theme_font_size_override("font_size", 32)
	best_label.add_theme_color_override("font_color", Color(1, 1, 1, 0.7))
	best_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(best_label)

	pause_button = Button.new()
	pause_button.text = "II"
	pause_button.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	pause_button.offset_left = -96
	pause_button.offset_right = -16
	pause_button.offset_top = 16
	pause_button.offset_bottom = 96
	pause_button.add_theme_font_size_override("font_size", 36)
	pause_button.visible = false
	pause_button.pressed.connect(_pause)
	root.add_child(pause_button)

	wish_button = Button.new()
	wish_button.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	wish_button.offset_left = -296
	wish_button.offset_right = -112
	wish_button.offset_top = 16
	wish_button.offset_bottom = 96
	wish_button.add_theme_font_size_override("font_size", 32)
	wish_button.visible = false
	wish_button.pressed.connect(_use_wish)
	wish_button.tooltip_text = "A wish discards the block option you have selected and draws a new one in its place. Each use costs one wish."
	root.add_child(wish_button)

	# The block options for this turn, as cards along the bottom. The selected one is bigger.
	hand_scroll = ScrollContainer.new()
	# A slim strip in the bottom left: the bottom right stays free for tapping to place blocks.
	hand_scroll.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	hand_scroll.grow_vertical = Control.GROW_DIRECTION_BEGIN
	hand_scroll.offset_left = 15
	hand_scroll.offset_right = 15 + HAND_STRIP_WIDTH
	hand_scroll.offset_bottom = -24
	hand_scroll.custom_minimum_size = Vector2(HAND_STRIP_WIDTH, HAND_STRIP_HEIGHT)
	hand_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	hand_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	hand_scroll.mouse_filter = Control.MOUSE_FILTER_PASS  # Taps beside the cards still place the block.
	hand_scroll.visible = false
	root.add_child(hand_scroll)
	hand_row = HBoxContainer.new()
	hand_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hand_row.alignment = BoxContainer.ALIGNMENT_BEGIN
	hand_row.add_theme_constant_override("separation", 10)
	hand_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hand_scroll.add_child(hand_row)
	# The selected block's description: shows for a moment on each new selection or turn.
	hand_caption = Label.new()
	hand_caption.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	hand_caption.grow_vertical = Control.GROW_DIRECTION_BEGIN
	hand_caption.offset_left = 15
	hand_caption.offset_right = 15 + HAND_CAPTION_WIDTH
	hand_caption.offset_bottom = -24 - HAND_STRIP_HEIGHT - 8
	hand_caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hand_caption.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	hand_caption.add_theme_font_size_override("font_size", 24)
	hand_caption.add_theme_color_override("font_color", Color(1, 1, 1, 0.95))
	hand_caption.add_theme_constant_override("outline_size", 8)
	hand_caption.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.55))
	hand_caption.mouse_filter = Control.MOUSE_FILTER_IGNORE  # Taps go through it.
	hand_caption.modulate.a = 0.0
	root.add_child(hand_caption)

	play_button = Button.new()
	play_button.text = "PLAY"
	play_button.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	play_button.offset_left = -170
	play_button.offset_right = 170
	play_button.offset_top = 40
	play_button.offset_bottom = 150
	play_button.add_theme_font_size_override("font_size", 52)
	play_button.visible = false
	play_button.pressed.connect(_on_play_pressed)
	root.add_child(play_button)

	codex_button = Button.new()
	codex_button.icon = load("res://art/book.svg") as Texture2D
	codex_button.expand_icon = true
	codex_button.tooltip_text = "Codex"
	codex_button.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	codex_button.offset_left = 16
	codex_button.offset_right = 96
	codex_button.offset_top = 16
	codex_button.offset_bottom = 96
	codex_button.visible = false
	codex_button.pressed.connect(_open_codex)
	root.add_child(codex_button)

	sound_button = Button.new()
	sound_button.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	sound_button.offset_left = 16
	sound_button.offset_right = 96
	sound_button.offset_top = 106
	sound_button.offset_bottom = 186
	sound_button.expand_icon = true
	sound_button.tooltip_text = "Sound"
	sound_button.visible = false
	sound_button.pressed.connect(_toggle_sound)
	root.add_child(sound_button)

	seed_edit = LineEdit.new()
	seed_edit.placeholder_text = "Seed (random)"
	seed_edit.max_length = 12
	seed_edit.alignment = HORIZONTAL_ALIGNMENT_CENTER
	seed_edit.add_theme_font_size_override("font_size", 34)
	seed_edit.visible = false
	seed_edit.text_submitted.connect(_on_seed_submitted)
	root.add_child(seed_edit)

	retry_button = Button.new()
	retry_button.text = "RETRY"
	retry_button.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	retry_button.offset_left = -170
	retry_button.offset_right = 170
	retry_button.offset_top = -250
	retry_button.offset_bottom = -130
	retry_button.add_theme_font_size_override("font_size", 52)
	retry_button.visible = false
	retry_button.pressed.connect(_on_retry_pressed)
	root.add_child(retry_button)

	bag_button = Button.new()
	bag_button.icon = load("res://art/bag.svg") as Texture2D
	bag_button.expand_icon = true
	bag_button.tooltip_text = "See my bag"
	bag_button.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	bag_button.offset_left = 16
	bag_button.offset_right = 96
	bag_button.offset_top = 196
	bag_button.offset_bottom = 276
	bag_button.visible = false
	bag_button.pressed.connect(_show_bag)
	root.add_child(bag_button)

	upgrade_label = Label.new()
	upgrade_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	upgrade_label.offset_top = 245
	upgrade_label.offset_bottom = 285
	upgrade_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	upgrade_label.add_theme_font_size_override("font_size", 26)
	upgrade_label.add_theme_color_override("font_color", Color(1, 1, 1, 0.8))
	upgrade_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(upgrade_label)

	upgrade_bar = ProgressBar.new()
	upgrade_bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	upgrade_bar.offset_left = -180
	upgrade_bar.offset_right = 180
	upgrade_bar.offset_top = 292
	upgrade_bar.offset_bottom = 304
	upgrade_bar.show_percentage = false
	upgrade_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(upgrade_bar)

	lockdown_label = Label.new()
	lockdown_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	lockdown_label.offset_top = 450
	lockdown_label.offset_bottom = 490
	lockdown_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lockdown_label.add_theme_font_size_override("font_size", 28)
	lockdown_label.add_theme_color_override("font_color", LOCKDOWN_COLOR)
	lockdown_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lockdown_label.visible = false
	root.add_child(lockdown_label)

	# When this build was made (stamped by CI), tiny, in the bottom right corner.
	var build_label := Label.new()
	build_label.text = "build " + BuildInfo.STAMP
	build_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	build_label.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	build_label.grow_vertical = Control.GROW_DIRECTION_BEGIN
	build_label.offset_right = -16
	build_label.offset_bottom = -8
	build_label.add_theme_font_size_override("font_size", 16)
	build_label.modulate = Color(1, 1, 1, 0.55)
	build_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(build_label)

	# Stats in the top left corner, stacked. Hidden labels take no room.
	var hud_box := VBoxContainer.new()
	hud_box.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	hud_box.offset_left = 24
	hud_box.offset_top = 24
	hud_box.add_theme_constant_override("separation", 2)
	hud_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(hud_box)
	height_label = _hud_label(hud_box, Color(1, 1, 1, 0.9))
	money_label = _hud_label(hud_box, MONEY_COLOR)
	streak_label = _hud_label(hud_box, COMBO_COLOR)
	pot_label = _hud_label(hud_box, JACKPOT_COLOR)
	perfect_label = _hud_label(hud_box, PERFECT_COLOR)
	cursed_label = _hud_label(hud_box, CURSED_COUNT_COLOR)
	lives_label = _hud_label(hud_box, EXTRALIFE_COLOR)
	lives_label.mouse_filter = Control.MOUSE_FILTER_PASS  # So hovering shows the tooltip.
	lives_label.tooltip_text = "An extra life saves you the next time you would die: the block that missed falls away and you carry on. Using it slows the game, and the top block grows to at least half the size of the first block."
	speed_label = _hud_label(hud_box, SPEED_COLOR)
	destiny_label = _hud_label(hud_box, DESTINY_COLOR.lightened(0.4))
	snail_label = _hud_label(hud_box, COLD_COLOR)
	twin_label = _hud_label(hud_box, TWIN_COLOR)
	prism_label = _hud_label(hud_box, PRISM_COLOR)
	magnet_label = _hud_label(hud_box, MAGNET_COLOR)
	gain_panel = PanelContainer.new()
	gain_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	gain_panel.offset_left = -200
	gain_panel.offset_right = 200
	gain_panel.offset_top = -340
	gain_panel.offset_bottom = -40
	gain_panel.pivot_offset = Vector2(200, 150)
	gain_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gain_panel.visible = false
	var gain_style := StyleBoxFlat.new()
	gain_style.bg_color = Color(0.05, 0.07, 0.1, 0.88)
	gain_style.set_corner_radius_all(28)
	gain_style.set_content_margin_all(24)
	gain_panel.add_theme_stylebox_override("panel", gain_style)
	var gain_box := VBoxContainer.new()
	gain_box.alignment = BoxContainer.ALIGNMENT_CENTER
	gain_box.add_theme_constant_override("separation", 10)
	gain_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gain_panel.add_child(gain_box)
	gain_icon = TextureRect.new()
	gain_icon.custom_minimum_size = Vector2(150, 150)
	gain_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	gain_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	gain_icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	gain_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gain_box.add_child(gain_icon)
	gain_swatch = ColorRect.new()
	gain_swatch.custom_minimum_size = Vector2(110, 110)
	gain_swatch.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	gain_swatch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gain_box.add_child(gain_swatch)
	gain_name = Label.new()
	gain_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	gain_name.add_theme_font_size_override("font_size", 46)
	gain_box.add_child(gain_name)
	gain_tag = Label.new()
	gain_tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	gain_tag.add_theme_font_size_override("font_size", 28)
	gain_box.add_child(gain_tag)
	root.add_child(gain_panel)

	curse_flash = ColorRect.new()
	curse_flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	curse_flash.color = Color(0.7, 0.0, 0.15)
	curse_flash.modulate.a = 0.0
	curse_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(curse_flash)

	# Everything that is HUD (not a menu button) goes in one layer, shown only while playing.
	hud_layer = Control.new()
	hud_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(hud_layer)
	root.move_child(hud_layer, score_label.get_index())
	for hud_node in [score_label, best_label, pause_button, wish_button, hand_scroll, hand_caption, upgrade_label, upgrade_bar, lockdown_label, hud_box]:
		hud_node.reparent(hud_layer, false)

	hint_label = Label.new()
	hint_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	hint_label.offset_top = -260
	hint_label.offset_bottom = -120
	hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hint_label.add_theme_font_size_override("font_size", 44)
	hint_label.add_theme_color_override("font_color", Color(1, 1, 1, 0.9))
	hint_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(hint_label)

	# Game over summary, at the top so it never sits under the buttons.
	over_label = Label.new()
	over_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	over_label.offset_top = 130
	over_label.offset_bottom = 400
	over_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	over_label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	over_label.add_theme_font_size_override("font_size", 52)
	over_label.add_theme_color_override("font_color", Color(1, 1, 1, 0.92))
	over_label.add_theme_constant_override("outline_size", 8)
	over_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.35))
	over_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	over_label.visible = false
	root.add_child(over_label)


	# Upgrade-choice overlay (hidden until a choice is offered).
	upgrade_root = Control.new()
	upgrade_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	upgrade_root.visible = false
	root.add_child(upgrade_root)
	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0, 0, 0, 0.55)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP  # Swallow taps so the game doesn't react.
	upgrade_root.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	upgrade_root.add_child(center)
	upgrade_box = VBoxContainer.new()
	upgrade_box.custom_minimum_size = Vector2(680, 0)
	upgrade_box.add_theme_constant_override("separation", 24)
	center.add_child(upgrade_box)

	# Pause overlay: lists the upgrades you own. Rebuilt every time it opens.
	pause_root = Control.new()
	pause_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pause_root.visible = false
	root.add_child(pause_root)
	pause_dim = ColorRect.new()
	pause_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pause_dim.color = Color(0, 0, 0, 0.65)
	pause_dim.mouse_filter = Control.MOUSE_FILTER_STOP
	pause_root.add_child(pause_dim)
	var pause_center := CenterContainer.new()
	pause_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pause_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pause_root.add_child(pause_center)
	pause_box = VBoxContainer.new()
	pause_box.custom_minimum_size = Vector2(560, 0)
	pause_box.add_theme_constant_override("separation", 14)
	pause_center.add_child(pause_box)


# ---------------------------------------------------------------- state ----

func _reset() -> void:
	_apply_seed()
	gain_queue.clear()
	get_tree().paused = false
	pause_root.visible = false
	bag_open = false
	codex_open = false
	for c in tower_root.get_children():
		c.queue_free()
	tower.clear()
	debris.clear()
	score = 0.0
	perfect_mult = 1.0
	lucky_chance = 0.0
	focus_bonus = 0
	arrow_bonus = 0
	diamond_reward = 0
	round_blocks = 0
	gold_next = false
	perfect_place_mult = PERFECT_PLACE_MULT
	base_points = 1
	cold_count = 0
	blackholes.clear()
	lockdown_left = 0
	perfect_streak = 0
	jackpot_pot = 0.0
	jackpot_misses = 0
	treasure_pending = false
	special_history.clear()
	run_gen += 1
	pending_offers.clear()
	blocks = 0
	money = 0
	wish_points = 0
	option_count = 1
	hand.clear()
	hand_bag.clear()
	hand_sel = 0
	cursed_placed = 0
	lives = 0
	twin_stack = 0
	erased_count = 0
	destiny_left = 0
	speed_boost = 1.0
	speed_blocks = 0
	life_slow = 1.0
	moving = null
	moving_axis = 0
	z_stretch = 1.0
	over_time = -1.0
	over_manual = false
	view_scale = 1.0
	upgrade_levels.clear()
	cursed_taken.clear()
	bag_template = { BlockType.NORMAL: BAG_START_NORMAL }
	_refill_bag()
	round_num = 1
	round_target = _round_target(1)
	round_start_score = 0.0
	round_earned = 0
	shop_bought.clear()
	shop_offers.clear()
	removed_height = 0
	upgrade_root.visible = false
	state = State.READY

	# Foundation block.
	_add_tower_block(Vector3(0, 0, 0), START_SIZE, 0)
	_set_background(0)
	_spawn_moving()
	_update_ui()
	camera.look_at_from_position(_camera_target(0.0) + Vector3(10, 10, 10), _camera_target(0.0))


## Starts the run's random numbers from the seed in the seed box: a number is used as is, other
## text is hashed, and an empty box picks a fresh random seed. The same seed deals the same bag
## order and rolls (it diverges once you make different choices).
func _apply_seed() -> void:
	var text := seed_edit.text.strip_edges() if seed_edit else ""
	if text.is_empty():
		fx_rng.randomize()
		run_seed = fx_rng.randi() % 1000000
	elif text.is_valid_int():
		run_seed = absi(text.to_int())
	else:
		run_seed = absi(hash(text))
	seed(run_seed)


func _on_seed_submitted(_text: String) -> void:
	if state == State.READY:
		_begin_run()
	else:
		seed_edit.release_focus()


## Starts a run from the title screen: rebuilds the tower from the chosen seed first.
func _begin_run() -> void:
	if state != State.READY or codex_open:
		return
	seed_edit.release_focus()
	_reset()
	_start()


func _start() -> void:
	state = State.PLAYING
	_show_hand_caption()
	_update_ui()


func _game_over() -> void:
	if lives > 0 and state == State.PLAYING and moving:
		# An extra life: the block that missed just falls away, and you carry on.
		lives -= 1
		life_slow *= 1.0 - LIFE_SLOW
		_life_resize_top()
		_perfect_vfx(moving.global_position, moving_size, EXTRALIFE_COLOR)  # Burst where the block was.
		_flash(EXTRALIFE_COLOR, 0.35)
		_make_debris(moving.global_position, moving_size, moving.get_meta("color"))
		moving.queue_free()
		moving = null
		_spawn_moving()
		_show_toast("EXTRA LIFE USED", Color(1.0, 0.7, 0.78))
		sfx.play("life")
		return
	state = State.OVER
	sfx.play("over")
	# The block you missed with just falls away.
	if moving:
		_make_debris(moving.global_position, moving_size, moving.get_meta("color"))
		moving.queue_free()
		moving = null
	if score > best:
		best = score
	stat_best_blocks = maxi(stat_best_blocks, blocks)
	stat_runs += 1
	_save_best()
	# Start the slow fly-down the tower so you can admire it.
	over_from_y = tower.back()["pos"].y
	over_duration = clampf(over_from_y * GAME_OVER_SECONDS_PER_UNIT, GAME_OVER_MIN_SECONDS, GAME_OVER_MAX_SECONDS)
	over_time = 0.0
	over_manual = false
	over_cam_y = over_from_y
	_update_ui()


## Whole numbers without a decimal point, otherwise one decimal (e.g. 12 or 12.5).
func _fmt_points(value: float) -> String:
	return str(int(ceilf(value - 0.0001)))  # Points are always rounded up.


## Pauses the game and shows the upgrades you own.
func _pause() -> void:
	if state != State.PLAYING:
		return
	state = State.PAUSED
	get_tree().paused = true
	hud_layer.visible = false
	pause_button.visible = false
	for c in pause_box.get_children():
		c.queue_free()
	var title := Label.new()
	title.text = "PAUSED"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 52)
	pause_box.add_child(title)
	pause_box.add_child(_owned_cards_view())
	var resume := Button.new()
	resume.text = "Resume"
	resume.custom_minimum_size = Vector2(300, 90)
	resume.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	resume.add_theme_font_size_override("font_size", 34)
	resume.pressed.connect(_resume)
	pause_sound_button = Button.new()
	pause_sound_button.custom_minimum_size = Vector2(90, 90)
	pause_sound_button.expand_icon = true
	pause_sound_button.icon = _sound_icon()
	pause_sound_button.tooltip_text = "Sound"
	pause_sound_button.pressed.connect(_toggle_sound)
	var pause_row := HBoxContainer.new()
	pause_row.alignment = BoxContainer.ALIGNMENT_CENTER
	pause_row.add_theme_constant_override("separation", 20)
	pause_row.add_child(resume)
	pause_row.add_child(pause_sound_button)
	pause_box.add_child(pause_row)
	pause_root.visible = true


## The blocks you own as a row of cards that scrolls sideways (used by the pause menu and the
## game over bag).
func _owned_cards_view() -> Control:
	var owned := 0
	var cards := HBoxContainer.new()
	cards.add_theme_constant_override("separation", 14)
	for id in UPGRADES:
		var level := int(upgrade_levels.get(id, 0))
		if id == "curse" or level <= 0:
			continue  # The curse card itself is not listed, only the blocks it gave.
		owned += 1
		cards.add_child(_make_owned_card(str(UPGRADES[id]["name"]), str(UPGRADES[id]["icon"]), _upgrade_color(id), "x%d" % level, _upgrade_desc(id)))
	for outcome in BAD_OUTCOMES:
		var count := int(cursed_taken.get(outcome["name"], 0))
		if count <= 0:
			continue
		owned += 1
		cards.add_child(_make_owned_card(str(outcome["name"]), str(outcome["icon"]), _cursed_card_color(int(outcome["type"])), "CURSED  x%d" % count, _cursed_desc(str(outcome["name"]))))
	if owned == 0:
		var none := Label.new()
		none.text = "No blocks yet"
		none.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		none.add_theme_font_size_override("font_size", 28)
		none.modulate = Color(1, 1, 1, 0.7)
		return none
	else:
		# The cards scroll sideways (swipe or drag).
		var scroll := ScrollContainer.new()
		# As wide as the cards need, up to the width of the screen: a big screen shows them all.
		var content_w := owned * 216.0 + (owned - 1) * 14.0
		var avail_w := get_viewport().get_visible_rect().size.x - 60.0
		var shown_w := maxf(minf(content_w, avail_w), 560.0)
		scroll.custom_minimum_size = Vector2(shown_w, 540)
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
		scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		scroll.add_child(cards)
		return scroll


## Marks a block as seen for good (shown in the codex from now on).
func _discover_id(id: String) -> void:
	if discovered.has(id):
		return
	discovered[id] = true
	_save_best()


func _discover_type(type: int) -> void:
	if type == BlockType.NORMAL:
		return
	for outcome in BAD_OUTCOMES:
		if int(outcome["type"]) == type:
			_discover_id(str(outcome["name"]).to_lower())
			return
	_discover_id(BlockType.keys()[type].to_lower())


## The codex: your best stats and a card for every block you have discovered (the rest stay hidden).
func _open_codex() -> void:
	sfx.play("click")
	if state != State.READY and state != State.OVER:
		return
	codex_open = true
	_update_ui()  # Hides the other menu (play/retry, seed, bag, sound, score) while the codex is open.
	for c in pause_box.get_children():
		c.queue_free()
	var title := Label.new()
	title.text = "CODEX"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 52)
	pause_box.add_child(title)
	var stats := Label.new()
	stats.text = "HIGH SCORE  %s\nTALLEST TOWER  %d blocks\nLONGEST PERFECT STREAK  %d\nBEST SINGLE BLOCK  %s\nRUNS PLAYED  %d" % [
		_fmt_points(best), stat_best_blocks, stat_best_streak, _fmt_points(stat_best_block), stat_runs]
	stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stats.add_theme_font_size_override("font_size", 26)
	pause_box.add_child(stats)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	var total := 0
	var found := 0
	for id in UPGRADES:
		if id == "curse":
			continue
		total += 1
		if discovered.has(id):
			found += 1
			grid.add_child(_make_codex_card(str(UPGRADES[id]["name"]), str(UPGRADES[id]["icon"]), _upgrade_color(id), "", _upgrade_desc(id)))
		else:
			grid.add_child(_make_hidden_card())
	for outcome in BAD_OUTCOMES:
		total += 1
		if discovered.has(str(outcome["name"]).to_lower()):
			found += 1
			grid.add_child(_make_codex_card(str(outcome["name"]), str(outcome["icon"]), _cursed_card_color(int(outcome["type"])), "CURSED", _cursed_desc(str(outcome["name"]))))
		else:
			grid.add_child(_make_hidden_card())
	var count := Label.new()
	count.text = "%d / %d discovered" % [found, total]
	count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	count.add_theme_font_size_override("font_size", 28)
	count.modulate = Color(1, 1, 1, 0.7)
	pause_box.add_child(count)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(3 * 216.0 + 2 * 14.0 + 16.0, 640)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.add_child(grid)
	pause_box.add_child(scroll)
	var close := Button.new()
	close.text = "Close"
	close.custom_minimum_size = Vector2(240, 90)
	close.add_theme_font_size_override("font_size", 34)
	close.pressed.connect(_close_codex)
	var clear := Button.new()
	clear.text = "Clear data"
	clear.custom_minimum_size = Vector2(240, 90)
	clear.add_theme_font_size_override("font_size", 28)
	clear.pressed.connect(_on_clear_data_pressed.bind(clear))
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 20)
	buttons.add_child(close)
	buttons.add_child(clear)
	pause_box.add_child(buttons)
	pause_root.visible = true


## Clear data: asks for a second tap (within 3 seconds) before wiping the best stats and the
## discovered blocks. The sound setting stays.
func _on_clear_data_pressed(button: Button) -> void:
	sfx.play("click")
	if not button.has_meta("armed"):
		button.set_meta("armed", true)
		button.text = "Sure? Tap again"
		get_tree().create_timer(3.0).timeout.connect(func() -> void:
			if is_instance_valid(button) and button.has_meta("armed"):
				button.remove_meta("armed")
				button.text = "Clear data")
		return
	best = 0.0
	stat_best_blocks = 0
	stat_best_streak = 0
	stat_best_block = 0.0
	stat_runs = 0
	discovered.clear()
	_save_best()
	_open_codex()  # Rebuilds the codex: empty stats, every card hidden again.


func _close_codex() -> void:
	codex_open = false
	pause_root.visible = false
	_update_ui()


## A compact card for the codex: same look as the other cards, but only as tall as its text needs.
func _make_codex_card(card_name: String, icon_path: String, color: Color, tag: String, desc: String) -> PanelContainer:
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(216, 0)
	card.mouse_filter = Control.MOUSE_FILTER_PASS  # Let drags reach the scroll container.
	var sb := _card_style(color)
	sb.set_content_margin_all(10)
	card.add_theme_stylebox_override("panel", sb)
	var ink := _card_ink(color)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tex: Texture2D = load(icon_path) as Texture2D if icon_path != "" else null
	if tex:
		var icon := TextureRect.new()
		icon.texture = tex
		icon.custom_minimum_size = Vector2(0, 64)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(icon)
	box.add_child(_card_label(card_name.to_upper(), 20, 1.0, ink))
	if tag != "":
		box.add_child(_card_label(tag, 14, 0.7, ink))
	box.add_child(_card_label(desc, 15, 0.95, ink))
	card.add_child(box)
	return card


## A card that has not been discovered yet: nothing but a question mark.
func _make_hidden_card() -> PanelContainer:
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(216, 160)
	card.mouse_filter = Control.MOUSE_FILTER_PASS
	var sb := _card_style(Color(0.16, 0.17, 0.22))
	sb.set_content_margin_all(12)
	card.add_theme_stylebox_override("panel", sb)
	var q := Label.new()
	q.text = "?"
	q.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	q.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	q.add_theme_font_size_override("font_size", 72)
	q.modulate = Color(1, 1, 1, 0.25)
	q.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(q)
	return card


## Card color of a cursed block: the color it has in the game.
func _cursed_card_color(type: int) -> Color:
	match type:
		BlockType.NEGATIVE:
			return NEGATIVE_COLOR
		BlockType.LOCKDOWN:
			return LOCKDOWN_COLOR
		BlockType.SMALL:
			return SMALL_COLOR
		BlockType.MONSTER:
			return MONSTER_COLOR
		BlockType.CLUTTER:
			return CLUTTER_COLOR
		BlockType.SHACKLE:
			return SHACKLE_COLOR
		BlockType.SLEEPY:
			return SLEEPY_COLOR
		BlockType.MIDAS:
			return MIDAS_COLOR
	return Color(0.35, 0.35, 0.4)


func _pause_row(icon_path: String, text: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	var tex: Texture2D = load(icon_path) as Texture2D if icon_path != "" else null
	if tex:
		var icon := TextureRect.new()
		icon.texture = tex
		icon.custom_minimum_size = Vector2(56, 56)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		row.add_child(icon)
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 30)
	row.add_child(label)
	return row


## Game over screen: lists everything that was in your bag at the end of the run.
func _show_bag() -> void:
	if state != State.OVER:
		return
	sfx.play("click")
	bag_open = true
	_update_ui()  # Hides the other menu (retry, seed, codex, sound, score) while the bag is open.
	for c in pause_box.get_children():
		c.queue_free()
	var title := Label.new()
	title.text = "YOUR BAG"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 52)
	pause_box.add_child(title)
	pause_box.add_child(_owned_cards_view())
	var close := Button.new()
	close.text = "Close"
	close.custom_minimum_size = Vector2(300, 90)
	close.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	close.add_theme_font_size_override("font_size", 34)
	close.pressed.connect(_close_bag)
	pause_box.add_child(close)
	pause_root.visible = true


func _close_bag() -> void:
	bag_open = false
	pause_root.visible = false
	_update_ui()


## [name, icon path] for a block type in the bag list.
func _bag_row_info(type: int) -> Array:
	if type == BlockType.NORMAL:
		return ["Normal", ""]
	for outcome in BAD_OUTCOMES:
		if int(outcome["type"]) == type:
			return [str(outcome["name"]), str(outcome["icon"])]
	var id: String = BlockType.keys()[type].to_lower()
	var icon := ""
	if UPGRADES.has(id):
		icon = str(UPGRADES[id]["icon"])
	return [str(BLOCK_NAMES.get(type, id.capitalize())), icon]


## Wish: discards the selected block option (it goes back to the bottom of the bag) and draws
## a new one in its place. Costs 1 wish.
func _use_wish() -> void:
	if state != State.PLAYING or wish_points <= 0 or moving == null or hand.is_empty():
		return
	wish_points -= 1
	sfx.play("wish")
	if hand_bag[hand_sel]:
		bag.insert(0, hand[hand_sel])
	var t := _draw_block_type()
	hand[hand_sel] = t
	hand_bag[hand_sel] = draw_from_bag
	_swap_moving(t)
	_perfect_vfx(moving.global_position, moving_size, WISH_COLOR)
	_flash(WISH_COLOR, 0.3)
	_refresh_hand()
	_update_ui()


## Tapping an option card makes it the one that slides.
func _select_option(i: int) -> void:
	if (state != State.PLAYING and state != State.READY) or moving == null or i == hand_sel or i >= hand.size():
		return
	hand_sel = i
	sfx.play("tick")
	_swap_moving(hand[i])
	_refresh_hand()


## The sliding block turns into `type`, keeping its place on the track.
func _swap_moving(type: int) -> void:
	var along: float = moving.position[_vi()]
	var dir := moving_dir
	var bounces := moving_bounces  # Swapping cards doesn't reset the bounce count.
	moving.queue_free()
	moving = null
	hint_label.text = ""
	_spawn_moving(type)
	var p := moving.position
	p[_vi()] = along
	moving.position = p
	moving_dir = dir
	moving_bounces = bounces


## Deals this turn's options. Options you didn't play last turn go back into the bag first.
func _deal_hand() -> void:
	for i in hand.size():
		if i != hand_sel and hand_bag[i]:
			bag.insert(randi_range(0, bag.size()), hand[i])
	hand.clear()
	hand_bag.clear()
	hand_sel = 0
	var locked := lockdown_left > 0
	var fated := destiny_left > 0
	var first := _draw_block_type()
	hand.append(first)
	hand_bag.append(draw_from_bag)
	var dealt := option_count + focus_bonus
	focus_bonus = 0  # Only for this turn.
	for i in range(1, dealt):
		if locked:
			hand.append(BlockType.NORMAL)
			hand_bag.append(false)
			continue
		var good := _draw_good_special() if fated else -1
		if good >= 0:
			hand.append(good)
			hand_bag.append(false)
		else:
			hand.append(_draw_from_bag())
			hand_bag.append(true)
	if gold_next:
		# A cursed Midas touched this turn: every option becomes a golden block (the block it
		# replaces is used up for now, it does not go back into the bag).
		gold_next = false
		for i in hand.size():
			hand[i] = BlockType.GOLDEN
			hand_bag[i] = false
	_refresh_hand()


func _refresh_hand() -> void:
	var keep := hand_scroll.scroll_horizontal
	for c in hand_row.get_children():
		hand_row.remove_child(c)
		c.queue_free()
	for i in hand.size():
		hand_row.add_child(_make_option_card(i))
	hand_scroll.visible = (state == State.PLAYING or state == State.READY) and not hand.is_empty()
	hand_scroll.set_deferred("scroll_horizontal", keep)  # Keep the scroll place after the new layout.
	_show_hand_caption()


## Shows the selected option's description above the strip for a moment, then fades it out.
func _show_hand_caption() -> void:
	if hand.is_empty() or state != State.PLAYING:
		return
	var info := _type_card_info(hand[hand_sel])
	hand_caption.text = "%s: %s" % [str(info[0]), str(info[3])]
	if hand_caption_tween and hand_caption_tween.is_valid():
		hand_caption_tween.kill()
	hand_caption.modulate.a = 1.0
	hand_caption_tween = create_tween()
	hand_caption_tween.tween_interval(HAND_CAPTION_SECONDS)
	hand_caption_tween.tween_property(hand_caption, "modulate:a", 0.0, 0.5)


## [name, icon path, color, description] of any block type, for a card.
func _type_card_info(type: int) -> Array:
	if type == BlockType.NORMAL:
		return ["Normal", "", Color(0.8, 0.82, 0.9), "A normal block."]
	for outcome in BAD_OUTCOMES:
		if int(outcome["type"]) == type:
			return [str(outcome["name"]), str(outcome["icon"]), _cursed_card_color(type), _cursed_desc(str(outcome["name"]))]
	var id: String = BlockType.keys()[type].to_lower()
	var icon := ""
	if UPGRADES.has(id):
		icon = str(UPGRADES[id]["icon"])
	return [str(BLOCK_NAMES.get(type, id.capitalize())), icon, _upgrade_color(id), _upgrade_desc(id)]


## An option card: the same look as an upgrade card but compact, bigger when it is the selected one.
func _make_option_card(i: int) -> PanelContainer:
	var info := _type_card_info(hand[i])
	var color: Color = info[2]
	var sel := i == hand_sel
	var ink := _card_ink(color)
	# A panel, not a button: a button would swallow the drag, and the strip could not scroll.
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(150, HAND_STRIP_HEIGHT - 6.0) if sel else Vector2(110, 104)
	card.size_flags_vertical = Control.SIZE_SHRINK_END
	card.mouse_filter = Control.MOUSE_FILTER_PASS  # Drags reach the scroll container.
	var sb := _card_style(color)
	if sel:
		sb.set_border_width_all(6)
		sb.border_color = Color.WHITE
	card.add_theme_stylebox_override("panel", sb)
	card.gui_input.connect(_on_option_card_input.bind(i, card))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if str(info[1]) != "":
		var icon := TextureRect.new()
		icon.texture = load(str(info[1])) as Texture2D
		icon.custom_minimum_size = Vector2(0, 62 if sel else 46)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(icon)
	box.add_child(_card_label(str(info[0]).to_upper(), 19 if sel else 14, 1.0, ink))
	card.add_child(box)
	return card


## A tap on an option card selects it; a drag scrolls the strip instead (the scroll container
## gets the event too).
func _on_option_card_input(event: InputEvent, i: int, card: Control) -> void:
	if not (event is InputEventMouseButton) or event.button_index != MOUSE_BUTTON_LEFT:
		return
	if event.pressed:
		card.set_meta("press_x", event.global_position.x)
		card.set_meta("press_scroll", hand_scroll.scroll_horizontal)
	elif card.has_meta("press_x"):
		var moved := absf(event.global_position.x - float(card.get_meta("press_x")))
		var scrolled := absi(hand_scroll.scroll_horizontal - int(card.get_meta("press_scroll")))
		card.remove_meta("press_x")
		if moved < 14.0 and scrolled < 6:
			call_deferred("_select_option", i)  # Rebuilds the cards: not in the middle of their own event.


func _resume() -> void:
	pause_root.visible = false
	get_tree().paused = false
	state = State.PLAYING
	_update_ui()


func _hud_label(parent: Control, color: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", 28)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.visible = false
	parent.add_child(l)
	return l


func _update_ui() -> void:
	# The music gets busier as the run goes on, and calms down in menus.
	match state:
		State.PLAYING:
			music.level = clampf(float(blocks) / 12.0, 0.4, 3.0)
		State.READY:
			music.level = 0.2
		_:
			music.level = 0.4
	hud_layer.visible = state == State.PLAYING
	over_label.visible = state == State.OVER and not bag_open and not codex_open
	score_label.text = _fmt_points(score)
	best_label.text = "BEST  %s" % _fmt_points(best)
	# Progress toward this round's target.
	var made := maxf(score - round_start_score, 0.0)
	upgrade_label.visible = true
	upgrade_bar.visible = true
	upgrade_label.text = "ROUND %d   %s / %s" % [round_num, _fmt_points(minf(made, round_target)), _fmt_points(round_target)]
	upgrade_bar.max_value = round_target
	upgrade_bar.value = clampf(made, 0.0, round_target)
	pause_button.visible = state == State.PLAYING
	bag_button.visible = state == State.OVER and not bag_open and not codex_open
	play_button.visible = state == State.READY and not codex_open
	retry_button.visible = state == State.OVER and not bag_open and not codex_open
	seed_edit.visible = (state == State.READY and not codex_open) or retry_button.visible
	# Empty box = a random seed next run. After a run, the seed it used shows in the empty box.
	seed_edit.placeholder_text = "Seed %d" % run_seed if state == State.OVER else "Seed (random)"
	if state == State.READY:
		seed_edit.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
		seed_edit.offset_left = -170
		seed_edit.offset_right = 170
		seed_edit.offset_top = -70
		seed_edit.offset_bottom = 10
	else:
		seed_edit.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
		seed_edit.offset_left = -170
		seed_edit.offset_right = 170
		seed_edit.offset_top = -350
		seed_edit.offset_bottom = -270
	codex_button.visible = (state == State.READY or state == State.OVER) and not bag_open and not codex_open
	sound_button.visible = codex_button.visible
	sound_button.icon = _sound_icon()
	wish_button.visible = state == State.PLAYING and wish_points > 0
	hand_scroll.visible = state == State.PLAYING and not hand.is_empty()
	wish_button.text = "WISH  %d" % wish_points
	match state:
		State.READY:
			hint_label.text = ""
		State.PLAYING:
			hint_label.text = ""
		State.OVER:
			hint_label.text = ""
			over_label.text = "GAME OVER\nSCORE  %s\nBEST  %s\nROUND  %d     $ %d" % [_fmt_points(score), _fmt_points(best), round_num, money]


# ---------------------------------------------------------------- input ----

func _sound_icon() -> Texture2D:
	return load("res://art/sound_on.svg" if sound_on else "res://art/sound_off.svg") as Texture2D


func _toggle_sound() -> void:
	sound_on = not sound_on
	sfx.enabled = sound_on
	music.enabled = sound_on
	sfx.play("click")
	_save_best()
	if pause_sound_button and is_instance_valid(pause_sound_button):
		pause_sound_button.icon = _sound_icon()
	_update_ui()


func _on_play_pressed() -> void:
	sfx.play("click")
	_begin_run()


func _on_retry_pressed() -> void:
	sfx.play("click")
	if state == State.OVER and not bag_open and not codex_open:
		seed_edit.release_focus()
		_reset()


func _unhandled_input(event: InputEvent) -> void:
	var keyed := false
	# Game over: drag up and down to look at other levels of the tower.
	if state == State.OVER and event is InputEventMouseMotion and (event.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0 and not bag_open and not codex_open:
		var vp_h := maxf(get_viewport().get_visible_rect().size.y, 1.0)
		var world_per_px := camera.size / vp_h / 0.8165  # The view is tilted: a height unit is ~0.82 screen units.
		over_manual = true
		over_cam_y = clampf(over_cam_y + event.relative.y * world_per_px, float(tower[0]["pos"].y), float(tower.back()["pos"].y))
		return
	var pressed := false
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		pressed = true  # Touch is emulated as mouse (see project.godot).
		if state == State.PLAYING and hand_scroll.visible and hand_scroll.get_global_rect().has_point(event.position):
			return  # A touch on the option strip selects or scrolls: it never places a block.
		keyed = false
	elif event is InputEventKey and event.pressed and not event.echo \
			and (event.keycode == KEY_SPACE or event.keycode == KEY_ENTER):
		pressed = true
		keyed = true  # Space or enter still starts and retries (on a keyboard).
	if not pressed:
		return
	# A second tap right after a placement is almost always a mistake: ignore it.
	var now := Time.get_ticks_msec()
	if state == State.PLAYING and now - last_tap_msec < TAP_COOLDOWN_MSEC:
		return
	last_tap_msec = now

	match state:
		State.READY:
			if keyed and not codex_open:
				_begin_run()
		State.PLAYING:
			if moving_monster:
				_monster_tap()
			else:
				_place()
		State.UPGRADE, State.PAUSED, State.SUCCESS, State.SHOP:
			pass  # Handled by the overlay's buttons.
		State.OVER:
			if keyed and not bag_open and not codex_open:
				_reset()


# ------------------------------------------------------------- gameplay ----

func _process(delta: float) -> void:
	if state == State.PLAYING and moving:
		var base_speed := _slide_speed() * (slide_range / SLIDE_REFERENCE_RANGE)
		var speed := base_speed * _blackhole_speed_scale(moving.position, base_speed)
		var p := moving.position
		var top_pos: Vector3 = tower.back()["pos"]
		var center_axis: float = top_pos[_vi()]
		var v: float = p[_vi()] + moving_dir * speed * delta
		if v > center_axis + slide_range:
			v = center_axis + slide_range
			moving_dir = -1.0
			moving_bounces += 1
		elif v < center_axis - slide_range:
			v = center_axis - slide_range
			moving_dir = 1.0
			moving_bounces += 1
		p[_vi()] = v
		moving.position = p

	_update_debris(delta)
	_update_camera(delta)
	_update_prism_hud()


## Index into a Vector3 for the current sliding axis (0 = x, 2 = z).
func _vi() -> int:
	return 0 if moving_axis == 0 else 2


func _spawn_moving(forced_type := -1) -> void:
	var top: Dictionary = tower.back()
	var top_pos: Vector3 = top["pos"]
	var type := forced_type
	if forced_type < 0:
		_deal_hand()
		type = hand[hand_sel]
	moving_wish = type == BlockType.WISH
	moving_karma = type == BlockType.KARMA
	moving_extralife = type == BlockType.EXTRALIFE
	moving_dice = type == BlockType.DICE
	moving_twin = type == BlockType.TWIN
	moving_eraser = type == BlockType.ERASER
	moving_clutter = type == BlockType.CLUTTER
	moving_shackle = type == BlockType.SHACKLE
	moving_sleepy = type == BlockType.SLEEPY
	moving_midas = type == BlockType.MIDAS
	moving_type = type
	_discover_type(type)
	moving_doctor = type == BlockType.DOCTOR
	moving_destiny = type == BlockType.DESTINY
	moving_reaper = type == BlockType.REAPER
	moving_elite = type == BlockType.ELITE
	moving_socialist = type == BlockType.SOCIALIST
	moving_speed = type == BlockType.SPEED
	moving_lightning = type == BlockType.LIGHTNING
	moving_recycle = type == BlockType.RECYCLE
	moving_option = type == BlockType.OPTION
	moving_precision = type == BlockType.PRECISION
	moving_crit = type == BlockType.CRIT
	moving_lucky = type == BlockType.LUCKY
	moving_focus = type == BlockType.FOCUS
	moving_hand = type == BlockType.HAND
	moving_arrow = type == BlockType.ARROW
	moving_golden = type == BlockType.GOLDEN
	moving_diamond = type == BlockType.DIAMOND
	moving_bounces = 0
	moving_immortal = type == BlockType.IMMORTAL
	moving_magnet = type == BlockType.MAGNET
	moving_perfect = type == BlockType.PERFECT
	moving_zoom = type == BlockType.ZOOM
	moving_rock = type == BlockType.ROCK
	moving_prism = type == BlockType.PRISM
	moving_cold = type == BlockType.COLD
	moving_treasure = type == BlockType.TREASURE
	moving_combo = type == BlockType.COMBO
	moving_tower = type == BlockType.TOWER
	moving_bomb = type == BlockType.BOMB
	moving_jackpot = type == BlockType.JACKPOT
	moving_blackhole = type == BlockType.BLACKHOLE
	moving_sacrifice = type == BlockType.SACRIFICE
	moving_negative = type == BlockType.NEGATIVE
	moving_lockdown = type == BlockType.LOCKDOWN
	moving_small = type == BlockType.SMALL
	moving_monster = type == BlockType.MONSTER
	monster_hp = MONSTER_TAPS
	monster_hits = 0
	if moving_monster:
		hint_label.text = "MONSTER  %d TAPS LEFT" % monster_hp
	moving_size = top["size"]
	if moving_small:
		moving_size *= 1.0 - SMALL_SHRINK
	if moving_immortal:
		# Never cut, and never smaller than a quarter of the first block (per side).
		var immortal_floor: Vector2 = (tower[0]["size"] as Vector2) * IMMORTAL_MIN_SIZE_FRACTION
		moving_size = Vector2(maxf(moving_size.x, immortal_floor.x), maxf(moving_size.y, immortal_floor.y))
	# Bigger blocks travel further, but smaller ones never get a shorter path than the first block.
	slide_range = maxf(SLIDE_REFERENCE_RANGE, SLIDE_RANGE_FACTOR * moving_size[moving_axis])
	moving_dir = 1.0
	var pos := Vector3(top_pos.x, top_pos.y + BLOCK_HEIGHT, top_pos.z)
	pos[_vi()] -= slide_range
	var block_color := _block_color(tower.size())
	if moving_immortal:
		block_color = IMMORTAL_COLOR
	elif moving_magnet:
		block_color = MAGNET_COLOR
	elif moving_perfect:
		block_color = PERFECT_COLOR
	elif moving_zoom:
		block_color = ZOOM_COLOR
	elif moving_rock:
		block_color = ROCK_COLOR
	elif moving_prism:
		block_color = PRISM_COLOR
	elif moving_cold:
		block_color = COLD_COLOR
	elif moving_treasure:
		block_color = TREASURE_COLOR
	elif moving_combo:
		block_color = COMBO_COLOR
	elif moving_tower:
		block_color = TOWER_COLOR
	elif moving_bomb:
		block_color = BOMB_COLOR
	elif moving_wish:
		block_color = WISH_COLOR
	elif moving_karma:
		block_color = KARMA_COLOR
	elif moving_extralife:
		block_color = EXTRALIFE_COLOR
	elif moving_dice:
		block_color = DICE_COLOR
	elif moving_twin:
		block_color = TWIN_COLOR
	elif moving_eraser:
		block_color = ERASER_COLOR
	elif moving_clutter:
		block_color = CLUTTER_COLOR
	elif moving_shackle:
		block_color = SHACKLE_COLOR
	elif moving_sleepy:
		block_color = SLEEPY_COLOR
	elif moving_midas:
		block_color = MIDAS_COLOR
	elif moving_doctor:
		block_color = DOCTOR_COLOR
	elif moving_destiny:
		block_color = DESTINY_COLOR
	elif moving_reaper:
		block_color = REAPER_COLOR
	elif moving_elite:
		block_color = ELITE_COLOR
	elif moving_socialist:
		block_color = SOCIALIST_COLOR
	elif moving_speed:
		block_color = SPEED_COLOR
	elif moving_lightning:
		block_color = LIGHTNING_COLOR
	elif moving_recycle:
		block_color = RECYCLE_COLOR
	elif moving_option:
		block_color = OPTION_COLOR
	elif moving_precision:
		block_color = PRECISION_COLOR
	elif moving_crit:
		block_color = CRIT_COLOR
	elif moving_lucky:
		block_color = LUCKY_COLOR
	elif moving_focus:
		block_color = FOCUS_COLOR
	elif moving_hand:
		block_color = HAND_COLOR
	elif moving_arrow:
		block_color = ARROW_COLOR
	elif moving_golden:
		block_color = GOLDEN_COLOR
	elif moving_diamond:
		block_color = DIAMOND_COLOR
	elif moving_jackpot:
		block_color = JACKPOT_COLOR
	elif moving_blackhole:
		block_color = BLACKHOLE_COLOR
	elif moving_sacrifice:
		block_color = SACRIFICE_COLOR
	elif moving_negative:
		block_color = NEGATIVE_COLOR
	elif moving_lockdown:
		block_color = LOCKDOWN_COLOR
	elif moving_small:
		block_color = SMALL_COLOR
	elif moving_monster:
		block_color = MONSTER_COLOR
	moving = _make_block(pos, moving_size, block_color)
	tower_root.add_child(moving)


## A missed tap on a monster block cuts it: the part that hangs off the tower falls away and
## the block carries on, smaller. (If it doesn't touch the tower at all there is nothing to cut.)
func _monster_cut(delta: float) -> void:
	var top: Dictionary = tower.back()
	var top_pos: Vector3 = top["pos"]
	var top_len: float = top["size"][moving_axis]
	var vi := _vi()
	var move_len: float = moving_size[moving_axis]
	var lo := maxf(top_pos[vi] - top_len / 2.0, moving.position[vi] - move_len / 2.0)
	var hi := minf(top_pos[vi] + top_len / 2.0, moving.position[vi] + move_len / 2.0)
	var overlap := hi - lo
	var cut_len := move_len - overlap
	if overlap <= 0.01 or cut_len <= 0.001:
		return
	var cut_size := moving_size
	cut_size[moving_axis] = cut_len
	var cut_pos := moving.position
	cut_pos[vi] = hi + cut_len / 2.0 if delta > 0.0 else lo - cut_len / 2.0
	_make_debris(cut_pos, cut_size, moving.get_meta("color"))
	moving_size[moving_axis] = overlap
	var p := moving.position
	p[vi] = (lo + hi) / 2.0
	moving.position = p
	(moving.mesh as BoxMesh).size = Vector3(moving_size.x, BLOCK_HEIGHT, moving_size.y)


## A tap on a monster block. It always takes exactly MONSTER_TAPS taps, hit or miss: every
## miss cuts it, and every perfect tap is paid out when
## it is slain. The last tap places it like a normal block.
func _monster_tap() -> void:
	sfx.play("hit")
	var top_pos: Vector3 = tower.back()["pos"]
	var delta: float = moving.position[_vi()] - top_pos[_vi()]
	var perfect := absf(delta) <= PERFECT_TOLERANCE or absf(delta) <= _magnet_snap_range()
	var unit := float(base_points) * _mult_without_perfect() * perfect_mult
	monster_hp -= 1
	var line := ""
	if perfect:
		monster_hits += 1
		_perfect_vfx(moving.position, moving_size, MONSTER_COLOR)
	else:
		_monster_cut(delta)
		line = "MISS  it gets cut"
	if monster_hp <= 0:
		var bonus := unit * MONSTER_HIT_REWARD * monster_hits
		score += bonus
		hint_label.text = ""
		if monster_hits > 0:
			_show_toast("MONSTER SLAIN  +%s" % _fmt_points(bonus))
		_place()
		return
	hint_label.text = ("MONSTER  %d TAP%s LEFT" % [monster_hp, "" if monster_hp == 1 else "S"]) + ("\n" + line if line != "" else "")
	_update_ui()


func _place() -> void:
	var top: Dictionary = tower.back()
	var top_pos: Vector3 = top["pos"]
	var top_size: Vector2 = top["size"]
	var vi := _vi()
	var delta: float = moving.position[vi] - top_pos[vi]
	var top_len: float = top_size[moving_axis]
	var move_len: float = moving_size[moving_axis]
	# Where the block and the top of the tower overlap along the sliding axis. (A small
	# block is shorter than the tower top, so this isn't just top_len - |delta|.)
	var lo := maxf(top_pos[vi] - top_len / 2.0, moving.position[vi] - move_len / 2.0)
	var hi := minf(top_pos[vi] + top_len / 2.0, moving.position[vi] + move_len / 2.0)
	var overlap := hi - lo
	var prism_mult := _mult_without_perfect() * perfect_mult  # Prisms and snails in view times the perfect multiplier; applies to every block.
	var twin_active := twin_stack > 0  # Twin blocks before this block double its score each.
	var twin_mult := pow(TWIN_MULT, twin_stack)

	if moving_immortal:
		# Immortal blocks: land wherever you drop them, as long as they touch
		# the tower. They aren't sliced or re-centered; they stay exactly where they
		# stopped.
		# The next block slides centered on it, since it is now the top of the tower.
		if absf(delta) >= (top_len + moving_size[moving_axis]) / 2.0:
			_game_over()
			return
		var sp_pos := moving.position
		var sp_color: Color = moving.get_meta("color")
		moving.queue_free()
		moving = null
		blocks += 1
		round_blocks += 1
		if moving_rock:
			base_points += ROCK_BASE_STEP
		score += base_points * prism_mult * twin_mult
		twin_stack = 0
		_add_tower_block(sp_pos, moving_size, blocks, sp_color)
		tower.back()["points"] = float(base_points * prism_mult)
		tower.back()["special"] = true  # Immortal blocks are special.
		tower.back()["type"] = BlockType.IMMORTAL
		_set_background(blocks)
		moving_axis = 1 - moving_axis
		_after_place()
		return

	if overlap <= 0.0:
		_game_over()
		return

	var new_pos := moving.position
	var drop_pos := new_pos  # Where the block was when tapped.
	var new_size := moving_size
	var color: Color = moving.get_meta("color")
	moving.queue_free()
	moving = null

	if moving_rock:
		base_points += ROCK_BASE_STEP
	var points := float(base_points * prism_mult)
	# Visible magnets pull every block toward the middle (the range stacks).
	var magnet_snap := absf(delta) <= _magnet_snap_range()
	var perfect_placed := absf(delta) <= PERFECT_TOLERANCE or magnet_snap
	perfect_streak = perfect_streak + 1 if perfect_placed else 0
	if perfect_placed:
		sfx.perfect(perfect_streak)
	else:
		sfx.play("cut")
	stat_best_streak = maxi(stat_best_streak, perfect_streak)
	# Placed perfectly, every block scores x(perfect placement multiplier) on its own points, before any other modifier
	# (prisms, twin, bonuses and the jackpot pot are added or applied on top).
	if moving_precision:
		perfect_place_mult += PRECISION_STEP  # This block already scores with the new value.
		_show_toast("METAL  perfect placements are x%s" % _fmt_points(perfect_place_mult), PRECISION_COLOR)
	if moving_arrow:
		arrow_bonus += ARROW_STEP  # This block already scores with the new bonus.
		_show_toast("ARROW  bonus is +%d" % arrow_bonus, ARROW_COLOR)
	var base_x := _perfect_place_total() if perfect_placed else 1.0
	if lucky_chance > 0.0 and randf() < lucky_chance:
		base_x *= LUCKY_MULT  # A lucky block: it scores more, before the other modifiers.
		_show_toast("LUCKY!  x%d" % int(LUCKY_MULT), LUCKY_COLOR)
		sfx.play("lucky")
	points *= base_x
	if perfect_placed:
		# Perfect: snap onto the tower and keep full size. Only a perfect block
		# placed this way scores the multiplier; other blocks still give 1 point.
		new_pos[vi] = top_pos[vi]
		if moving_perfect:
			perfect_mult += PERFECT_MULT_STEP
			points = base_points * base_x * _mult_without_perfect() * perfect_mult  # This block counts the new multiplier.
	else:
		# Slice: keep the overlapping part, drop the overhang (if any hangs off).
		var cut_len := move_len - overlap
		if moving_sacrifice:
			# The more you cut off, the more it pays (triangular: 1, 3, 6, 10, ...).
			var cut_percent := cut_len / move_len * 100.0
			var steps := int(floor(cut_percent / SACRIFICE_STEP_PERCENT))
			points += steps * (steps + 1) / 2 * prism_mult
		if cut_len > 0.001:
			new_size[moving_axis] = overlap
			new_pos[vi] = (lo + hi) / 2.0
			var cut_size := moving_size
			cut_size[moving_axis] = cut_len
			var cut_pos := new_pos
			cut_pos[vi] = hi + cut_len / 2.0 if delta > 0.0 else lo - cut_len / 2.0
			_make_debris(cut_pos, cut_size, color)
		# Otherwise the block lies fully on the tower: nothing is cut, it stays as it is.

	# Keep the other axis aligned with the tower so it never drifts.
	if moving_axis == 0:
		new_pos.z = top_pos.z
	else:
		new_pos.x = top_pos.x

	blocks += 1
	round_blocks += 1
	if moving_golden:
		_earn(GOLDEN_PAY)
		_show_toast("GOLDEN  +$%d" % GOLDEN_PAY, GOLDEN_COLOR)
	if moving_diamond and perfect_placed:
		# Used up: gone from the bag for good, and every perfect placement pays more from now on.
		diamond_reward += DIAMOND_STEP
		_show_toast("DIAMOND  perfect placements pay $%d" % diamond_reward, DIAMOND_COLOR)
		var diamond_left := _bag_count(BlockType.DIAMOND) - 1
		if diamond_left > 0:
			bag_template[BlockType.DIAMOND] = diamond_left
		else:
			bag_template.erase(BlockType.DIAMOND)
		upgrade_levels["diamond"] = maxi(int(upgrade_levels.get("diamond", 0)) - 1, 0)
		while bag.count(BlockType.DIAMOND) > maxi(diamond_left, 0):
			bag.remove_at(bag.find(BlockType.DIAMOND))
	if perfect_placed and diamond_reward > 0:
		_earn(diamond_reward)
	if moving_karma:
		points = float(cursed_placed * base_x * prism_mult)
	if moving_hand:
		points = float(maxi(hand.size(), 1) * base_x * prism_mult)  # One point per block option you have this turn.
	if moving_tower:
		points = float(tower.size() * base_x * prism_mult)  # Tower height after this block (foundation not counted).
	if moving_combo:
		points = float((1 + perfect_streak) * base_x * prism_mult)  # 1 + the streak; other amplifiers apply.
	if moving_zoom:
		# Girth of the tower after this zoom: the top block's average width and length.
		var girth := (new_size.x + new_size.y) / 2.0 * _zoom_factor()
		points = girth * base_x * prism_mult
	if moving_elite:
		points = float((_visible_special_blocks(true) + 1) * base_x * prism_mult)  # +1 for itself.
	if moving_socialist:
		points = float(_visible_special_blocks(false) * base_x * prism_mult)
	if moving_dice:
		# Rolls once, plus once more for every dice block still visible (they retrigger).
		var rolls: Array[int] = []
		for r in 1 + _visible_count("dice"):
			rolls.append(randi_range(1, DICE_SIDES))
		var roll_sum := 0
		for r in rolls:
			roll_sum += r
		points = float(roll_sum * base_points * base_x * prism_mult)
		_show_toast("DICE  %s" % " + ".join(rolls.map(func(r): return str(r))))
	if moving_eraser:
		if _erase_cursed():
			erased_count += 1
		points = float(erased_count * base_x * prism_mult)  # One point per cursed block erased so far.
	var arrow_now := maxi(arrow_bonus - moving_bounces, 0)
	if arrow_now > 0:
		points += arrow_now * base_x * prism_mult
		_show_toast("ARROW  +%d" % arrow_now, ARROW_COLOR)
	if twin_active:
		points *= twin_mult
	# Sleepy blocks drag every score down while they are on screen (this one counts as it lands).
	var sleepy_n := _visible_count("sleepy") + (1 if moving_sleepy else 0)
	if sleepy_n > 0:
		points *= pow(SLEEPY_MULT, sleepy_n)
		_show_toast("SLEEPY  x%s" % _fmt_points(snappedf(pow(SLEEPY_MULT, sleepy_n), 0.01)), SLEEPY_COLOR)
	var jackpot_won := false
	if moving_jackpot:
		if randf() < JACKPOT_CHANCE:
			jackpot_won = true
			points += jackpot_pot * (1 + jackpot_misses)  # +1x per miss.
			_show_toast("JACKPOT!  +%s" % str(points))
			jackpot_pot = 0.0
			jackpot_misses = 0
		else:
			jackpot_pot += points  # Its points go into the pot instead of your score.
			jackpot_misses += 1
			points = 0.0
			_show_toast("POT  %s  x%d" % [str(jackpot_pot), jackpot_misses])
	if moving_negative:
		points = -float(base_points * base_x * prism_mult * NEGATIVE_MULT)
	score = maxf(score + points, 0.0)  # The score never drops below zero.
	stat_best_block = maxf(stat_best_block, points)
	if moving_doctor and perfect_placed:
		new_size += (tower[0]["size"] as Vector2) * (DOCTOR_GROWTH + DOCTOR_GROWTH_PER_LIFE * lives)  # A share of the initial size, not of the current one.
	var placed := _add_tower_block(new_pos, new_size, blocks, color)
	tower.back()["points"] = points  # What this block earned (a bomb scores it again).
	tower.back()["special"] = moving_type != BlockType.NORMAL
	tower.back()["type"] = moving_type
	if perfect_placed:
		_perfect_vfx(new_pos, new_size, color)
	if moving_prism:
		tower.back()["prism"] = true
	if moving_focus and perfect_placed:
		focus_bonus += FOCUS_OPTIONS
		_show_toast("FOCUS  +%d options next turn" % FOCUS_OPTIONS, FOCUS_COLOR)
	if moving_lucky:
		lucky_chance += LUCKY_STEP
		_show_toast("LUCKY  %s%% chance of x%d" % [_fmt_points(snappedf(lucky_chance * 100.0, 0.1)), int(LUCKY_MULT)], LUCKY_COLOR)
	if moving_crit and perfect_placed:
		tower.back()["crit"] = true  # Adds to perfect placements while it stays in view.
	if moving_midas:
		gold_next = true
		_show_toast("MIDAS  your next block turns to gold", MIDAS_COLOR)
	if moving_sleepy:
		tower.back()["sleepy"] = true  # Slows scoring while it stays in view.
	if moving_dice:
		tower.back()["dice"] = true  # Retriggers whenever a new dice block is placed while this one is visible.
	if moving_cold:
		cold_count += 1
		tower.back()["snail"] = true  # While on screen, a cold block adds to the multiplier (see _snail_bonus).
	if moving_zoom:
		_stretch_tower()
	if moving_lockdown:
		lockdown_left = LOCKDOWN_BLOCKS  # Placing another one restarts the count, it doesn't add up.
	if moving_blackhole:
		blackholes.append(new_pos)  # Final position, after any snap.
	if moving_negative or moving_lockdown or moving_small or moving_monster or moving_clutter or moving_shackle or moving_sleepy or moving_midas:
		cursed_placed += 1
	if moving_shackle:
		# Used up: gone from the bag for good. Placed imperfectly, it also costs you an option.
		var shackle_left := _bag_count(BlockType.SHACKLE) - 1
		if shackle_left > 0:
			bag_template[BlockType.SHACKLE] = shackle_left
		else:
			bag_template.erase(BlockType.SHACKLE)
		while bag.count(BlockType.SHACKLE) > maxi(shackle_left, 0):
			bag.remove_at(bag.find(BlockType.SHACKLE))
		cursed_taken["Shackle"] = maxi(int(cursed_taken.get("Shackle", 0)) - 1, 0)
		if not perfect_placed and option_count > 1:
			option_count -= 1
			_show_toast("SHACKLE  -1 BLOCK OPTION", SHACKLE_COLOR)
	if moving_clutter:
		_add_to_bag(BlockType.NORMAL, CLUTTER_ADD)
	twin_stack = twin_stack + 1 if moving_twin else 0  # Used up, unless this block is a Twin too: they accumulate.
	if moving_speed:
		speed_blocks += 1
		speed_boost = minf(speed_boost * SPEED_BLOCK_STEP, SPEED_BLOCK_MAX)
		_show_toast("SPEED UP  scores x%d now" % int(ceilf(_slide_speed())))
	if moving_destiny and perfect_placed:
		destiny_left += 1 + wish_points  # The next block, plus one per wish you have.
		_show_toast("DESTINY  next %d blocks are special" % destiny_left)
	if moving_reaper and perfect_placed:
		_reap()
	if moving_extralife:
		# Always gives the life, and the block is used up: gone from the bag for good.
		lives += 1
		_show_toast("+1 EXTRA LIFE")
		var left := _bag_count(BlockType.EXTRALIFE) - 1
		if left > 0:
			bag_template[BlockType.EXTRALIFE] = left
		else:
			bag_template.erase(BlockType.EXTRALIFE)
		upgrade_levels["extralife"] = maxi(int(upgrade_levels.get("extralife", 0)) - 1, 0)
		while bag.count(BlockType.EXTRALIFE) > maxi(left, 0):
			bag.remove_at(bag.find(BlockType.EXTRALIFE))
	if moving_option:
		# Used up: gone from the bag for good, and you are dealt one more block each turn.
		option_count += 1
		_show_toast("+1 BLOCK OPTION", OPTION_COLOR)
		var opt_left := _bag_count(BlockType.OPTION) - 1
		if opt_left > 0:
			bag_template[BlockType.OPTION] = opt_left
		else:
			bag_template.erase(BlockType.OPTION)
		upgrade_levels["option"] = maxi(int(upgrade_levels.get("option", 0)) - 1, 0)
		while bag.count(BlockType.OPTION) > maxi(opt_left, 0):
			bag.remove_at(bag.find(BlockType.OPTION))
	if moving_wish:
		# Always gives the wish, and the block is used up: gone from the bag for good.
		wish_points += 1
		_show_toast("+1 WISH")
		var wish_left := _bag_count(BlockType.WISH) - 1
		if wish_left > 0:
			bag_template[BlockType.WISH] = wish_left
		else:
			bag_template.erase(BlockType.WISH)
		upgrade_levels["wish"] = maxi(int(upgrade_levels.get("wish", 0)) - 1, 0)
		while bag.count(BlockType.WISH) > maxi(wish_left, 0):
			bag.remove_at(bag.find(BlockType.WISH))
	if moving_treasure and perfect_placed:
		if randf() < TREASURE_CURSE_CHANCE:
			# Cursed chest: a cursed block instead of the reward.
			_add_bad_outcome()  # Its card pops up.
			_curse_feedback("CURSED CHEST!")
		else:
			treasure_pending = true
	if moving_magnet and perfect_placed:
		tower.back()["magnet"] = true  # Now a magnet while it stays in view.
	var blasted := moving_bomb and perfect_placed and _demolish(placed, color)
	if magnet_snap and not blasted and not drop_pos.is_equal_approx(new_pos):
		# Glide from where it was dropped to the middle instead of teleporting.
		# (The tower data already holds the final position.)
		placed.position = drop_pos
		placed.create_tween().tween_property(placed, "position", new_pos, MAGNET_SNAP_TIME) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_effect_vfx(new_pos, new_size, color, perfect_placed, twin_active, jackpot_won)
	if moving_recycle:
		_recycle_copy()
	if moving_lightning and perfect_placed:
		_lightning(special_history.size(), 0, [LIGHTNING_MAX_STRIKES])  # Not awaited: strikes play out over time.
	if moving_type in LIGHTNING_REPLAYABLE:
		special_history.append({ "type": moving_type, "perfect": perfect_placed, "points": points, "node": placed })
	_set_background(blocks)
	moving_axis = 1 - moving_axis
	_after_place()


const LIGHTNING_REPLAYABLE := [
	BlockType.ROCK, BlockType.COLD, BlockType.SPEED, BlockType.PERFECT, BlockType.TWIN,
	BlockType.DESTINY, BlockType.WISH, BlockType.EXTRALIFE, BlockType.ERASER, BlockType.REAPER,
	BlockType.KARMA, BlockType.TOWER, BlockType.HAND, BlockType.COMBO, BlockType.ZOOM, BlockType.ELITE,
	BlockType.SOCIALIST, BlockType.DICE, BlockType.JACKPOT, BlockType.SACRIFICE,
	BlockType.BLACKHOLE, BlockType.LIGHTNING, BlockType.RECYCLE, BlockType.DOCTOR, BlockType.TREASURE,
	BlockType.BOMB, BlockType.PRISM, BlockType.MAGNET, BlockType.OPTION, BlockType.PRECISION, BlockType.CRIT, BlockType.LUCKY, BlockType.FOCUS, BlockType.HAND, BlockType.ARROW, BlockType.GOLDEN, BlockType.DIAMOND,
]


## Lightning: strikes the (up to) LIGHTNING_STRIKES special blocks placed before history index
## `upto`, one after the other. `budget` is a one-item array counting strikes left.
func _lightning(upto: int, depth: int, budget: Array) -> void:
	var gen := run_gen
	# The last LIGHTNING_STRIKES special blocks placed before `upto` that are still visible.
	var targets: Array = []
	var indices: Array[int] = []
	var k := upto - 1
	while k >= 0 and targets.size() < LIGHTNING_STRIKES:
		var node = special_history[k].get("node")
		if is_instance_valid(node) and camera.is_position_in_frustum(node.global_position):
			targets.push_front(special_history[k])
			indices.push_front(k)
		k -= 1
	if targets.is_empty():
		if depth == 0:
			_show_toast("LIGHTNING  nothing visible to strike", LIGHTNING_COLOR)
		return
	for i in targets.size():
		await get_tree().create_timer(LIGHTNING_DELAY, false).timeout
		if gen != run_gen or state == State.OVER or budget[0] <= 0:
			return
		budget[0] -= 1
		await _reactivate(targets[i], indices[i], depth, budget)


## Repeats the effect of one earlier special block (`entry` sits at `index` in the history).
func _reactivate(entry: Dictionary, index: int, depth: int, budget: Array) -> void:
	sfx.play("zap")
	var type: int = entry["type"]
	var perfect: bool = entry["perfect"]
	var mult := _mult_without_perfect() * perfect_mult
	var pts := 0.0
	var label: String = BLOCK_NAMES[type]
	match type:
		BlockType.ROCK:
			base_points += ROCK_BASE_STEP
		BlockType.COLD:
			cold_count += 1
		BlockType.SPEED:
			speed_blocks += 1
			speed_boost = minf(speed_boost * SPEED_BLOCK_STEP, SPEED_BLOCK_MAX)
		BlockType.PERFECT:
			if perfect:
				perfect_mult += PERFECT_MULT_STEP
		BlockType.TWIN:
			twin_stack += 1
		BlockType.DESTINY:
			if perfect:
				destiny_left += 1 + wish_points
		BlockType.WISH:
			wish_points += 1
		BlockType.OPTION:
			option_count += 1
		BlockType.PRECISION:
			perfect_place_mult += PRECISION_STEP
		BlockType.EXTRALIFE:
			lives += 1
		BlockType.ERASER:
			if _erase_cursed():
				erased_count += 1
			pts = float(erased_count) * mult
		BlockType.REAPER:
			if perfect:
				_reap()
		BlockType.KARMA:
			pts = float(cursed_placed) * mult
		BlockType.TOWER:
			pts = float(tower.size()) * mult
		BlockType.HAND:
			pts = float(maxi(hand.size(), 1)) * mult
		BlockType.ARROW:
			arrow_bonus += ARROW_STEP
		BlockType.GOLDEN:
			_earn(GOLDEN_PAY)
		BlockType.DIAMOND:
			if perfect:
				diamond_reward += DIAMOND_STEP
		BlockType.COMBO:
			pts = float(1 + perfect_streak) * mult
		BlockType.ELITE:
			pts = float(_visible_special_blocks(true)) * mult
		BlockType.SOCIALIST:
			pts = float(_visible_special_blocks(false)) * mult
		BlockType.DICE:
			pts = float(randi_range(1, DICE_SIDES) * base_points) * mult
		BlockType.SACRIFICE:
			pts = float(entry["points"])
		BlockType.ZOOM:
			var tsize: Vector2 = tower.back()["size"]
			pts = (tsize.x + tsize.y) / 2.0 * mult
			_stretch_tower()
		BlockType.BLACKHOLE:
			blackholes.append(tower.back()["pos"])
		BlockType.JACKPOT:
			if randf() < JACKPOT_CHANCE:
				pts = jackpot_pot * (1 + jackpot_misses)
				jackpot_pot = 0.0
				jackpot_misses = 0
			else:
				jackpot_pot += float(base_points) * mult
				jackpot_misses += 1
		BlockType.RECYCLE:
			_recycle_copy()
		BlockType.DOCTOR:
			if perfect:
				var grow := (tower[0]["size"] as Vector2) * (DOCTOR_GROWTH + DOCTOR_GROWTH_PER_LIFE * lives)
				_resize_top_block((tower.back()["size"] as Vector2) + grow)
		BlockType.TREASURE:
			if perfect:
				if randf() < TREASURE_CURSE_CHANCE:
					_add_bad_outcome()  # Its card pops up.
					_curse_feedback("CURSED CHEST!")
				else:
					_lightning_offer("TREASURE FOUND!")
		BlockType.BOMB:
			# Only if that bomb was placed perfectly (even if it was destroyed since): the top block
			# acts as the bomb and destroys the 5 blocks under it.
			if perfect and tower.size() > 2:
				var top_node = tower.back().get("node")
				if is_instance_valid(top_node):
					if _demolish(top_node, top_node.get_meta("color")):  # The top block acts as the bomb.
						# The next block was already spawned above the old, taller tower: it would
						# hover in the air. Bring it down onto the new top (same size and slide).
						if state == State.PLAYING and moving and not moving_monster:
							_swap_moving(moving_type)
		BlockType.PRISM:
			_boost_visible(entry, "prism")  # Worth one more prism.
		BlockType.LUCKY:
			lucky_chance += LUCKY_STEP
		BlockType.FOCUS:
			if perfect:
				focus_bonus += FOCUS_OPTIONS
		BlockType.CRIT:
			if perfect:
				_boost_visible(entry, "crit")  # Worth one more crit.
		BlockType.MAGNET:
			if perfect:
				_boost_visible(entry, "magnet")  # Worth one more magnet.
		BlockType.LIGHTNING:
			if perfect and depth < LIGHTNING_MAX_DEPTH:
				await _lightning(index, depth + 1, budget)  # It strikes the blocks before it.
	score = maxf(score + pts, 0.0)
	var tt: Dictionary = tower.back()
	var vcolor: Color = LIGHTNING_COLOR
	_perfect_vfx(tt["pos"], tt["size"], vcolor, 0.9)
	_flash(vcolor, 0.2)
	_show_toast("LIGHTNING  %s%s" % [label, ("  +%s" % _fmt_points(pts)) if pts > 0.0 else ""], LIGHTNING_COLOR)
	_update_ui()
	if state == State.PLAYING and score - round_start_score >= round_target:
		_round_won()  # The strikes pushed you over the target while the next block was sliding.


## Lightning on a prism or magnet: that block now counts as one more of its kind while visible.
func _boost_visible(entry: Dictionary, key: String) -> void:
	for te in tower:
		if te.get("node") == entry.get("node") and te.get(key, false):
			te[key + "_extra"] = int(te.get(key + "_extra", 0)) + 1


## Lightning on a treasure: shows an upgrade offer now, even in the middle of a slide.
func _lightning_offer(title_text: String) -> void:
	if state == State.UPGRADE:
		pending_offers.append(title_text)  # Shown after the one that is open.
		return
	if state != State.PLAYING:
		return
	if moving:
		bag.append(moving_type)  # The sliding block goes back into the bag; a new one follows the offer.
		moving.queue_free()
		moving = null
	pending_offers = [title_text]
	if not _show_next_offer():
		_spawn_moving()


## Sets the size (length, width) of the top block of the tower, with a short tween.
func _resize_top_block(new_size: Vector2) -> void:
	var top: Dictionary = tower.back()
	top["size"] = new_size
	var node = top.get("node")
	if is_instance_valid(node):
		var mesh_size: Vector3 = (node.mesh as BoxMesh).size
		var target: Vector3 = node.scale
		target.x = new_size.x / mesh_size.x
		target.z = new_size.y / mesh_size.z
		node.create_tween().tween_property(node, "scale", target, ZOOM_STRETCH_TIME) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


## Eraser effect: removes one random cursed block from the bag (and the pause list).
func _erase_cursed() -> bool:
	var present: Array = []
	for outcome in BAD_OUTCOMES:
		if _bag_count(int(outcome["type"])) > 0:
			present.append(outcome)
	if present.is_empty():
		_show_toast("NOTHING TO ERASE")
		return false
	var outcome: Dictionary = present.pick_random()
	var type := int(outcome["type"])
	bag_template[type] = _bag_count(type) - 1
	if bag_template[type] <= 0:
		bag_template.erase(type)
	var at := bag.find(type)
	if at >= 0:
		bag.remove_at(at)
	var name_key: String = outcome["name"]
	cursed_taken[name_key] = maxi(int(cursed_taken.get(name_key, 0)) - 1, 0)
	_show_toast("ERASED  %s" % name_key)
	return true


## Bomb effect. `bomb` is the node just placed on top of the tower. Removes up to BOMB_BLOCKS
## blocks under it, scores them again, then drops the bomb onto what is left. Returns true if
## anything blew up.
func _demolish(bomb: MeshInstance3D, color: Color) -> bool:
	var n := mini(BOMB_BLOCKS, tower.size() - 2)  # The foundation (index 0) is never removed.
	if n <= 0:
		return false
	sfx.play("boom")
	var bomb_entry: Dictionary = tower.pop_back()
	var gained := 0.0
	for i in n:
		var entry: Dictionary = tower.pop_back()
		gained += maxf(float(entry.get("points", 0.0)), 0.0)
		var node = entry.get("node")
		if is_instance_valid(node):
			_make_debris(entry["pos"], entry["size"], node.get_meta("color"))
			node.queue_free()
		for j in range(blackholes.size() - 1, -1, -1):
			if blackholes[j].is_equal_approx(entry["pos"]):
				blackholes.remove_at(j)  # A demolished black hole stops working.
	score += gained
	removed_height += n  # The slide speed drops back by the height that was removed.
	_show_toast("BOOM!  +%s  (slower)" % _fmt_points(gained))
	# Drop the bomb onto the new top, trimmed to the part that overlaps it.
	var top: Dictionary = tower.back()
	var tp: Vector3 = top["pos"]
	var ts: Vector2 = top["size"]
	var bp: Vector3 = bomb_entry["pos"]
	var bs: Vector2 = bomb_entry["size"]
	var lo_x := maxf(tp.x - ts.x / 2.0, bp.x - bs.x / 2.0)
	var hi_x := minf(tp.x + ts.x / 2.0, bp.x + bs.x / 2.0)
	var lo_z := maxf(tp.z - ts.y / 2.0, bp.z - bs.y / 2.0)
	var hi_z := minf(tp.z + ts.y / 2.0, bp.z + bs.y / 2.0)
	if hi_x - lo_x <= 0.01 or hi_z - lo_z <= 0.01:
		_make_debris(bp, bs, color)  # It missed the new top completely: the bomb is gone too.
		bomb.queue_free()
		return true
	var new_pos := Vector3((lo_x + hi_x) / 2.0, tp.y + BLOCK_HEIGHT, (lo_z + hi_z) / 2.0)
	var new_size := Vector2(hi_x - lo_x, hi_z - lo_z)
	bomb_entry["pos"] = new_pos
	bomb_entry["size"] = new_size
	tower.append(bomb_entry)
	(bomb.mesh as BoxMesh).size = Vector3(new_size.x / bomb.scale.x, BLOCK_HEIGHT, new_size.y / bomb.scale.z)  # The node may be stretched by zoom blocks.
	bomb.create_tween().tween_property(bomb, "position", new_pos, 0.3) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	return true


# ------------------------------------------------------------- upgrades ----

func _refill_bag() -> void:
	bag.clear()
	for type in bag_template:
		for n in int(bag_template[type]):
			bag.append(type)
	bag.shuffle()


## Recycle: puts a copy of the last special block placed (not cursed, not a recycle) into the
## bag. The recycle block itself stays in the bag.
func _recycle_copy() -> void:
	var copy := BlockType.NORMAL
	for i in range(tower.size() - 1, 0, -1):
		var t := int(tower[i].get("type", BlockType.NORMAL))
		if t == BlockType.NORMAL or t == BlockType.RECYCLE or _is_cursed_type(t):
			continue
		copy = t
		break
	if copy == BlockType.NORMAL:
		_show_toast("RECYCLE  nothing to copy", RECYCLE_COLOR)
		return
	_add_to_bag(copy, 1)  # Its card pops up.
	var id: String = BlockType.keys()[copy].to_lower()  # Block type -> upgrade id.
	upgrade_levels[id] = int(upgrade_levels.get(id, 0)) + 1
	_show_toast("RECYCLE  +1 %s in your bag" % BLOCK_NAMES[copy], RECYCLE_COLOR)


func _draw_block_type() -> int:
	draw_from_bag = false
	if lockdown_left > 0:
		lockdown_left -= 1
		return BlockType.NORMAL  # Locked down: nothing special, and the bag isn't touched.
	if destiny_left > 0:
		destiny_left -= 1
		var good := _draw_good_special()
		if good >= 0:
			return good
	draw_from_bag = true
	return _draw_from_bag()


## Takes the next block out of the bag (without replacement). An empty bag is refilled with every
## block you own, minus the ones already in your hand this turn.
func _draw_from_bag() -> int:
	if bag.is_empty():
		_refill_bag()
		for i in hand.size():
			if hand_bag[i] and bag.size() > 1 and bag.has(hand[i]):
				bag.remove_at(bag.find(hand[i]))
	return bag.pop_back()


## Adds blocks to the bag permanently and to the current round right away.
func _add_to_bag(type: int, count: int) -> void:
	_discover_type(type)
	bag_template[type] = int(bag_template.get(type, 0)) + count
	for n in count:
		bag.append(type)
	bag.shuffle()
	for n in mini(count, GAIN_MAX_SHOWN):
		_announce_gain(type)


## Queues a pop-up card for a block that was just added to the bag.
func _announce_gain(type: int) -> void:
	sfx.play("gain")
	gain_queue.append(type)
	if not gain_busy:
		_gain_next()


## Shows the next queued card (pop in, hold, fade out), then the one after it.
func _gain_next() -> void:
	if gain_queue.is_empty():
		gain_busy = false
		gain_panel.visible = false
		return
	gain_busy = true
	var type: int = gain_queue.pop_front()
	var info := _bag_row_info(type)
	gain_name.text = str(info[0])
	var tex: Texture2D = null
	if str(info[1]) != "":
		tex = load(str(info[1])) as Texture2D
	gain_icon.texture = tex
	gain_icon.visible = tex != null
	gain_swatch.visible = tex == null
	gain_swatch.color = _block_color(tower.size()) if tower.size() > 0 else Color(0.78, 0.85, 0.75)
	if type == BlockType.NORMAL:
		gain_tag.text = "NORMAL BLOCK"
		gain_tag.add_theme_color_override("font_color", Color(0.75, 0.8, 0.75))
	elif _is_cursed_type(type):
		gain_tag.text = "CURSED BLOCK"
		gain_tag.add_theme_color_override("font_color", Color(1.0, 0.4, 0.45))
	else:
		gain_tag.text = "SPECIAL BLOCK"
		gain_tag.add_theme_color_override("font_color", Color(1.0, 0.85, 0.35))
	var hold := GAIN_HOLD if gain_queue.is_empty() else GAIN_HOLD_FAST
	gain_panel.visible = true
	gain_panel.modulate.a = 0.0
	gain_panel.scale = Vector2(0.7, 0.7)
	var tw := gain_panel.create_tween()
	tw.set_parallel(true)
	tw.tween_property(gain_panel, "modulate:a", 1.0, 0.12)
	tw.tween_property(gain_panel, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.chain().tween_interval(hold)
	tw.chain().tween_property(gain_panel, "modulate:a", 0.0, 0.15)
	tw.chain().tween_callback(_gain_next)


func _bag_count(type: int) -> int:
	return int(bag_template.get(type, 0))


## Called after every placed block: offer an upgrade choice when one is due,
## otherwise just send in the next block.
func _after_place() -> void:
	var offers: Array[String] = []
	if treasure_pending:
		treasure_pending = false
		offers.append("TREASURE FOUND!")
	pending_offers = offers
	if _show_next_offer():
		return
	_continue_play()


## Sends in the next block, unless the round's target has been reached: then the round is won.
func _continue_play() -> void:
	if score - round_start_score >= round_target:
		_round_won()
		return
	_spawn_moving()
	_update_ui()


## Shows the next queued upgrade offer. Returns false when none are left.
func _show_next_offer() -> bool:
	while not pending_offers.is_empty():
		if _offer_upgrades(pending_offers.pop_front()):
			return true
	return false


## Ids of upgrades that haven't reached their max level yet.
func _available_upgrades() -> Array:
	var available: Array = []
	for id in UPGRADES:
		var max_level := int(UPGRADES[id]["max_level"])
		if max_level == UNLIMITED or int(upgrade_levels.get(id, 0)) < max_level:
			available.append(id)
	return available


## Shows up to CHOICES_PER_OFFER random upgrades that aren't maxed out, plus Skip.
## Returns false (and shows nothing) if every upgrade is maxed.
func _offer_upgrades(title_text: String = "CHOOSE A BLOCK") -> bool:
	var available := _available_upgrades()
	if available.is_empty():
		return false
	available.shuffle()
	available = available.slice(0, CHOICES_PER_OFFER)
	for offered in available:
		_discover_id(str(offered))

	for c in upgrade_box.get_children():
		c.queue_free()
	var title := Label.new()
	title.text = title_text
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 44)
	upgrade_box.add_child(title)

	# Cards side by side...
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	upgrade_box.add_child(row)
	for id in available:
		row.add_child(_make_upgrade_card(id))

	# ...with Skip underneath.
	var skip := Button.new()
	skip.text = "Skip"
	skip.custom_minimum_size = Vector2(300, 80)
	skip.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	skip.add_theme_font_size_override("font_size", 30)
	skip.pressed.connect(_on_upgrade_chosen.bind(""))
	upgrade_box.add_child(skip)

	state = State.UPGRADE
	sfx.play("offer")
	hud_layer.visible = false
	pause_button.visible = false
	hint_label.text = ""
	upgrade_root.visible = true
	return true


func _make_upgrade_card(id: String) -> Button:
	var def: Dictionary = UPGRADES[id]
	var level := int(upgrade_levels.get(id, 0))
	var color := _upgrade_color(id)
	var card := Button.new()
	card.custom_minimum_size = Vector2(216, 520)
	card.add_theme_stylebox_override("normal", _card_style(color))
	card.add_theme_stylebox_override("hover", _card_style(color.lightened(0.15)))
	card.add_theme_stylebox_override("pressed", _card_style(color.darkened(0.15)))
	card.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	card.pressed.connect(_on_upgrade_chosen.bind(id))
	var level_text := "x%d" % (level + 1)  # How many you will have after taking it.
	var box := _card_content(str(def["name"]), str(def["icon"]), color, level_text, _upgrade_desc(id))
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 12)
	card.add_child(box)
	return card


## A card for the pause menu: the same look as an upgrade card, but not a button.
func _make_owned_card(card_name: String, icon_path: String, color: Color, tag: String, desc: String) -> PanelContainer:
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(216, 520)
	card.mouse_filter = Control.MOUSE_FILTER_PASS  # Let drags reach the scroll container.
	var sb := _card_style(color)
	sb.set_content_margin_all(12)
	card.add_theme_stylebox_override("panel", sb)
	card.add_child(_card_content(card_name, icon_path, color, tag, desc))
	return card


func _card_content(card_name: String, icon_path: String, color: Color, tag: String, desc: String) -> VBoxContainer:
	var ink := _card_ink(color)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tex: Texture2D = load(icon_path) as Texture2D if icon_path != "" else null
	if tex:
		var icon := TextureRect.new()
		icon.texture = tex
		icon.custom_minimum_size = Vector2(0, 150)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(icon)
	box.add_child(_card_label(card_name.to_upper(), 24, 1.0, ink))
	box.add_child(_card_label(desc, 20, 0.95, ink))
	# The count ("x3") sits at the bottom of the card.
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(spacer)
	if tag != "":
		box.add_child(_card_label(tag, 30, 0.85, ink))
	return box


## The block's color, used as the card color.
func _upgrade_color(id: String) -> Color:
	return UPGRADE_COLORS.get(id, Color(0.35, 0.35, 0.4))


func _card_style(color: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(18)
	sb.set_content_margin_all(8)
	return sb


## Dark text on light cards, white text on dark ones.
func _card_ink(bg: Color) -> Color:
	return Color(0.07, 0.08, 0.12) if bg.get_luminance() > 0.5 else Color.WHITE


## What a cursed block does, for its card in the pause menu.
func _cursed_desc(card_name: String) -> String:
	match card_name:
		"Negative":
			return "When placed, takes away %dx the normal points instead of giving them." % NEGATIVE_MULT
		"Small":
			return "Smaller."
		"Lockdown":
			return "The next %d blocks are guaranteed normal." % LOCKDOWN_BLOCKS
		"Monster":
			return "Takes %d hit to place." % MONSTER_TAPS
		"Shackle":
			return "When placed, the block is removed from your bag. If placed imperfectly, you lose a block option (never below one)."
		"Clutter":
			return "When placed, adds a normal block to your bag."
		"Midas":
			return "When placed, all your block options next turn turn into golden blocks."
		"Sleepy":
			return "While visible, multiplies the score of every block by %sx. Several multiply together." % str(SLEEPY_MULT)
	return ""


func _card_label(text: String, font_size: int, alpha: float, ink := Color.WHITE) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", Color(ink.r, ink.g, ink.b, alpha))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _upgrade_desc(id: String) -> String:
	# Say what the block does, not that it goes into the bag.
	match id:
		"immortal":
			return "When placed, it is never cut: it stays where you drop it and keeps the tower's width, but is never smaller than a quarter of the first block."
		"magnet":
			return "When placed perfectly, all blocks snap as long as the magnet block is visible. The effect stacks."
		"curse":
			return "When taken, random special blocks and a random cursed block go into your bag."
		"sacrifice":
			return "When placed, you get extra points for what it cuts off. The more it cuts, the more it pays."
		"blackhole":
			return "When placed, while visible, slows by 2 when close to center."
		"jackpot":
			return "When placed, you have %d%% to win the pot. Otherwise, the score is added to the pot. The pot is worth +1x per miss." % int(JACKPOT_CHANCE * 100.0)
		"hand":
			return "When placed, scores 1 point for every block option you have."
		"arrow":
			return "When placed, adds 1 to the bonus points every block scores for going straight, forever. Each bounce before placing drops it by 1."
		"golden":
			return "When placed, gives you $2."
		"diamond":
			return "When placed perfectly, the block is removed from your bag. Every perfect placement gives you an extra $1, forever."
		"focus":
			return "When placed perfectly, adds three options to the next turn."
		"lucky":
			return "When placed, adds 1% chance to get 5x score when placing a block."
		"crit":
			return "When placed perfectly, while visible, adds 10x to the multiplier of placing a block perfectly."
		"precision":
			return "When placed, adds 1x to the multiplier of placing a block perfectly, forever."
		"option":
			return "When placed, the block is removed from your bag. You get an extra block option."
		"recycle":
			return "When placed, adds a copy of the last special block you placed to your bag."
		"lightning":
			return "When placed perfectly, retrigger up to the last three visible special blocks you placed, including lightning blocks."
		"speed":
			return "When placed, speeds the game up a little and multiplies every block's score by the current speed (rounded up)."
		"doctor":
			return "When placed perfectly, grows by %d%% of the initial size, plus %d%% per extra life you have." % [int(DOCTOR_GROWTH * 100.0), int(DOCTOR_GROWTH_PER_LIFE * 100.0)]
		"destiny":
			return "When placed perfectly, the next block is guaranteed to be special, + 1 per wish you have."
		"reaper":
			return "When placed perfectly, destroys one block from your bag and doubles the base score forever."
		"elite":
			return "When placed, scores 1 point for every visible special block."
		"socialist":
			return "When placed, scores 1 point for every visible normal block."
		"extralife":
			return "When placed, the block is removed from your bag. You get an extra life."
		"dice":
			return "When placed, roll a dice and score that many times the base points. Retriggers every visible dice."
		"twin":
			return "When placed, the next block scores double. Twin blocks accumulate when placed one after the other."
		"eraser":
			return "When placed, remove one cursed block from your bag. Scores one point per cursed block removed by eraser blocks."
		"karma":
			return "When placed, scores as many points as the cursed blocks you have placed."
		"wish":
			return "When placed, the block is removed from your bag. You get a wish."
		"bomb":
			return "When placed perfectly, blows up %d blocks under it, except the foundation. They score again." % BOMB_BLOCKS
		"tower":
			return "When placed, scores as many points as there are blocks in the tower."
		"combo":
			return "When placed, it scores 1 + your current perfect streak. Other score amplifiers apply."
		"treasure":
			return "When placed perfectly, you gain an upgrade. %d%% chance to get a random cursed block instead." % int(TREASURE_CURSE_CHANCE * 100.0)
		"cold":
			return "When placed, slows the game for the rest of the run. While on screen, it adds to your score multiplier the slower the game is."
		"prism":
			return "While on screen, each prism raises the multiplier on all blocks by +%dx." % PRISM_MULT_STEP
		"rock":
			return "When placed, raises the base score of every block by +%d for the rest of the run." % ROCK_BASE_STEP
		"zoom":
			return "When placed, grows the tower by %d%%." % int(round(ZOOM_STRETCH_STEP * 100.0))
		"perfect":
			return "When placed perfectly, raises the base score multiplier by %dx." % int(PERFECT_MULT_STEP)
	return ""


## id == "" means the player skipped.
## Cursed Bargain: random special blocks plus random cursed ones go into the bag.
## Returns a short message listing what was added.
## Puts one random cursed block in the bag, records it for the pause list and returns its name.
func _add_bad_outcome() -> String:
	var outcome: Dictionary = BAD_OUTCOMES.pick_random()
	_add_to_bag(int(outcome["type"]), int(outcome["count"]))
	cursed_taken[outcome["name"]] = int(cursed_taken.get(outcome["name"], 0)) + 1
	return str(outcome["name"])


func _apply_curse() -> String:
	var good: Array[String] = []
	for n in CURSE_GOOD_COUNT:
		var type: int = GOOD_TYPES.pick_random()
		_add_to_bag(type, 1)
		var good_id: String = BlockType.keys()[type].to_lower()  # Block type -> upgrade id.
		upgrade_levels[good_id] = int(upgrade_levels.get(good_id, 0)) + 1
		good.append(BLOCK_NAMES[type])
	var bad: Array[String] = []
	for n in CURSE_BAD_COUNT:
		bad.append(_add_bad_outcome())
	return "+ %s\nCURSED: %s" % [", ".join(good), ", ".join(bad)]


## Feedback for what a block just did: a burst in its color where it landed, plus a screen flash
## (and sometimes a shake) for the bigger effects. Blocks whose effect needs a perfect placement
## only fire when it was one. Normal blocks have no effect, so nothing happens.
func _effect_vfx(pos: Vector3, size: Vector2, color: Color, perfect: bool, twin_applied: bool, jackpot_won: bool) -> void:
	var fired := moving_type != BlockType.NORMAL
	var alpha := 0.0
	var big := 0.0
	match moving_type:
		BlockType.BOMB:
			fired = perfect
			alpha = 0.4
			big = 0.5
		BlockType.REAPER:
			fired = perfect
			alpha = 0.45
			big = 0.4
		BlockType.DIAMOND:
			fired = perfect
			alpha = 0.3
		BlockType.GOLDEN:
			alpha = 0.2
		BlockType.WISH, BlockType.DESTINY, BlockType.EXTRALIFE, BlockType.MAGNET, BlockType.OPTION:
			fired = perfect
			alpha = 0.0 if moving_type == BlockType.MAGNET else 0.3
		BlockType.TREASURE:
			fired = treasure_pending  # Only a good chest (not a cursed one).
			alpha = 0.3
		BlockType.JACKPOT:
			alpha = 0.45 if jackpot_won else 0.0
		BlockType.SPEED, BlockType.ZOOM, BlockType.TWIN:
			alpha = 0.25
		BlockType.RECYCLE:
			alpha = 0.2
		BlockType.LIGHTNING:
			fired = perfect
			alpha = 0.4
			big = 0.3
		BlockType.DOCTOR:
			fired = perfect
			alpha = 0.15
		BlockType.DICE, BlockType.ERASER, BlockType.BLACKHOLE:
			alpha = 0.15
	if fired:
		_perfect_vfx(pos, size, color, 0.9)
		if alpha > 0.0:
			_flash(color, alpha)
		shake = maxf(shake, big)
	if twin_applied:
		_flash(TWIN_COLOR, 0.25)  # The golden touch just paid out.


## Full screen color flash that fades out.
func _flash(color: Color, alpha: float) -> void:
	curse_flash.color = color
	curse_flash.modulate.a = alpha
	curse_flash.create_tween().tween_property(curse_flash, "modulate:a", 0.0, 0.7)


## Loud feedback for a cursed chest: red screen flash, a short camera shake and a red message.
func _curse_feedback(text: String) -> void:
	_flash(Color(0.7, 0.0, 0.15), 0.45)
	shake = 0.35
	_show_toast(text, Color(1.0, 0.35, 0.4))


## Flashes a message on the hint label for a couple of seconds while playing.
func _show_toast(text: String, color := Color(1, 1, 1, 0.9)) -> void:
	hint_label.text = text
	hint_label.add_theme_color_override("font_color", color)
	get_tree().create_timer(3.0).timeout.connect(func() -> void:
		if state == State.PLAYING and hint_label.text == text:
			hint_label.text = "")


# --------------------------------------------------------------- rounds ----

## Points needed to win round n.
func _round_target(n: int) -> float:
	return roundf(ROUND_BASE_TARGET * pow(ROUND_GROWTH, n - 1))


## The round's target was reached: the sliding block is dropped and the success screen opens.
func _round_won() -> void:
	if state != State.PLAYING:
		return
	state = State.SUCCESS
	# The payout: a clear bonus plus a speed bonus for finishing under par (blocks, counted as
	# many as the target has points): floor(log2(par - blocks placed)).
	var par := int(round_target)
	var left := par - round_blocks
	var speed_bonus := int(floor(log(float(left)) / log(2.0))) if left >= 1 else 0
	var during := round_earned  # Golden and diamond blocks.
	_earn(ROUND_CLEAR_PAY + speed_bonus)
	if moving:
		moving.queue_free()  # Its card goes back into the bag the next time the hand is dealt.
		moving = null
	sfx.play("offer")
	hint_label.text = ""
	for c in upgrade_box.get_children():
		c.queue_free()
	var title := Label.new()
	title.text = "ROUND %d COMPLETE" % round_num
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 54)
	upgrade_box.add_child(title)
	var made := Label.new()
	made.text = "You made $ %d" % round_earned
	made.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	made.add_theme_font_size_override("font_size", 46)
	made.add_theme_color_override("font_color", MONEY_COLOR)
	upgrade_box.add_child(made)
	var detail := Label.new()
	detail.text = "Round clear  $ %d\nSpeed bonus  $ %d   (par %d blocks, you used %d)" % [ROUND_CLEAR_PAY, speed_bonus, par, round_blocks]
	if during > 0:
		detail.text += "\nGolden and diamond blocks  $ %d" % during
	detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	detail.add_theme_font_size_override("font_size", 26)
	detail.modulate = Color(1, 1, 1, 0.85)
	upgrade_box.add_child(detail)
	var total := Label.new()
	total.text = "SCORE  %s     TOTAL  $ %d" % [_fmt_points(score), money]
	total.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	total.add_theme_font_size_override("font_size", 28)
	total.modulate = Color(1, 1, 1, 0.75)
	upgrade_box.add_child(total)
	var go := Button.new()
	go.text = "To the shop"
	go.custom_minimum_size = Vector2(340, 90)
	go.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	go.add_theme_font_size_override("font_size", 36)
	go.pressed.connect(_open_shop)
	upgrade_box.add_child(go)
	upgrade_root.visible = true
	_update_ui()


## Money earned (this round too).
func _earn(amount: int) -> void:
	money += amount
	round_earned += amount


## What a shop block costs: it rises with every time you already bought it.
func _shop_price(id: String) -> int:
	return SHOP_BASE_PRICE + SHOP_PRICE_STEP * int(shop_bought.get(id, 0))


func _open_shop() -> void:
	sfx.play("click")
	state = State.SHOP
	# Fresh stock every round (the curse card is not for sale).
	var stock := _available_upgrades()
	stock.erase("curse")
	stock.shuffle()
	shop_offers.clear()
	for id in stock.slice(0, CHOICES_PER_OFFER):
		shop_offers.append(str(id))
		_discover_id(str(id))
	_build_shop()
	_update_ui()


func _build_shop() -> void:
	for c in upgrade_box.get_children():
		c.queue_free()
	var title := Label.new()
	title.text = "SHOP"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 54)
	upgrade_box.add_child(title)
	var cash := Label.new()
	cash.text = "$ %d" % money
	cash.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cash.add_theme_font_size_override("font_size", 46)
	cash.add_theme_color_override("font_color", MONEY_COLOR)
	upgrade_box.add_child(cash)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	upgrade_box.add_child(row)
	for id in shop_offers:
		row.add_child(_make_shop_card(id))
	var next := Button.new()
	next.text = "Next round"
	next.custom_minimum_size = Vector2(340, 90)
	next.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	next.add_theme_font_size_override("font_size", 36)
	next.pressed.connect(_next_round)
	upgrade_box.add_child(next)
	upgrade_root.visible = true


## A shop card: the upgrade card with its price at the bottom. Greyed out when you can't pay.
func _make_shop_card(id: String) -> Button:
	var def: Dictionary = UPGRADES[id]
	var price := _shop_price(id)
	var color := _upgrade_color(id)
	var card := Button.new()
	card.custom_minimum_size = Vector2(216, 520)
	card.add_theme_stylebox_override("normal", _card_style(color))
	card.add_theme_stylebox_override("hover", _card_style(color.lightened(0.15)))
	card.add_theme_stylebox_override("pressed", _card_style(color.darkened(0.15)))
	card.add_theme_stylebox_override("disabled", _card_style(color.darkened(0.55)))
	card.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	card.disabled = money < price
	card.pressed.connect(_buy.bind(id))
	var box := _card_content(str(def["name"]), str(def["icon"]), color, "$ %d" % price, _upgrade_desc(id))
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 12)
	card.add_child(box)
	return card


func _buy(id: String) -> void:
	var price := _shop_price(id)
	if state != State.SHOP or money < price:
		return
	money -= price
	shop_bought[id] = int(shop_bought.get(id, 0)) + 1
	sfx.play("pick")
	_grant_upgrade(id)
	# The bought block is replaced by another random one (not already for sale here).
	var spot := shop_offers.find(id)
	var stock := _available_upgrades()
	stock.erase("curse")
	for offered in shop_offers:
		stock.erase(offered)
	if spot >= 0:
		if stock.is_empty():
			shop_offers.remove_at(spot)  # Nothing else left to sell.
		else:
			var fresh: String = str(stock.pick_random())
			shop_offers[spot] = fresh
			_discover_id(fresh)
	_build_shop()  # With the new stock, prices and balance.


## Done shopping: the next round starts on the same tower, with a higher target.
func _next_round() -> void:
	sfx.play("click")
	round_num += 1
	round_target = _round_target(round_num)
	round_start_score = score
	round_earned = 0
	round_blocks = 0
	upgrade_root.visible = false
	state = State.PLAYING
	_spawn_moving()
	_update_ui()


## Gives an upgrade: counts it and adds its blocks to the bag (id "" = nothing).
func _grant_upgrade(id: String) -> void:
	if id != "":
		if id != "curse":  # A curse is listed by the blocks it gives (see _apply_curse).
			upgrade_levels[id] = int(upgrade_levels.get(id, 0)) + 1
		match id:
			"immortal":
				_add_to_bag(BlockType.IMMORTAL, BAG_IMMORTAL_PER_UPGRADE)
			"magnet":
				_add_to_bag(BlockType.MAGNET, BAG_MAGNET_PER_UPGRADE)
			"perfect":
				_add_to_bag(BlockType.PERFECT, BAG_PERFECT_PER_UPGRADE)
			"zoom":
				_add_to_bag(BlockType.ZOOM, BAG_ZOOM_PER_UPGRADE)
			"rock":
				_add_to_bag(BlockType.ROCK, BAG_ROCK_PER_UPGRADE)
			"prism":
				_add_to_bag(BlockType.PRISM, BAG_PRISM_PER_UPGRADE)
			"cold":
				_add_to_bag(BlockType.COLD, BAG_COLD_PER_UPGRADE)
			"treasure":
				_add_to_bag(BlockType.TREASURE, BAG_TREASURE_PER_UPGRADE)
			"jackpot":
				_add_to_bag(BlockType.JACKPOT, BAG_JACKPOT_PER_UPGRADE)
			"speed":
				_add_to_bag(BlockType.SPEED, BAG_SPEED_PER_UPGRADE)
			"lightning":
				_add_to_bag(BlockType.LIGHTNING, BAG_LIGHTNING_PER_UPGRADE)
			"recycle":
				_add_to_bag(BlockType.RECYCLE, BAG_RECYCLE_PER_UPGRADE)
			"option":
				_add_to_bag(BlockType.OPTION, BAG_OPTION_PER_UPGRADE)
			"precision":
				_add_to_bag(BlockType.PRECISION, BAG_PRECISION_PER_UPGRADE)
			"crit":
				_add_to_bag(BlockType.CRIT, BAG_CRIT_PER_UPGRADE)
			"lucky":
				_add_to_bag(BlockType.LUCKY, BAG_LUCKY_PER_UPGRADE)
			"focus":
				_add_to_bag(BlockType.FOCUS, BAG_FOCUS_PER_UPGRADE)
			"hand":
				_add_to_bag(BlockType.HAND, BAG_HAND_PER_UPGRADE)
			"arrow":
				_add_to_bag(BlockType.ARROW, BAG_ARROW_PER_UPGRADE)
			"golden":
				_add_to_bag(BlockType.GOLDEN, BAG_GOLDEN_PER_UPGRADE)
			"diamond":
				_add_to_bag(BlockType.DIAMOND, BAG_DIAMOND_PER_UPGRADE)
			"doctor":
				_add_to_bag(BlockType.DOCTOR, BAG_DOCTOR_PER_UPGRADE)
			"destiny":
				_add_to_bag(BlockType.DESTINY, BAG_DESTINY_PER_UPGRADE)
			"reaper":
				_add_to_bag(BlockType.REAPER, BAG_REAPER_PER_UPGRADE)
			"elite":
				_add_to_bag(BlockType.ELITE, BAG_ELITE_PER_UPGRADE)
			"socialist":
				_add_to_bag(BlockType.SOCIALIST, BAG_SOCIALIST_PER_UPGRADE)
			"extralife":
				_add_to_bag(BlockType.EXTRALIFE, BAG_EXTRALIFE_PER_UPGRADE)
			"dice":
				_add_to_bag(BlockType.DICE, BAG_DICE_PER_UPGRADE)
			"twin":
				_add_to_bag(BlockType.TWIN, BAG_TWIN_PER_UPGRADE)
			"eraser":
				_add_to_bag(BlockType.ERASER, BAG_ERASER_PER_UPGRADE)
			"karma":
				_add_to_bag(BlockType.KARMA, BAG_KARMA_PER_UPGRADE)
			"wish":
				_add_to_bag(BlockType.WISH, BAG_WISH_PER_UPGRADE)
			"bomb":
				_add_to_bag(BlockType.BOMB, BAG_BOMB_PER_UPGRADE)
			"tower":
				_add_to_bag(BlockType.TOWER, BAG_TOWER_PER_UPGRADE)
			"combo":
				_add_to_bag(BlockType.COMBO, BAG_COMBO_PER_UPGRADE)
			"blackhole":
				_add_to_bag(BlockType.BLACKHOLE, BAG_BLACKHOLE_PER_UPGRADE)
			"sacrifice":
				_add_to_bag(BlockType.SACRIFICE, BAG_SACRIFICE_PER_UPGRADE)
			"curse":
				_apply_curse()  # Each block it gives pops up as a card.


func _on_upgrade_chosen(id: String) -> void:
	if id != "":
		sfx.play("pick")
	_grant_upgrade(id)
	upgrade_root.visible = false
	if _show_next_offer():
		return  # Another offer is queued (e.g. scheduled one plus a treasure).
	state = State.PLAYING
	_continue_play()
	if toast_text != "":
		_show_toast(toast_text)
		toast_text = ""


# --------------------------------------------------------------- blocks ----

func _make_block(pos: Vector3, size: Vector2, color: Color, decal := true) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = Vector3(size.x, BLOCK_HEIGHT, size.y)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.9
	if color == GOLDEN_COLOR or color == DIAMOND_COLOR:
		mat.metallic = 0.8 if color == GOLDEN_COLOR else 0.3
		mat.roughness = 0.2
	if color == PRECISION_COLOR:
		# The metal block: shiny steel, with only a faint glow.
		mat.metallic = 0.85
		mat.roughness = 0.28
		mat.emission_enabled = true
		mat.emission = color * 0.3
	if color == IMMORTAL_COLOR or color == MAGNET_COLOR or color == PERFECT_COLOR \
			or color == ZOOM_COLOR or color == PRISM_COLOR or color == COLD_COLOR \
			or color == TREASURE_COLOR or color == COMBO_COLOR or color == TOWER_COLOR or color == BOMB_COLOR or color == WISH_COLOR or color == KARMA_COLOR or color == EXTRALIFE_COLOR or color == DICE_COLOR or color == TWIN_COLOR or color == ERASER_COLOR or color == SPEED_COLOR or color == LIGHTNING_COLOR or color == RECYCLE_COLOR or color == OPTION_COLOR or color == CRIT_COLOR or color == LUCKY_COLOR or color == FOCUS_COLOR or color == HAND_COLOR or color == ARROW_COLOR or color == GOLDEN_COLOR or color == DIAMOND_COLOR or color == DOCTOR_COLOR or color == DESTINY_COLOR or color == REAPER_COLOR or color == ELITE_COLOR or color == SOCIALIST_COLOR or color == JACKPOT_COLOR or color == BLACKHOLE_COLOR \
			or color == SACRIFICE_COLOR \
			or color == ROCK_COLOR:
		mat.emission_enabled = true
		mat.emission = color
		mat.emission_energy_multiplier = 0.4
	mesh.material = mat
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	mi.set_meta("color", color)
	if decal:
		var icon_path := _icon_for_color(color)
		if icon_path != "":
			_add_decal(mi, icon_path, size)
	return mi


## Special blocks are tinted; the tint tells us which icon belongs on top.
func _icon_for_color(color: Color) -> String:
	if color == IMMORTAL_COLOR:
		return UPGRADES["immortal"]["icon"]
	if color == MAGNET_COLOR:
		return UPGRADES["magnet"]["icon"]
	if color == PERFECT_COLOR:
		return UPGRADES["perfect"]["icon"]
	if color == ZOOM_COLOR:
		return UPGRADES["zoom"]["icon"]
	if color == ROCK_COLOR:
		return UPGRADES["rock"]["icon"]
	if color == PRISM_COLOR:
		return UPGRADES["prism"]["icon"]
	if color == COLD_COLOR:
		return UPGRADES["cold"]["icon"]
	if color == JACKPOT_COLOR:
		return UPGRADES["jackpot"]["icon"]
	if color == SPEED_COLOR:
		return UPGRADES["speed"]["icon"]
	if color == LIGHTNING_COLOR:
		return UPGRADES["lightning"]["icon"]
	if color == RECYCLE_COLOR:
		return UPGRADES["recycle"]["icon"]
	if color == OPTION_COLOR:
		return UPGRADES["option"]["icon"]
	if color == PRECISION_COLOR:
		return UPGRADES["precision"]["icon"]
	if color == CRIT_COLOR:
		return UPGRADES["crit"]["icon"]
	if color == LUCKY_COLOR:
		return UPGRADES["lucky"]["icon"]
	if color == FOCUS_COLOR:
		return UPGRADES["focus"]["icon"]
	if color == HAND_COLOR:
		return UPGRADES["hand"]["icon"]
	if color == ARROW_COLOR:
		return UPGRADES["arrow"]["icon"]
	if color == GOLDEN_COLOR:
		return UPGRADES["golden"]["icon"]
	if color == DIAMOND_COLOR:
		return UPGRADES["diamond"]["icon"]
	if color == DOCTOR_COLOR:
		return UPGRADES["doctor"]["icon"]
	if color == DESTINY_COLOR:
		return UPGRADES["destiny"]["icon"]
	if color == REAPER_COLOR:
		return UPGRADES["reaper"]["icon"]
	if color == ELITE_COLOR:
		return UPGRADES["elite"]["icon"]
	if color == SOCIALIST_COLOR:
		return UPGRADES["socialist"]["icon"]
	if color == EXTRALIFE_COLOR:
		return UPGRADES["extralife"]["icon"]
	if color == DICE_COLOR:
		return UPGRADES["dice"]["icon"]
	if color == TWIN_COLOR:
		return UPGRADES["twin"]["icon"]
	if color == ERASER_COLOR:
		return UPGRADES["eraser"]["icon"]
	if color == KARMA_COLOR:
		return UPGRADES["karma"]["icon"]
	if color == WISH_COLOR:
		return UPGRADES["wish"]["icon"]
	if color == BOMB_COLOR:
		return UPGRADES["bomb"]["icon"]
	if color == TOWER_COLOR:
		return UPGRADES["tower"]["icon"]
	if color == COMBO_COLOR:
		return UPGRADES["combo"]["icon"]
	if color == TREASURE_COLOR:
		return UPGRADES["treasure"]["icon"]
	if color == BLACKHOLE_COLOR:
		return UPGRADES["blackhole"]["icon"]
	if color == SACRIFICE_COLOR:
		return UPGRADES["sacrifice"]["icon"]
	if color == NEGATIVE_COLOR:
		return NEGATIVE_ICON
	if color == LOCKDOWN_COLOR:
		return LOCKDOWN_ICON
	if color == SMALL_COLOR:
		return SMALL_ICON
	if color == CLUTTER_COLOR:
		return CLUTTER_ICON
	if color == SHACKLE_COLOR:
		return SHACKLE_ICON
	if color == SLEEPY_COLOR:
		return SLEEPY_ICON
	if color == MIDAS_COLOR:
		return MIDAS_ICON
	if color == MONSTER_COLOR:
		return MONSTER_ICON
	return ""


## Lays the upgrade's icon flat on the block's top face, turned 45 degrees so it
## reads upright from the isometric camera.
func _add_decal(block: MeshInstance3D, icon_path: String, size: Vector2) -> void:
	var tex := load(icon_path) as Texture2D
	if tex == null:
		return
	var sprite := Sprite3D.new()
	sprite.texture = tex
	sprite.axis = Vector3.AXIS_Y
	sprite.shaded = false
	sprite.rotation_degrees.y = 45.0
	sprite.position.y = BLOCK_HEIGHT / 2.0 + 0.01
	sprite.pixel_size = minf(size.x, size.y) * 0.7 / float(tex.get_width())
	block.add_child(sprite)


func _has_upgrade(id: String) -> bool:
	return int(upgrade_levels.get(id, 0)) > 0


## How many placed prism blocks are currently inside the camera's view.
## Shows the current prism score multiplier while any prism is on screen.
func _update_prism_hud() -> void:
	var count := _visible_prism_count()
	prism_label.visible = count > 0
	if count > 0:
		prism_label.text = "PRISM  x%d" % (1 + PRISM_MULT_STEP * count)
	lockdown_label.visible = lockdown_left > 0
	if lockdown_left > 0:
		lockdown_label.text = "LOCKDOWN  %d left" % lockdown_left
	height_label.visible = tower.size() > 1
	height_label.text = "HEIGHT  %d" % (tower.size() - 1)
	money_label.visible = state != State.OVER
	money_label.text = "$ %d" % money
	perfect_label.visible = perfect_mult > 1.0
	perfect_label.text = "PERFECT  x%s" % _fmt_points(perfect_mult)
	speed_label.visible = speed_blocks > 0
	speed_label.text = "SPEED  scores x%d" % int(ceilf(_slide_speed()))
	destiny_label.visible = destiny_left > 0
	destiny_label.text = "DESTINY  %d" % destiny_left
	var snails := _visible_count("snail")
	snail_label.visible = snails > 0
	snail_label.text = "COLD  +%s" % _fmt_points(snails * _snail_bonus())
	lives_label.visible = lives > 0
	lives_label.text = "LIVES  %d" % lives
	twin_label.visible = twin_stack > 0
	twin_label.text = "TWIN  next block x%d" % int(pow(TWIN_MULT, twin_stack))
	cursed_label.visible = cursed_placed > 0
	cursed_label.text = "CURSED  %d" % cursed_placed
	streak_label.visible = perfect_streak > 0
	if perfect_streak > 0:
		streak_label.text = "STREAK  %d" % perfect_streak
	pot_label.visible = jackpot_pot > 0.0
	if jackpot_pot > 0.0:
		pot_label.text = "JACKPOT POT  %s  x%d" % [str(jackpot_pot), 1 + jackpot_misses]
	var magnets := _visible_count("magnet")
	magnet_label.visible = magnets > 0
	if magnets > 0:
		magnet_label.text = "MAGNET  snap %.1f" % _magnet_snap_range()


## Snap range (world units) from all visible magnets; 0 when there are none.
func _magnet_snap_range() -> float:
	return MAGNET_SNAP_PER_BLOCK * _visible_count("magnet")


## The slide speed (units/sec) before black holes: the growth with height, cold blocks and
## speed blocks. Black holes only slow the block near them, so they are not included.
func _slide_speed() -> float:
	# The slows (cold, extra lives) and the speed boost multiply the growing speed BEFORE the ceiling,
	# so however many slows you took, the game still ends up reaching MAX_SPEED, just later.
	var grown := BASE_SPEED * pow(SPEED_GROWTH_FACTOR, maxi(blocks - removed_height, 0) / float(SPEED_GROWTH_BLOCKS))
	return minf(grown * _cold_speed_scale() * speed_boost * life_slow, MAX_SPEED)


## Score multiplier from blocks on screen: prisms (+1 each) and snails (+ the slowdown each).
func _mult_without_perfect() -> float:
	var m := 1.0 + PRISM_MULT_STEP * _visible_prism_count()
	var snails := _visible_count("snail")
	if snails > 0:
		m += snails * (_snail_bonus())
	if speed_blocks > 0:
		m *= ceilf(_slide_speed())  # Speed blocks: score x the current speed, rounded up.
	return m


## How much one visible snail adds: 1 / speed scale - 1 (0 when nothing slows the game).
func _snail_bonus() -> float:
	var slow := _cold_speed_scale()
	if moving:
		slow *= _blackhole_speed_scale(moving.position, _slide_speed() * (slide_range / SLIDE_REFERENCE_RANGE))
	return 1.0 / maxf(slow, 0.01) - 1.0


## How many special (or, with false, normal) blocks of the tower are on screen.
func _visible_special_blocks(special: bool) -> int:
	var count := 0
	for entry in tower:
		if bool(entry.get("special", false)) == special:
			var node = entry.get("node")
			if is_instance_valid(node) and camera.is_position_in_frustum(node.global_position):
				count += 1
	return count


func _is_cursed_type(type: int) -> bool:
	for outcome in BAD_OUTCOMES:
		if int(outcome["type"]) == type:
			return true
	return false


## Destiny: a good special block from the bag, or -1 if the bag has none.
func _draw_good_special() -> int:
	# Destiny draws on its own, independent of the bag: a random good special block among all
	# you own, with replacement. The bag is not touched. Returns -1 if you own none.
	var total := 0
	for t in bag_template:
		if t != BlockType.NORMAL and not _is_cursed_type(t):
			total += int(bag_template[t])
	if total <= 0:
		return -1
	var roll := randi_range(1, total)
	for t in bag_template:
		if t == BlockType.NORMAL or _is_cursed_type(t):
			continue
		roll -= int(bag_template[t])
		if roll <= 0:
			return t
	return -1


## Reaper effect: destroys one random block from the bag for good and doubles the score.
func _reap() -> void:
	var total := 0
	for t in bag_template:
		total += int(bag_template[t])
	if total <= 1:
		_show_toast("NOTHING TO REAP")
		return
	var roll := randi_range(1, total)
	var type: int = BlockType.NORMAL
	for t in bag_template:
		roll -= int(bag_template[t])
		if roll <= 0:
			type = t
			break
	bag_template[type] = _bag_count(type) - 1
	if bag_template[type] <= 0:
		bag_template.erase(type)
	var at := bag.find(type)
	if at >= 0:
		bag.remove_at(at)
	var info := _bag_row_info(type)
	if _is_cursed_type(type):
		cursed_taken[info[0]] = maxi(int(cursed_taken.get(info[0], 0)) - 1, 0)
	elif type != BlockType.NORMAL:
		var id: String = BlockType.keys()[type].to_lower()
		upgrade_levels[id] = maxi(int(upgrade_levels.get(id, 0)) - 1, 0)
	base_points *= REAPER_BASE_MULT  # Forever.
	_show_toast("REAPED  %s    BASE SCORE x%d  (now %d)" % [info[0], REAPER_BASE_MULT, base_points])


func _visible_prism_count() -> int:
	return _visible_count("prism")


## How many placed blocks flagged with `key` are inside the camera's view.
## What a perfect placement multiplies points by: the base (raised by precision blocks) plus
## CRIT_BONUS for every visible crit block.
func _perfect_place_total() -> float:
	return perfect_place_mult + CRIT_BONUS * _visible_count("crit")


func _visible_count(key: String) -> int:
	var count := 0
	for entry in tower:
		if entry.get(key, false):
			var node = entry.get("node")
			if is_instance_valid(node) and camera.is_position_in_frustum(node.global_position):
				count += 1 + int(entry.get(key + "_extra", 0))  # Prisms/magnets boosted by lightning count extra.
	return count


## Speed multiplier from all cold blocks placed this run (1.0 = no slowdown).
## Whether the placed black hole block at `hole` is currently on screen.
func _black_hole_visible(hole: Vector3) -> bool:
	for entry in tower:
		if int(entry.get("type", BlockType.NORMAL)) != BlockType.BLACKHOLE:
			continue
		if not (entry["pos"] as Vector3).is_equal_approx(hole):
			continue
		var node = entry.get("node")
		if is_instance_valid(node) and camera.is_position_in_frustum(node.global_position):
			return true
	return false


## The factor black holes apply to the sliding speed `speed` (1.0 when none is visible). Each visible
## hole slows by BLACKHOLE_SLOW when the sliding block is over the center of the top block, less
## further away, and never below BLACKHOLE_MIN_SPEED.
func _blackhole_speed_scale(pos: Vector3, speed: float) -> float:
	var visible_holes := 0
	for hole in blackholes:
		if _black_hole_visible(hole):
			visible_holes += 1  # An aura: it only works while its block is visible.
	if visible_holes == 0 or speed <= BLACKHOLE_MIN_SPEED:
		return 1.0
	var top_pos: Vector3 = tower.back()["pos"]
	var d := absf(pos[_vi()] - top_pos[_vi()])
	var pull := exp(-pow(d / (BLACKHOLE_RADIUS * z_stretch), 2.0))  # 1 over the center, fading with distance
	var slowed := maxf(speed - BLACKHOLE_SLOW * pull * visible_holes, BLACKHOLE_MIN_SPEED)
	return slowed / speed


func _cold_speed_scale() -> float:
	return maxf(pow(COLD_SLOW_FACTOR, cold_count), COLD_MIN_SPEED_SCALE)


func _add_tower_block(pos: Vector3, size: Vector2, index: int, color: Color = Color.TRANSPARENT) -> MeshInstance3D:
	if color == Color.TRANSPARENT:
		color = _block_color(index)
	var mi := _make_block(pos, size, color)
	tower_root.add_child(mi)
	tower.append({ "pos": pos, "size": size, "node": mi })
	return mi


func _make_debris(pos: Vector3, size: Vector2, color: Color) -> void:
	var mi := _make_block(pos, size, color, false)
	tower_root.add_child(mi)
	debris.append({ "node": mi, "vel": 0.0 })


func _update_debris(delta: float) -> void:
	for i in range(debris.size() - 1, -1, -1):
		var d: Dictionary = debris[i]
		var node: MeshInstance3D = d["node"]
		d["vel"] = (d["vel"] as float) + 25.0 * delta
		node.position.y -= (d["vel"] as float) * delta
		node.rotate_x(delta * 0.8)
		if node.position.y < _camera_focus_y() - 25.0:
			node.queue_free()
			debris.remove_at(i)


# ------------------------------------------------------- camera & colour ----

func _camera_focus_y() -> float:
	return (tower.size() - 1) * BLOCK_HEIGHT


func _camera_target(y_offset: float) -> Vector3:
	# Look exactly at the center of the last block of the stack.
	var top_pos: Vector3 = tower.back()["pos"]
	return Vector3(top_pos.x, top_pos.y + y_offset, top_pos.z)


## Builds the perfect-placement effect objects once. They are reused for every perfect
## block (creating new nodes, meshes and materials each time made the game stutter).
func _setup_vfx() -> void:
	vfx_plate_mat = StandardMaterial3D.new()
	vfx_plate_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	vfx_plate_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var plate_mesh := BoxMesh.new()
	plate_mesh.size = Vector3(1.0, 0.02, 1.0)  # Unit size; scaled to the block when used.
	plate_mesh.material = vfx_plate_mat
	vfx_plate = MeshInstance3D.new()
	vfx_plate.mesh = plate_mesh
	vfx_plate.visible = false
	add_child(vfx_plate)

	vfx_sparks = CPUParticles3D.new()
	vfx_sparks.one_shot = true
	vfx_sparks.emitting = false
	vfx_sparks.amount = 10
	vfx_sparks.lifetime = 0.45
	vfx_sparks.explosiveness = 1.0
	vfx_sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	vfx_sparks.direction = Vector3.UP
	vfx_sparks.spread = 50.0
	vfx_sparks.gravity = Vector3(0, -7, 0)
	vfx_sparks.initial_velocity_min = 1.5
	vfx_sparks.initial_velocity_max = 3.0
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 1))
	fade.set_color(1, Color(1, 1, 1, 0))
	vfx_sparks.color_ramp = fade
	var spark := SphereMesh.new()
	spark.radius = 0.06
	spark.height = 0.12
	spark.radial_segments = 4
	spark.rings = 2
	var spark_mat := StandardMaterial3D.new()
	spark_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	spark_mat.vertex_color_use_as_albedo = true
	spark_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	spark.material = spark_mat
	vfx_sparks.mesh = spark
	add_child(vfx_sparks)


## Perfect-placement effect: a soft plate flashes out from the block's top face and a
## small burst of sparkles pops up. `intensity` scales the brightness (the warm-up
## in _ready uses a tiny value so nothing visible shows).
func _perfect_vfx(pos: Vector3, size: Vector2, color: Color, intensity := 1.0) -> void:
	var top := Vector3(pos.x, pos.y + BLOCK_HEIGHT / 2.0 + 0.02, pos.z)

	# Flash plate (the same node and material every time).
	if vfx_tween:
		vfx_tween.kill()
	var tint := Color.WHITE.lerp(color, 0.25)
	tint.a = 0.5 * intensity
	vfx_plate_mat.albedo_color = tint
	vfx_plate.position = top
	vfx_plate.scale = Vector3(size.x, 1.0, size.y)
	vfx_plate.visible = true
	vfx_tween = create_tween().set_parallel(true)
	vfx_tween.tween_property(vfx_plate, "scale", Vector3(size.x * 1.35, 1.0, size.y * 1.35), 0.3) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	vfx_tween.tween_property(vfx_plate_mat, "albedo_color:a", 0.0, 0.3)
	vfx_tween.finished.connect(func() -> void: vfx_plate.visible = false)

	# Sparkles (restarted rather than recreated).
	vfx_sparks.position = top
	vfx_sparks.emission_box_extents = Vector3(size.x / 2.0, 0.02, size.y / 2.0)
	var spark_color := Color.WHITE.lerp(color, 0.3)
	spark_color.a = intensity
	vfx_sparks.color = spark_color
	vfx_sparks.restart()


## Zoom block effect: grows every block in the tower (and its place in the tower) in x and z,
## not in height, and updates the stored sizes and positions so later blocks and the overlap
## math match.
## Using an extra life: the top block of the tower gets, per axis, the bigger of its current size
## and LIFE_MIN_SIZE_FRACTION of the first block's size.
func _life_resize_top() -> void:
	var top: Dictionary = tower.back()
	var size: Vector2 = top["size"]
	var floor_size: Vector2 = (tower[0]["size"] as Vector2) * LIFE_MIN_SIZE_FRACTION
	var new_size := Vector2(maxf(size.x, floor_size.x), maxf(size.y, floor_size.y))
	if new_size.is_equal_approx(size):
		return
	_resize_top_block(new_size)


## The factor a zoom block applies to the current tower so that its total size grows by
## ZOOM_STRETCH_STEP of the initial size (z_stretch is the total so far: 1.0, 1.15, 1.3...).
func _zoom_factor() -> float:
	return (z_stretch + ZOOM_STRETCH_STEP) / z_stretch


func _stretch_tower(forced_factor := 0.0) -> void:
	# Zoom blocks have no limit: every one adds ZOOM_STRETCH_STEP of the initial size.
	var factor := forced_factor if forced_factor > 0.0 else _zoom_factor()
	if factor <= 1.0001:
		return  # Already at the cap.
	z_stretch *= factor
	for entry in tower:
		var size: Vector2 = entry["size"]
		size *= factor
		entry["size"] = size
		var pos: Vector3 = entry["pos"]
		pos.x *= factor
		pos.z *= factor
		entry["pos"] = pos
		var node = entry.get("node")
		if is_instance_valid(node):
			var tw: Tween = node.create_tween().set_parallel(true).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			var target_scale: Vector3 = node.scale
			target_scale.x *= factor
			target_scale.z *= factor
			tw.tween_property(node, "scale", target_scale, ZOOM_STRETCH_TIME)
			tw.tween_property(node, "position", pos, ZOOM_STRETCH_TIME)
	for i in blackholes.size():
		blackholes[i] = Vector3(blackholes[i].x * factor, blackholes[i].y, blackholes[i].z * factor)


func _update_camera(delta: float) -> void:
	# Fit both a minimum width and height, whatever the window shape (portrait phone or landscape browser).
	var vp := get_viewport().get_visible_rect().size
	var aspect := vp.x / maxf(vp.y, 1.0)
	var base_size := maxf(VIEW_HEIGHT, VIEW_WIDTH / aspect)
	var target := _camera_target(0.0)
	var zoom_goal := 1.0  # Zoom blocks stretch the tower instead, so the view only changes at game over.
	if state == State.OVER and over_time >= 0.0:
		# Glide from the top block down to the foundation, easing in and out.
		over_time += delta
		var k := clampf(over_time / over_duration, 0.0, 1.0)
		k = k * k * (3.0 - 2.0 * k)
		if over_manual:
			target.y = over_cam_y  # The player is sliding the view.
		else:
			target.y = lerpf(over_from_y, float(tower[0]["pos"].y), k)
			over_cam_y = target.y
		zoom_goal = GAME_OVER_ZOOM
	view_scale = lerpf(view_scale, zoom_goal, clampf(delta * 2.0, 0.0, 1.0))
	camera.size = base_size * view_scale
	var desired := target + Vector3(10, 10, 10)
	camera.position = camera.position.lerp(desired, clampf(delta * 4.0, 0.0, 1.0))
	if shake > 0.0:
		camera.position += Vector3(fx_rng.randf_range(-1, 1), fx_rng.randf_range(-1, 1), fx_rng.randf_range(-1, 1)) * shake
		shake = maxf(shake - delta * 0.8, 0.0)
	camera.rotation_degrees = Vector3(-35.264, 45, 0)  # True isometric angle.


func _block_color(index: int) -> Color:
	# Slowly rotate hue as the tower grows.
	return Color.from_hsv(fmod(0.45 + index * 0.025, 1.0), 0.45, 0.9)


func _set_background(index: int) -> void:
	var h := fmod(0.45 + index * 0.025 + 0.05, 1.0)
	env.background_color = Color.from_hsv(h, 0.35, 0.55)


# ----------------------------------------------------------------- save ----

func _load_best() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) == OK:
		best = float(cfg.get_value("game", "best", 0.0))
		stat_best_blocks = int(cfg.get_value("stats", "blocks", 0))
		stat_best_streak = int(cfg.get_value("stats", "streak", 0))
		stat_best_block = float(cfg.get_value("stats", "block_points", 0.0))
		stat_runs = int(cfg.get_value("stats", "runs", 0))
		sound_on = bool(cfg.get_value("settings", "sound", true))
		for key in cfg.get_value("codex", "discovered", []):
			discovered[str(key)] = true
		if discovered.has("midas") and not discovered.has("twin"):
			# Before, the Midas block was today's Twin block (the new Midas is a cursed block).
			discovered.erase("midas")
			discovered["twin"] = true


func _save_best() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("game", "best", best)
	cfg.set_value("stats", "blocks", stat_best_blocks)
	cfg.set_value("stats", "streak", stat_best_streak)
	cfg.set_value("stats", "block_points", stat_best_block)
	cfg.set_value("stats", "runs", stat_runs)
	cfg.set_value("settings", "sound", sound_on)
	cfg.set_value("codex", "discovered", discovered.keys())
	cfg.save(SAVE_PATH)
