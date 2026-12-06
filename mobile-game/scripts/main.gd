extends Node3D
## Stack: tap to drop the sliding block onto the tower. Overhang is sliced off;
## miss completely and the game ends. Everything is built in code so the scene
## file stays trivial.

const BLOCK_HEIGHT := 0.5
const START_SIZE := Vector2(3.0, 3.0)
const SLIDE_RANGE := 4.5
const PERFECT_TOLERANCE := 0.12
const BASE_SPEED := 4.0
const MAX_SPEED := 9.0
const VIEW_HEIGHT := 12.0  # World units visible vertically (minimum).
const VIEW_WIDTH := 9.0   # World units visible horizontally (minimum).
# Immortal blocks: golden, full-size, and easy to land. Gained through upgrades.
const IMMORTAL_COLOR := Color(1.0, 0.82, 0.25)

# Magnet blocks: pink. Once the Magnet upgrade is taken, each new block has a
# MAGNET_CHANCE of being one. If a magnet block is dropped within the snap range
# of the middle, it snaps there and counts as a perfect placement. The range
# grows with each upgrade level (index 0 = not taken).
const MAGNET_COLOR := Color(0.95, 0.45, 0.8)
const MAGNET_CHANCE := 0.2
const MAGNET_RANGES := [0.0, 0.3, 0.5, 0.8]  # World units; block width is 3.

# An upgrade choice is offered every UPGRADE_FIRST_GAP blocks, and each following
# gap is UPGRADE_GAP_GROWTH blocks longer. Add new upgrades to this table
# (and handle them where they take effect).
const UPGRADE_FIRST_GAP := 10
const UPGRADE_GAP_GROWTH := 2
const CHOICES_PER_OFFER := 3
# Points for a perfect block, indexed by Perfect Bonus level (0 = not taken): 1x, 2x, 3x, 5x.
const PERFECT_MULTIPLIERS := [1, 2, 3, 5]
const UPGRADES := {
	"immortal": {
		"name": "Immortal Block",
		"max_level": 3,
		"per_level": 0.05,  # +5% chance per level
	},
	"magnet": {
		"name": "Magnet Block",
		"max_level": 3,  # See MAGNET_RANGES.
	},
	"perfect": {
		"name": "Perfect Bonus",
		"max_level": 3,  # See PERFECT_MULTIPLIERS: double, triple, quintuple.
	},
}
const SAVE_PATH := "user://save.cfg"

enum State { READY, PLAYING, UPGRADE, OVER }

var state: State = State.READY
var score := 0   # Points shown to the player (and saved as the best).
var blocks := 0  # Blocks placed; drives speed, colors and when upgrades are offered.
var best := 0

# Tower bookkeeping: each entry is { "pos": Vector3 (center), "size": Vector2 (x, z) }.
var tower: Array[Dictionary] = []
var moving: MeshInstance3D
var moving_axis := 0          # 0 = slides along X, 1 = slides along Z
var moving_dir := 1.0
var moving_size := START_SIZE
var debris: Array[Dictionary] = []
var moving_immortal := false
var moving_magnet := false
var upgrade_levels: Dictionary = {}  # upgrade id -> times taken
var upgrade_gap := UPGRADE_FIRST_GAP
var next_upgrade := UPGRADE_FIRST_GAP  # Score at which the next choice is offered.
var upgrade_root: Control
var upgrade_box: VBoxContainer

var camera: Camera3D
var env: Environment
var tower_root: Node3D
var score_label: Label
var hint_label: Label
var best_label: Label


func _ready() -> void:
	_load_best()
	_build_world()
	_build_ui()
	_reset()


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
	upgrade_box.custom_minimum_size = Vector2(560, 0)
	upgrade_box.add_theme_constant_override("separation", 24)
	center.add_child(upgrade_box)


# ---------------------------------------------------------------- state ----

func _reset() -> void:
	for c in tower_root.get_children():
		c.queue_free()
	tower.clear()
	debris.clear()
	score = 0
	blocks = 0
	moving = null
	moving_axis = 0
	upgrade_levels.clear()
	upgrade_gap = UPGRADE_FIRST_GAP
	next_upgrade = UPGRADE_FIRST_GAP
	upgrade_root.visible = false
	state = State.READY

	# Foundation block.
	_add_tower_block(Vector3(0, 0, 0), START_SIZE, 0)
	_set_background(0)
	_spawn_moving()
	_update_ui()
	camera.look_at_from_position(_camera_target(0.0) + Vector3(10, 10, 10), _camera_target(0.0))


func _start() -> void:
	state = State.PLAYING
	_update_ui()


func _game_over() -> void:
	state = State.OVER
	# The block you missed with just falls away.
	if moving:
		_make_debris(moving.global_position, moving_size, moving.get_meta("color"))
		moving.queue_free()
		moving = null
	if score > best:
		best = score
		_save_best()
	_update_ui()


func _update_ui() -> void:
	score_label.text = str(score)
	best_label.text = "BEST  %d" % best
	match state:
		State.READY:
			hint_label.text = "TAP TO START"
		State.PLAYING:
			hint_label.text = ""
		State.OVER:
			hint_label.text = "GAME OVER\nTap to retry"


# ---------------------------------------------------------------- input ----

func _unhandled_input(event: InputEvent) -> void:
	var pressed := false
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		pressed = true  # Touch is emulated as mouse (see project.godot).
	elif event is InputEventKey and event.pressed and not event.echo \
			and (event.keycode == KEY_SPACE or event.keycode == KEY_ENTER):
		pressed = true
	if not pressed:
		return

	match state:
		State.READY:
			_start()
		State.PLAYING:
			_place()
		State.UPGRADE:
			pass  # Handled by the overlay's buttons.
		State.OVER:
			_reset()


# ------------------------------------------------------------- gameplay ----

func _process(delta: float) -> void:
	if state == State.PLAYING and moving:
		var speed := minf(BASE_SPEED + blocks * 0.1, MAX_SPEED)
		var p := moving.position
		var top_pos: Vector3 = tower.back()["pos"]
		var center_axis: float = top_pos[_vi()]
		var v: float = p[_vi()] + moving_dir * speed * delta
		if v > center_axis + SLIDE_RANGE:
			v = center_axis + SLIDE_RANGE
			moving_dir = -1.0
		elif v < center_axis - SLIDE_RANGE:
			v = center_axis - SLIDE_RANGE
			moving_dir = 1.0
		p[_vi()] = v
		moving.position = p

	_update_debris(delta)
	_update_camera(delta)


## Index into a Vector3 for the current sliding axis (0 = x, 2 = z).
func _vi() -> int:
	return 0 if moving_axis == 0 else 2


func _spawn_moving() -> void:
	var top: Dictionary = tower.back()
	var top_pos: Vector3 = top["pos"]
	_roll_block_type()
	moving_size = START_SIZE if moving_immortal else top["size"]
	moving_dir = 1.0
	var pos := Vector3(top_pos.x, top_pos.y + BLOCK_HEIGHT, top_pos.z)
	pos[_vi()] -= SLIDE_RANGE
	var block_color := _block_color(tower.size())
	if moving_immortal:
		block_color = IMMORTAL_COLOR
	elif moving_magnet:
		block_color = MAGNET_COLOR
	moving = _make_block(pos, moving_size, block_color)
	tower_root.add_child(moving)


func _place() -> void:
	var top: Dictionary = tower.back()
	var top_pos: Vector3 = top["pos"]
	var top_size: Vector2 = top["size"]
	var vi := _vi()
	var delta: float = moving.position[vi] - top_pos[vi]
	var top_len: float = top_size[moving_axis]
	var overlap := top_len - absf(delta)

	if moving_immortal:
		# Immortal block: lands wherever you drop it, as long as it touches the
		# tower. It isn't sliced or re-centered; it stays exactly where it stopped.
		# The next block slides centered on it, since it is now the top of the tower.
		if absf(delta) >= (top_len + moving_size[moving_axis]) / 2.0:
			_game_over()
			return
		var sp_pos := moving.position
		moving.queue_free()
		moving = null
		blocks += 1
		score += 1
		_add_tower_block(sp_pos, START_SIZE, blocks, IMMORTAL_COLOR)
		_set_background(blocks)
		moving_axis = 1 - moving_axis
		_after_place()
		return

	if overlap <= 0.0:
		_game_over()
		return

	var new_pos := moving.position
	var new_size := moving_size
	var color: Color = moving.get_meta("color")
	moving.queue_free()
	moving = null

	var points := 1
	var snap_range := PERFECT_TOLERANCE
	if moving_magnet:
		snap_range = maxf(snap_range, MAGNET_RANGES[_magnet_level()])
	if absf(delta) <= snap_range:
		# Perfect: snap onto the tower, keep full size, and score the
		# Perfect Bonus multiplier (1x without the upgrade).
		new_pos[vi] = top_pos[vi]
		points = PERFECT_MULTIPLIERS[int(upgrade_levels.get("perfect", 0))]
	else:
		# Slice: keep the overlapping part, drop the overhang.
		new_size[moving_axis] = overlap
		new_pos[vi] = top_pos[vi] + delta / 2.0
		var cut_size := moving_size
		cut_size[moving_axis] = absf(delta)
		var cut_pos := new_pos
		var sign_d := signf(delta)
		cut_pos[vi] = top_pos[vi] + sign_d * (top_len / 2.0 + absf(delta) / 2.0)
		_make_debris(cut_pos, cut_size, color)

	# Keep the other axis aligned with the tower so it never drifts.
	if moving_axis == 0:
		new_pos.z = top_pos.z
	else:
		new_pos.x = top_pos.x

	blocks += 1
	score += points
	_add_tower_block(new_pos, new_size, blocks, color)
	_set_background(blocks)
	moving_axis = 1 - moving_axis
	_after_place()


# ------------------------------------------------------------- upgrades ----

## Picks this block's type with a single roll, so the types are mutually
## exclusive and each keeps exactly its own chance (no type has priority).
## If the chances ever add up to more than 100%, they are scaled down evenly.
func _roll_block_type() -> void:
	var p_immortal := _immortal_chance()
	var p_magnet := MAGNET_CHANCE if _magnet_level() > 0 else 0.0
	var total := p_immortal + p_magnet
	if total > 1.0:
		p_immortal /= total
		p_magnet /= total
	var r := randf()
	moving_immortal = r < p_immortal
	moving_magnet = not moving_immortal and r < p_immortal + p_magnet


func _magnet_level() -> int:
	return int(upgrade_levels.get("magnet", 0))


func _immortal_chance() -> float:
	var def: Dictionary = UPGRADES["immortal"]
	return int(upgrade_levels.get("immortal", 0)) * float(def["per_level"])


## Called after every placed block: offer an upgrade choice when one is due,
## otherwise just send in the next block.
func _after_place() -> void:
	if blocks >= next_upgrade:
		upgrade_gap += UPGRADE_GAP_GROWTH
		next_upgrade = blocks + upgrade_gap
		if _offer_upgrades():
			return
	_spawn_moving()
	_update_ui()


## Shows up to CHOICES_PER_OFFER random upgrades that aren't maxed out, plus Skip.
## Returns false (and shows nothing) if every upgrade is maxed.
func _offer_upgrades() -> bool:
	var available: Array = []
	for id in UPGRADES:
		if int(upgrade_levels.get(id, 0)) < int(UPGRADES[id]["max_level"]):
			available.append(id)
	if available.is_empty():
		return false
	available.shuffle()
	available = available.slice(0, CHOICES_PER_OFFER)

	for c in upgrade_box.get_children():
		c.queue_free()
	var title := Label.new()
	title.text = "CHOOSE AN UPGRADE"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 44)
	upgrade_box.add_child(title)
	for id in available:
		var b := Button.new()
		b.text = _upgrade_text(id)
		b.custom_minimum_size = Vector2(560, 150)
		b.add_theme_font_size_override("font_size", 30)
		b.pressed.connect(_on_upgrade_chosen.bind(id))
		upgrade_box.add_child(b)
	var skip := Button.new()
	skip.text = "Skip"
	skip.custom_minimum_size = Vector2(560, 90)
	skip.add_theme_font_size_override("font_size", 30)
	skip.pressed.connect(_on_upgrade_chosen.bind(""))
	upgrade_box.add_child(skip)

	state = State.UPGRADE
	hint_label.text = ""
	upgrade_root.visible = true
	return true


func _upgrade_text(id: String) -> String:
	var def: Dictionary = UPGRADES[id]
	var level := int(upgrade_levels.get(id, 0))
	var header := "%s  (%d/%d)" % [def["name"], level + 1, def["max_level"]]
	match id:
		"immortal":
			var per := int(round(float(def["per_level"]) * 100.0))
			return "%s\n+%d%% chance of immortal blocks\n(now %d%% -> %d%%)" % [
				header, per, level * per, (level + 1) * per]
		"magnet":
			return "%s\nMagnet blocks snap to the middle\n(snap range %.1f -> %.1f)" % [
				header, MAGNET_RANGES[level], MAGNET_RANGES[level + 1]]
		"perfect":
			return "%s\nPerfect blocks give %dx points\n(now %dx -> %dx)" % [
				header, PERFECT_MULTIPLIERS[level + 1], PERFECT_MULTIPLIERS[level], PERFECT_MULTIPLIERS[level + 1]]
	return header


## id == "" means the player skipped.
func _on_upgrade_chosen(id: String) -> void:
	if id != "":
		upgrade_levels[id] = int(upgrade_levels.get(id, 0)) + 1
	upgrade_root.visible = false
	state = State.PLAYING
	_spawn_moving()
	_update_ui()


# --------------------------------------------------------------- blocks ----

func _make_block(pos: Vector3, size: Vector2, color: Color) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = Vector3(size.x, BLOCK_HEIGHT, size.y)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.9
	if color == IMMORTAL_COLOR or color == MAGNET_COLOR:
		mat.emission_enabled = true
		mat.emission = color
		mat.emission_energy_multiplier = 0.4
	mesh.material = mat
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	mi.set_meta("color", color)
	return mi


func _add_tower_block(pos: Vector3, size: Vector2, index: int, color: Color = Color.TRANSPARENT) -> void:
	if color == Color.TRANSPARENT:
		color = _block_color(index)
	var mi := _make_block(pos, size, color)
	tower_root.add_child(mi)
	tower.append({ "pos": pos, "size": size })


func _make_debris(pos: Vector3, size: Vector2, color: Color) -> void:
	var mi := _make_block(pos, size, color)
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


func _update_camera(delta: float) -> void:
	# Fit both a minimum width and height, whatever the window shape (portrait phone or landscape browser).
	var vp := get_viewport().get_visible_rect().size
	var aspect := vp.x / maxf(vp.y, 1.0)
	camera.size = maxf(VIEW_HEIGHT, VIEW_WIDTH / aspect)
	var target := _camera_target(0.0)
	var desired := target + Vector3(10, 10, 10)
	camera.position = camera.position.lerp(desired, clampf(delta * 4.0, 0.0, 1.0))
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
		best = cfg.get_value("game", "best", 0)


func _save_best() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("game", "best", best)
	cfg.save(SAVE_PATH)
