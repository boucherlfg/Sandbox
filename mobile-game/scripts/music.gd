extends Node
## Background music, synthesized in code (no audio files): a calm, slightly dreamy chiptune loop in
## four layers that play in sync and fade in as the game gets going (pad, bass, arpeggio, melody).
## The loop is rendered a little each frame at startup so nothing stutters; the music starts when
## it is ready.

const RATE := 11025
const BPM := 84.0
const BARS := 4
const LAYERS := 4
const MASTER_DB := -13.0
# Chords of the loop (Am, F, C, G): bass note and three tones.
const ROOTS := [110.0, 87.31, 130.81, 98.0]
const TONES := [
	[220.0, 261.63, 329.63],
	[174.61, 220.0, 261.63],
	[261.63, 329.63, 392.0],
	[196.0, 246.94, 293.66],
]
const ARP := [0, 1, 2, 1, 0, 1, 2, 1]
# Melody notes per bar: [start beat, frequency].
const MELODY := [
	[[0.0, 659.25], [2.5, 523.25]],
	[[0.5, 880.0], [2.0, 783.99]],
	[[0.0, 659.25], [1.5, 783.99], [2.5, 1046.5]],
	[[0.0, 587.33], [1.5, 493.88], [2.5, 392.0]],
]

var enabled := true
var level := 0.0  # How busy the music is: 0 only pad and a soft bass, up to 3 all layers.
var _players: Array[AudioStreamPlayer] = []
var _gain: Array[float] = [0.0, 0.0, 0.0, 0.0]
var _started := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS  # The music keeps playing in menus and when paused.
	for i in LAYERS:
		var p := AudioStreamPlayer.new()
		p.volume_db = -80.0
		add_child(p)
		_players.append(p)
	_build()


## Renders the four layers one after the other (a little each frame), then starts them together.
func _build() -> void:
	for layer in LAYERS:
		_players[layer].stream = await _render(layer)
	for p in _players:
		p.play()
	_started = true


func _process(delta: float) -> void:
	if not _started:
		return
	var targets := [0.9, clampf(0.4 + level, 0.0, 1.0), clampf(level - 0.8, 0.0, 1.0), clampf(level - 1.8, 0.0, 1.0)]
	for i in LAYERS:
		var target: float = targets[i] if enabled else 0.0
		_gain[i] = move_toward(_gain[i], target, delta * 0.5)  # About two seconds to fade a layer.
		_players[i].volume_db = MASTER_DB + linear_to_db(maxf(_gain[i], 0.0001))


func _render(layer: int) -> AudioStreamWAV:
	var beat := 60.0 / BPM
	var bar_len := beat * 4.0
	var n := int(bar_len * BARS * RATE)
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		var t := float(i) / float(RATE)
		var bar := int(t / bar_len) % BARS
		var tb := fmod(t, bar_len)  # Time inside the bar.
		var s := 0.0
		match layer:
			0:
				s = _pad(bar, tb, t, bar_len)
			1:
				s = _bass(bar, tb, t, beat)
			2:
				s = _arp(bar, tb, t, beat)
			3:
				s = _melody(bar, tb, t, beat)
		data.encode_s16(i * 2, int(clampf(s, -1.0, 1.0) * 32767.0))
		if i % 3000 == 0:
			await get_tree().process_frame
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	w.data = data
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_begin = 0
	w.loop_end = n
	return w


func _pad(bar: int, tb: float, t: float, bar_len: float) -> float:
	var env := sqrt(sin(PI * clampf(tb / bar_len, 0.0, 1.0)))  # A slow swell through each bar.
	var s := 0.0
	for f in TONES[bar]:
		s += sin(TAU * f * t) + 0.25 * sin(TAU * f * 2.0 * t)
	return s * env * 0.1


func _bass(bar: int, tb: float, t: float, beat: float) -> float:
	var bt := fmod(tb, beat * 2.0)  # A note on beats 1 and 3.
	var env := exp(-bt * 3.0) * minf(bt / 0.01, 1.0)
	var f: float = ROOTS[bar]
	return (sin(TAU * f * t) * 0.45 + sin(TAU * f * 2.0 * t) * 0.1) * env


func _arp(bar: int, tb: float, t: float, beat: float) -> float:
	var step := beat / 2.0  # Eighth notes.
	var k := int(tb / step)
	var at := tb - float(k) * step
	var f: float = TONES[bar][ARP[k % ARP.size()]] * 2.0
	var env := exp(-at * 7.0) * minf(at / 0.005, 1.0)
	var tri := 4.0 * absf(fmod(f * t, 1.0) - 0.5) - 1.0
	return tri * env * 0.16


func _melody(bar: int, tb: float, t: float, beat: float) -> float:
	var s := 0.0
	for note in MELODY[bar]:
		var dt: float = tb - float(note[0]) * beat
		if dt < 0.0 or dt > 1.8:
			continue
		var f: float = note[1]
		var env := exp(-dt * 3.0) * minf(dt / 0.01, 1.0)
		s += (sin(TAU * f * t) + 0.25 * sin(TAU * f * 2.0 * t)) * env * 0.17
	return s
