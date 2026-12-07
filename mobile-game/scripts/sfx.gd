extends Node
## Sound effects, synthesized in code (no audio files): short tones and noise bursts turned into
## AudioStreamWAV at startup, played through a small pool of players.

const RATE := 22050
# A pentatonic scale for the perfect-placement chime: it climbs with your perfect streak.
const CHIME_NOTES := [523.25, 587.33, 659.25, 783.99, 880.0, 1046.5, 1174.66, 1318.51]

# Its own random numbers: the game's seeded runs must not be disturbed by sound.
var _rng := RandomNumberGenerator.new()

var enabled := true
var _streams: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _next := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS  # Sounds keep playing while the game is paused (menus).
	for i in 8:
		var p := AudioStreamPlayer.new()
		p.volume_db = -6.0
		add_child(p)
		_players.append(p)
	_streams["place"] = _wav([[170.0, 70.0, 0.13]], 0, 0.9)
	_streams["cut"] = _wav([[130.0, 55.0, 0.16]], 0, 0.9, 0.5)
	_streams["over"] = _wav([[392.0, 392.0, 0.2], [330.0, 330.0, 0.2], [262.0, 262.0, 0.2], [196.0, 160.0, 0.5]], 3, 0.8)
	_streams["offer"] = _wav([[523.0, 523.0, 0.09], [659.0, 659.0, 0.09], [784.0, 784.0, 0.16]], 0, 0.6)
	_streams["pick"] = _wav([[784.0, 784.0, 0.07], [1046.0, 1046.0, 0.16]], 0, 0.6)
	_streams["wish"] = _wav([[880.0, 880.0, 0.07], [1175.0, 1175.0, 0.07], [1568.0, 1568.0, 0.2]], 0, 0.55)
	_streams["life"] = _wav([[523.0, 523.0, 0.1], [784.0, 784.0, 0.1], [1046.0, 1046.0, 0.25]], 3, 0.7)
	_streams["tick"] = _wav([[900.0, 900.0, 0.035]], 1, 0.3)
	_streams["click"] = _wav([[620.0, 420.0, 0.06]], 0, 0.6)
	_streams["zap"] = _wav([[1800.0, 200.0, 0.16]], 1, 0.35, 0.4)
	_streams["boom"] = _wav([[90.0, 30.0, 0.45]], 0, 1.0, 0.9)
	_streams["lucky"] = _wav([[784.0, 784.0, 0.06], [988.0, 988.0, 0.06], [1175.0, 1175.0, 0.06], [1568.0, 1568.0, 0.22]], 0, 0.55)
	_streams["gain"] = _wav([[1046.0, 1568.0, 0.1]], 0, 0.45)
	_streams["hit"] = _wav([[220.0, 110.0, 0.09]], 1, 0.4)
	for i in CHIME_NOTES.size():
		var f: float = CHIME_NOTES[i]
		_streams["perfect%d" % i] = _wav([[f, f, 0.22]], 3, 0.7)


func play(sound: String) -> void:
	if not enabled or not _streams.has(sound):
		return
	var p := _players[_next]
	_next = (_next + 1) % _players.size()
	p.stream = _streams[sound]
	p.play()


## The chime of a perfect placement; it goes up the scale with the perfect streak.
func perfect(streak: int) -> void:
	play("perfect%d" % clampi(streak - 1, 0, CHIME_NOTES.size() - 1))


## Builds a sound from notes [[freq_start, freq_end, seconds], ...] played one after the other.
## wave: 0 sine, 1 square, 2 noise, 3 triangle. `noise` mixes in that much noise.
func _wav(notes: Array, wave: int, vol: float, noise := 0.0) -> AudioStreamWAV:
	var data := PackedByteArray()
	for note in notes:
		data.append_array(_note(float(note[0]), float(note[1]), float(note[2]), wave, vol, noise))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	w.data = data
	return w


func _note(f0: float, f1: float, dur: float, wave: int, vol: float, noise: float) -> PackedByteArray:
	var n := int(dur * RATE)
	var data := PackedByteArray()
	data.resize(n * 2)
	var phase := 0.0
	for i in n:
		var t := float(i) / float(n)
		phase += lerpf(f0, f1, t) / float(RATE)
		var s := 0.0
		match wave:
			0:
				s = sin(TAU * phase)
			1:
				s = 1.0 if fmod(phase, 1.0) < 0.5 else -1.0
				s *= 0.6
			2:
				s = _rng.randf() * 2.0 - 1.0
			3:
				s = 4.0 * absf(fmod(phase, 1.0) - 0.5) - 1.0
		if noise > 0.0:
			s = lerpf(s, _rng.randf() * 2.0 - 1.0, noise)
		var attack := minf(float(i) / (RATE * 0.004), 1.0)
		var env := attack * pow(1.0 - t, 1.6)
		data.encode_s16(i * 2, int(clampf(s * env * vol, -1.0, 1.0) * 32767.0))
	return data
