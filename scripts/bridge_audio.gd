extends Node

# Procedural Naval CIC Audio Synthesizer (zero external audio asset dependencies)
# Generates crisp 16-bit PCM AudioStreamWAV clips at startup for klaxons, chimes, comms, clicks & ambient reactor hum.

const SAMPLE_RATE: int = 22050

var _muted: bool = false
var _hum_player: AudioStreamPlayer
var _tension_player: AudioStreamPlayer
var _tension_level: float = 0.0
var _voice_player: AudioStreamPlayer
var _voice_queue: Array[String] = []
var _voice_cache: Dictionary = {}
var _current_voice_id: String = ""
var _sfx_players: Array[AudioStreamPlayer] = []
var _sfx_cursor: int = 0

var _wav_klaxon: AudioStreamWAV
var _wav_battle_stations: AudioStreamWAV
var _wav_option_ready: AudioStreamWAV
var _wav_comms_reply: AudioStreamWAV
var _wav_click: AudioStreamWAV
var _wav_hum: AudioStreamWAV
var _wav_tension: AudioStreamWAV
var _wav_hull_impact: AudioStreamWAV
var _wav_countdown_tick: AudioStreamWAV


func _ready() -> void:
	_wav_klaxon = _load_wav_file("res://assets/audio/klaxon_single.wav")
	if _wav_klaxon == null:
		_wav_klaxon = _synth_klaxon()
	_wav_battle_stations = _synth_battle_stations()
	_wav_option_ready = _synth_option_ready()
	_wav_comms_reply = _synth_comms_reply()
	_wav_click = _synth_click()
	_wav_hum = _synth_reactor_hum()
	_wav_tension = _synth_tension_ostinato()
	_wav_hull_impact = _synth_hull_impact()
	_wav_countdown_tick = _synth_countdown_tick()

	for _i in range(4):
		var p: AudioStreamPlayer = AudioStreamPlayer.new()
		p.volume_db = -8.0
		add_child(p)
		_sfx_players.append(p)

	_setup_cic_voice_bus()
	_voice_player = AudioStreamPlayer.new()
	_voice_player.bus = "CIC_VOX" if AudioServer.get_bus_index("CIC_VOX") >= 0 else "Master"
	_voice_player.volume_db = -2.5
	_voice_player.finished.connect(_on_voice_finished)
	add_child(_voice_player)

	_hum_player = AudioStreamPlayer.new()
	_hum_player.stream = _wav_hum
	_hum_player.volume_db = -26.0
	add_child(_hum_player)

	_tension_player = AudioStreamPlayer.new()
	_tension_player.stream = _wav_tension
	_tension_player.volume_db = -55.0
	add_child(_tension_player)

	if not _muted and not DisplayServer.get_name().to_lower().contains("headless"):
		_hum_player.play()
		_tension_player.play()


func is_muted() -> bool:
	return _muted


func set_muted(muted: bool) -> void:
	_muted = muted
	if _muted:
		_voice_queue.clear()
		_current_voice_id = ""
		if is_instance_valid(_voice_player):
			_voice_player.stop()
	if is_instance_valid(_hum_player):
		if _muted:
			_hum_player.stop()
		elif not _hum_player.playing and not DisplayServer.get_name().to_lower().contains("headless"):
			_hum_player.play()
	if is_instance_valid(_tension_player):
		if _muted:
			_tension_player.stop()
		elif not _tension_player.playing and not DisplayServer.get_name().to_lower().contains("headless"):
			_tension_player.play()


func set_tension_level(target: float, delta: float) -> void:
	_tension_level = lerpf(_tension_level, clampf(target, 0.0, 1.0), minf(1.0, delta * 2.5))
	if is_instance_valid(_tension_player):
		if _tension_level <= 0.01:
			_tension_player.volume_db = -55.0
		else:
			# Non-linear curve: Battle Stations (~0.52) sits cleanly around -16 dB; Inbound Missiles (~0.95) swells to -10 dB
			var shaped: float = pow(_tension_level, 0.42)
			_tension_player.volume_db = lerpf(-34.0, -9.5, shaped)
		_tension_player.pitch_scale = lerpf(0.95, 1.12, _tension_level)


func _setup_cic_voice_bus() -> void:
	if DisplayServer.get_name().to_lower().contains("headless"):
		return
	if AudioServer.get_bus_index("CIC_VOX") >= 0:
		return
	var idx: int = AudioServer.bus_count
	AudioServer.add_bus(idx)
	AudioServer.set_bus_name(idx, "CIC_VOX")
	AudioServer.set_bus_send(idx, "Master")
	# Crisp naval combat intercom radio bandpass (300 Hz - 3500 Hz) + subtle mic grit + punchy compressor
	var hp: AudioEffectHighPassFilter = AudioEffectHighPassFilter.new()
	hp.cutoff_hz = 300.0
	AudioServer.add_bus_effect(idx, hp)
	var lp: AudioEffectLowPassFilter = AudioEffectLowPassFilter.new()
	lp.cutoff_hz = 3500.0
	AudioServer.add_bus_effect(idx, lp)
	var grit: AudioEffectDistortion = AudioEffectDistortion.new()
	grit.mode = AudioEffectDistortion.MODE_OVERDRIVE
	grit.drive = 0.08
	grit.post_gain = 1.5
	AudioServer.add_bus_effect(idx, grit)
	var comp: AudioEffectCompressor = AudioEffectCompressor.new()
	comp.threshold = -16.0
	comp.ratio = 3.5
	AudioServer.add_bus_effect(idx, comp)


func play_voice(voice_id: String, urgent: bool = false) -> void:
	if _muted or voice_id.is_empty():
		return
	if DisplayServer.get_name().to_lower().contains("headless"):
		return
	if voice_id == _current_voice_id or _voice_queue.has(voice_id):
		return
	if urgent:
		# Keep urgent alerts in strict chronological FIFO order ahead of non-urgent chatter
		_voice_queue.append(voice_id)
	else:
		if _voice_queue.size() >= 3:
			return
		_voice_queue.append(voice_id)
	if is_instance_valid(_voice_player) and not _voice_player.playing:
		_play_next_voice()


func cancel_voice(voice_id: String) -> void:
	_voice_queue.erase(voice_id)
	if _current_voice_id == voice_id and is_instance_valid(_voice_player):
		_voice_player.stop()
		_current_voice_id = ""
		_play_next_voice()


func _on_voice_finished() -> void:
	_current_voice_id = ""
	if not _voice_queue.is_empty():
		_play_next_voice()


func _play_next_voice() -> void:
	if _muted or _voice_queue.is_empty() or not is_instance_valid(_voice_player):
		return
	var next_id: String = _voice_queue.pop_front()
	var stream: AudioStream = _load_voice_mp3(next_id)
	if stream == null:
		_on_voice_finished()
		return
	_current_voice_id = next_id
	_play_clip(_wav_click, -18.0)
	_voice_player.stream = stream
	_voice_player.play()


func _load_voice_mp3(voice_id: String) -> AudioStream:
	if _voice_cache.has(voice_id):
		return _voice_cache[voice_id]
	var res_path: String = "res://assets/audio/voices/%s.mp3" % voice_id
	if ResourceLoader.exists(res_path):
		var res: Resource = ResourceLoader.load(res_path)
		if res is AudioStream:
			_voice_cache[voice_id] = res
			return res as AudioStream
	var abs_path: String = ProjectSettings.globalize_path(res_path)
	if not FileAccess.file_exists(abs_path):
		return null
	var raw: PackedByteArray = FileAccess.get_file_as_bytes(abs_path)
	if raw.is_empty():
		return null
	var mp3: AudioStreamMP3 = AudioStreamMP3.new()
	mp3.data = raw
	_voice_cache[voice_id] = mp3
	return mp3


func play_klaxon() -> void:
	_play_clip(_wav_klaxon, -5.0)


func play_battle_stations() -> void:
	_play_clip(_wav_battle_stations, -8.5)


func play_option_ready() -> void:
	_play_clip(_wav_option_ready, -12.0)


func play_comms_reply() -> void:
	_play_clip(_wav_comms_reply, -10.5)


func play_click() -> void:
	_play_clip(_wav_click, -16.0)


func play_hull_impact(heavy: bool = false) -> void:
	_play_clip(_wav_hull_impact, -3.5 if heavy else -7.5)


func play_countdown_tick(urgent: bool = false) -> void:
	_play_clip(_wav_countdown_tick, -9.0 if urgent else -13.5)


func _play_clip(clip: AudioStreamWAV, volume_db: float) -> void:
	if _muted or clip == null or _sfx_players.is_empty():
		return
	if DisplayServer.get_name().to_lower().contains("headless"):
		return
	var p: AudioStreamPlayer = _sfx_players[_sfx_cursor % _sfx_players.size()]
	_sfx_cursor += 1
	p.stop()
	p.stream = clip
	p.volume_db = volume_db
	p.play()


func _load_wav_file(res_path: String) -> AudioStreamWAV:
	if ResourceLoader.exists(res_path):
		var res: Resource = ResourceLoader.load(res_path)
		if res is AudioStreamWAV:
			return res as AudioStreamWAV
	var abs_path: String = ProjectSettings.globalize_path(res_path)
	if not FileAccess.file_exists(abs_path):
		return null
	var raw: PackedByteArray = FileAccess.get_file_as_bytes(abs_path)
	if raw.size() < 44:
		return null
	var pos: int = 12
	var channels: int = 1
	var mix_rate: int = 44100
	var bits: int = 16
	var data_off: int = -1
	var data_len: int = 0
	while pos <= raw.size() - 8:
		var chunk_id: String = raw.slice(pos, pos + 4).get_string_from_ascii()
		var chunk_sz: int = raw.decode_s32(pos + 4)
		if chunk_id == "fmt " and pos + 24 <= raw.size():
			channels = raw.decode_u16(pos + 10)
			mix_rate = raw.decode_u32(pos + 12)
			bits = raw.decode_u16(pos + 22)
		elif chunk_id == "data":
			data_off = pos + 8
			data_len = mini(chunk_sz, raw.size() - data_off)
			break
		pos += 8 + chunk_sz + (chunk_sz % 2)
	if data_off < 0 or data_len <= 0:
		return null
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS if bits == 16 else AudioStreamWAV.FORMAT_8_BITS
	wav.mix_rate = mix_rate
	wav.stereo = (channels >= 2)
	wav.data = raw.slice(data_off, data_off + data_len)
	return wav


func _make_wav(samples: PackedFloat32Array, loop: bool = false) -> AudioStreamWAV:
	var bytes: PackedByteArray = PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in range(samples.size()):
		var v: int = clampi(int(round(samples[i] * 32767.0)), -32767, 32767)
		bytes[i * 2] = v & 0xFF
		bytes[i * 2 + 1] = (v >> 8) & 0xFF
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = bytes
	if loop:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = samples.size()
	return wav


func _synth_klaxon() -> AudioStreamWAV:
	# Serious, deep military battleship/submarine General Quarters horn klaxon (~1.22s, 2 commanding blasts)
	var dur: float = 1.22
	var n: int = int(dur * SAMPLE_RATE)
	var buf: PackedFloat32Array = PackedFloat32Array()
	buf.resize(n)
	var phase: float = 0.0
	var sub_phase: float = 0.0
	var buzz_phase: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var env: float = 0.0
		var u: float = 0.0
		if t < 0.50:
			u = t / 0.50
			env = minf(1.0, u / 0.045) * (1.0 - smoothstep(0.86, 1.0, u))
		elif t >= 0.66 and t < 1.20:
			u = (t - 0.66) / 0.54
			env = minf(1.0, u / 0.045) * (1.0 - smoothstep(0.86, 1.0, u))
		# Deep authoritative naval horn register: 174 Hz -> 208 Hz -> 166 Hz
		var pitch_curve: float = sin(clampf(u, 0.0, 1.0) * PI)
		var freq: float = 172.0 + 36.0 * pitch_curve - 8.0 * u
		phase += TAU * freq / float(SAMPLE_RATE)
		sub_phase += TAU * (freq * 0.5) / float(SAMPLE_RATE)
		buzz_phase += TAU * 44.0 / float(SAMPLE_RATE)
		# Brassy saw-rich harmonic stack + mechanical diaphragm growl + soft overdrive saturation
		var raw: float = (
			0.45 * sin(phase)
			+ 0.34 * sin(phase * 2.0)
			+ 0.24 * sin(phase * 3.0)
			+ 0.16 * sin(phase * 4.0)
			+ 0.10 * sin(phase * 5.0)
			+ 0.22 * sin(sub_phase)
		) * (0.86 + 0.14 * sin(buzz_phase))
		var driven: float = tanh(raw * 1.95)
		buf[i] = driven * env * 0.62
	return _make_wav(buf)


func _synth_battle_stations() -> AudioStreamWAV:
	# Deep naval General Quarters 2-tone resonant alert (~0.85s)
	var dur: float = 0.85
	var n: int = int(dur * SAMPLE_RATE)
	var buf: PackedFloat32Array = PackedFloat32Array()
	buf.resize(n)
	var phase: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var freq: float = 310.0 if t < 0.36 else 220.0
		var local_t: float = t if t < 0.36 else (t - 0.36)
		var seg_len: float = 0.36 if t < 0.36 else 0.49
		var env: float = minf(1.0, local_t / 0.025) * exp(-local_t * (3.2 if t < 0.36 else 4.2))
		if local_t > seg_len - 0.02:
			env *= maxf(0.0, (seg_len - local_t) / 0.02)
		phase += TAU * freq / float(SAMPLE_RATE)
		buf[i] = (0.65 * sin(phase) + 0.28 * sin(phase * 2.0) + 0.10 * sin(phase * 3.0)) * env * 0.62
	return _make_wav(buf)


func _synth_option_ready() -> AudioStreamWAV:
	# Crisp ascending dual-tone CIC readiness chime (~0.28s)
	var dur: float = 0.28
	var n: int = int(dur * SAMPLE_RATE)
	var buf: PackedFloat32Array = PackedFloat32Array()
	buf.resize(n)
	var phase: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var freq: float = 660.0 if t < 0.11 else 990.0
		var lt: float = t if t < 0.11 else (t - 0.11)
		var env: float = minf(1.0, lt / 0.01) * exp(-lt * 13.0)
		phase += TAU * freq / float(SAMPLE_RATE)
		buf[i] = (0.78 * sin(phase) + 0.22 * sin(phase * 2.0)) * env * 0.48
	return _make_wav(buf)


func _synth_comms_reply() -> AudioStreamWAV:
	# Distinct 3-note subspace comms telemetry trill (~0.36s)
	var dur: float = 0.36
	var n: int = int(dur * SAMPLE_RATE)
	var buf: PackedFloat32Array = PackedFloat32Array()
	buf.resize(n)
	var phase: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var freq: float = 880.0 if t < 0.10 else (1174.6 if t < 0.21 else 1046.5)
		var lt: float = t if t < 0.10 else ((t - 0.10) if t < 0.21 else (t - 0.21))
		var env: float = minf(1.0, lt / 0.008) * exp(-lt * 12.0)
		phase += TAU * freq / float(SAMPLE_RATE)
		buf[i] = (0.80 * sin(phase) + 0.20 * sin(phase * 2.0)) * env * 0.48
	return _make_wav(buf)


func _synth_click() -> AudioStreamWAV:
	var dur: float = 0.032
	var n: int = int(dur * SAMPLE_RATE)
	var buf: PackedFloat32Array = PackedFloat32Array()
	buf.resize(n)
	for i in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var env: float = exp(-t * 95.0)
		buf[i] = sin(TAU * 1320.0 * t) * env * 0.35
	return _make_wav(buf)


func _synth_reactor_hum() -> AudioStreamWAV:
	# Seamless 2.0s warm low-frequency bridge reactor / CIC ambient drone
	var dur: float = 2.0
	var n: int = int(dur * SAMPLE_RATE)
	var buf: PackedFloat32Array = PackedFloat32Array()
	buf.resize(n)
	for i in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		# Integer cycle counts over 2.0s guarantee zero click at loop boundary
		var base: float = (
			0.55 * sin(TAU * 56.0 * t)
			+ 0.28 * sin(TAU * 112.0 * t)
			+ 0.12 * sin(TAU * 84.0 * t)
			+ 0.05 * sin(TAU * 168.0 * t)
		)
		var slow_mod: float = 0.88 + 0.12 * sin(TAU * 0.5 * t)
		buf[i] = base * slow_mod * 0.38
	return _make_wav(buf, true)


func _synth_tension_ostinato() -> AudioStreamWAV:
	# Seamless 4.0s cinematic naval CIC tension bed (audible on both headphones and desktop speakers)
	# Combines warm A-minor low brass/string drone, rhythmic double-thump pulse, and subtle CIC sonar overtone
	var dur: float = 4.0
	var n: int = int(dur * SAMPLE_RATE)
	var buf: PackedFloat32Array = PackedFloat32Array()
	buf.resize(n)
	for i in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		# Rhythmic 1.0s naval percussion / heartbeat pulse with audible 110-180 Hz punch + 55 Hz sub
		var beat_t: float = fmod(t, 1.0)
		var p1_env: float = exp(-beat_t * 11.0)
		var pulse1: float = p1_env * (
			0.55 * sin(TAU * 55.0 * t)
			+ 0.48 * sin(TAU * 110.0 * t)
			+ 0.28 * sin(TAU * 165.0 * t)
		)
		var pulse2: float = 0.0
		if beat_t >= 0.25:
			var b2: float = beat_t - 0.25
			var p2_env: float = exp(-b2 * 13.0)
			pulse2 = p2_env * (
				0.42 * sin(TAU * 55.0 * t)
				+ 0.36 * sin(TAU * 110.0 * t)
				+ 0.20 * sin(TAU * 147.0 * t)
			)
		# Dark A-minor cinematic tension pad (all integer cycles over 4.0s -> zero click loop)
		var pad_sw: float = 0.78 + 0.22 * sin(TAU * 0.25 * t)
		var pad: float = pad_sw * (
			0.34 * sin(TAU * 110.0 * t)
			+ 0.24 * sin(TAU * 131.0 * t)
			+ 0.20 * sin(TAU * 165.0 * t)
			+ 0.14 * sin(TAU * 220.0 * t)
			+ 0.09 * sin(TAU * 262.0 * t)
		)
		# Crisp submarine CIC sonar harmonic ping at t=2.0s
		var ping: float = 0.0
		if t >= 2.0 and t < 3.0:
			var pt: float = t - 2.0
			ping = exp(-pt * 5.2) * (0.18 * sin(TAU * 528.0 * pt) + 0.07 * sin(TAU * 1056.0 * pt))
		var mix: float = pulse1 * 0.56 + pulse2 * 0.42 + pad * 0.46 + ping
		buf[i] = tanh(mix * 1.25) * 0.86
	return _make_wav(buf, true)


func _synth_hull_impact() -> AudioStreamWAV:
	# Deep metallic warship hull shudder + bulkhead groan + brief static burst (~0.95s)
	var dur: float = 0.95
	var n: int = int(dur * SAMPLE_RATE)
	var buf: PackedFloat32Array = PackedFloat32Array()
	buf.resize(n)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 9001
	var phase: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var freq: float = lerpf(88.0, 32.0, minf(1.0, t * 2.5))
		phase += TAU * freq / float(SAMPLE_RATE)
		var thump: float = sin(phase) * exp(-t * 4.8) * 0.85
		var groan: float = (sin(TAU * 136.0 * t) * 0.35 + sin(TAU * 197.0 * t) * 0.25) * exp(-t * 3.2)
		var crackle: float = rng.randf_range(-1.0, 1.0) * exp(-t * 14.0) * 0.45
		buf[i] = tanh((thump + groan + crackle) * 1.45) * 0.78
	return _make_wav(buf)


func _synth_countdown_tick() -> AudioStreamWAV:
	# Crisp naval CIC tactical countdown pip (~0.09s)
	var dur: float = 0.09
	var n: int = int(dur * SAMPLE_RATE)
	var buf: PackedFloat32Array = PackedFloat32Array()
	buf.resize(n)
	for i in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var env: float = minf(1.0, t / 0.004) * exp(-t * 38.0)
		buf[i] = (0.78 * sin(TAU * 1180.0 * t) + 0.22 * sin(TAU * 2360.0 * t)) * env * 0.52
	return _make_wav(buf)
