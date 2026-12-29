class_name Sfx
extends Node
## Every sound is synthesised at startup: filtered noise + swept oscillator + envelope.
const SR := 22050
var bank := {}
var last := {}
var pool: Array[AudioStreamPlayer] = []
var pi := 0
var muted := false
var music: AudioStreamPlayer
var job := -1

#            dur  noise lp0   lp1   tone  f0    f1   decay attack saw
const REC := {
	"heavy": [0.42, 1.1, 0.5, 0.03, 0.8, 150, 42, 9, 0.0, 0],
	"clang": [0.35, 0.3, 0.9, 0.5, 0.6, 1250, 1190, 11, 0.0, 1],
	"rev": [0.50, 0.5, 0.4, 0.2, 0.9, 70, 260, 4, 0.05, 1],
	"engine": [1.70, 0.5, 0.3, 0.3, 0.9, 95, 170, 0.6, 0.05, 1],
	"hurt": [0.35, 0.8, 0.3, 0.04, 0.9, 260, 70, 9, 0.0, 1],
	"shot": [0.28, 1.2, 0.9, 0.06, 0.6, 240, 50, 16, 0.0, 0],
	"glint": [0.55, 0.05, 0.9, 0.9, 0.7, 1500, 2600, 5, 0.0, 0],
	"counter": [1.00, 0.6, 0.9, 0.05, 0.8, 1800, 420, 4, 0.0, 0],
	"break": [0.90, 1.0, 0.8, 0.03, 0.8, 700, 45, 5, 0.0, 1],
	"boom": [0.95, 1.2, 0.35, 0.01, 0.9, 90, 26, 4.6, 0.0, 0],
	"slash": [0.22, 1.0, 0.15, 0.75, 0.12, 700, 1900, 14, 0.03, 0],
	"beat": [0.46, 0.25, 0.10, 0.02, 1.1, 66, 34, 7, 0.0, 0],
	"hit": [0.16, 0.9, 0.5, 0.05, 0.8, 190, 55, 24, 0.0, 0],
	"crit": [0.30, 0.25, 0.9, 0.5, 0.55, 1900, 1500, 15, 0.0, 0],
	"charge": [0.95, 0.4, 0.05, 0.9, 0.5, 90, 1300, 0.2, 0.6, 1],
	"ult": [2.40, 1.2, 0.5, 0.03, 0.9, 75, 30, 1.7, 0.0, 1],
	"dash": [0.24, 0.9, 0.6, 0.1, 0.2, 500, 1300, 12, 0.01, 0],
	"squish": [0.24, 0.9, 0.22, 0.03, 0.4, 230, 60, 15, 0.0, 0],
	"roar": [1.10, 0.6, 0.12, 0.05, 0.9, 85, 52, 2.6, 0.12, 1],
	"ui": [0.06, 0.1, 0.9, 0.9, 0.5, 1100, 900, 50, 0.0, 0],
	"pen": [0.08, 0.9, 0.85, 0.35, 0.0, 100, 100, 26, 0.15, 0],
	"tap": [0.11, 0.6, 0.9, 0.15, 0.8, 900, 520, 42, 0.0, 0],
	"stamp": [0.42, 1.2, 0.45, 0.02, 1.1, 125, 32, 9, 0.0, 0],
	"tear": [0.60, 1.3, 0.5, 0.95, 0.0, 100, 100, 3.5, 0.08, 0],
	"paper": [0.26, 0.9, 0.25, 0.8, 0.0, 100, 100, 11, 0.2, 0],
	"deny": [0.16, 0.1, 0.3, 0.1, 0.6, 170, 130, 12, 0.0, 1],
}

func _ready() -> void:
	for k in REC:
		bank[k] = _synth(REC[k])
	bank["level"] = _notes([392.0, 523.0, 659.0, 1046.0], 0.09, 0.8)
	for i in 20:
		var p := AudioStreamPlayer.new()
		add_child(p)
		pool.append(p)
	music = AudioStreamPlayer.new()
	music.volume_db = -15
	add_child(music)
	bank["bell"] = _bell()
	if OS.has_feature("web"):
		_song(true)
	else:
		job = WorkerThreadPool.add_task(_song)

func _wav(d: PackedByteArray) -> AudioStreamWAV:
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = SR
	w.data = d
	return w

func _synth(r: Array) -> AudioStreamWAV:
	var n := int(r[0] * SR)
	var d := PackedByteArray()
	d.resize(n * 2)
	var lp := 0.0
	var ph := 0.0
	for i in n:
		var t := float(i) / SR
		var f := float(i) / n
		lp += (randf_range(-1, 1) - lp) * lerpf(r[2], r[3], f)
		ph += lerpf(r[5], r[6], sqrt(f)) / SR
		var o := (fposmod(ph, 1.0) * 2 - 1) * 0.6 if r[9] else sin(ph * TAU)
		var e := exp(-t * r[7]) * (minf(1, f / r[8]) if r[8] > 0 else 1.0) * minf(1, (1 - f) * 12)
		d.encode_s16(i * 2, int(tanh((lp * r[1] * 2.0 + o * r[4]) * e * 1.3) * 27000))
	return _wav(d)

func _notes(fs: Array, gap: float, dur: float) -> AudioStreamWAV:
	var n := int((gap * fs.size() + dur) * SR)
	var d := PackedByteArray()
	d.resize(n * 2)
	for i in n:
		var t := float(i) / SR
		var o := 0.0
		for j in fs.size():
			var u := t - j * gap
			if u > 0:
				o += (sin(u * fs[j] * TAU) + 0.4 * sin(u * fs[j] * 2.0 * TAU)) * exp(-u * 7.0) * minf(1, u * 200)
		d.encode_s16(i * 2, int(tanh(o * 0.6) * 24000))
	return _wav(d)

func _bell() -> AudioStreamWAV:
	var n := int(SR * 2.4)
	var d := PackedByteArray()
	d.resize(n * 2)
	for i in n:
		var t := float(i) / SR
		var o := 0.0
		for q: Vector3 in [Vector3(98, 1.0, 1.3), Vector3(196, 0.7, 1.8), Vector3(233, 0.6, 2.2), Vector3(294, 0.4, 2.8), Vector3(392, 0.4, 3.6), Vector3(531, 0.25, 5.0)]:
			o += sin(t * q.x * TAU) * q.y * exp(-t * q.z)
		d.encode_s16(i * 2, int(tanh(o * 0.7) * 26000))
	return _wav(d)

## Grimy brawler loop: 4 bars at 112 BPM. Built on a worker thread so startup stays quick. A browser has no such thread:
## there it is built `bit by bit`, a few milliseconds of every frame.
func _song(bit_by_bit := false) -> void:
	var since := Time.get_ticks_usec()
	var spb := 60.0 / 112.0
	var n := int(SR * spb * 16)
	var d := PackedByteArray()
	d.resize(n * 2)
	var bass := [41.2, 0, 41.2, 41.2, 0, 41.2, 49.0, 0, 41.2, 0, 41.2, 61.7, 0, 58.3, 0, 38.9]
	var lead := [164.8, 0, 0, 196.0, 0, 0, 185.0, 0, 164.8, 0, 0, 123.5, 0, 0, 155.6, 0]
	var lp := 0.0
	var nl := 0.0
	var pb := 0.0
	var pl := 0.0
	for i in n:
		if bit_by_bit and i % 128 == 0 and Time.get_ticks_usec() - since > 4000:
			await get_tree().process_frame
			since = Time.get_ticks_usec()
		var t := float(i) / SR
		var s16 := t / (spb * 0.25)
		var k := int(s16) % 16
		var u := fposmod(s16, 1.0) * spb * 0.25
		var bar := int(s16) / 16
		var bt := fposmod(t, spb)
		var o := sin(TAU * (45.0 * bt + 9.0 * (1.0 - exp(-bt * 28.0)))) * exp(-bt * 9.0) * 0.95
		var r := randf_range(-1, 1)
		nl += (r - nl) * 0.45
		var beat := int(t / spb) % 4
		if beat % 2 == 1:
			o += (nl * 0.75 + sin(bt * 180.0 * TAU) * 0.3) * exp(-bt * 14.0)
		o += (r - nl) * 0.16 * exp(-u * (70.0 if k % 4 != 2 else 22.0))
		var f: float = bass[k] * (1.0 if bar % 4 != 3 else 0.89)
		if f > 0:
			pb += f / SR
			var sq := (1.0 if fposmod(pb, 1.0) < 0.32 else -1.0) + (fposmod(pb * 1.006, 1.0) * 2 - 1)
			lp += (sq - lp) * (0.05 + 0.22 * exp(-u * 16.0))
			o += lp * 0.55 * minf(1.0, u * 300)
		if bar >= 2 and lead[k] > 0:
			pl += lead[k] / SR
			o += (absf(fposmod(pl, 1.0) * 2 - 1) * 2 - 1) * 0.16 * exp(-u * 5.0)
		d.encode_s16(i * 2, int(tanh(o * 0.85) * 22000))
	_song_done.call_deferred(d, n)

func _song_done(d: PackedByteArray, n: int) -> void:
	var w := _wav(d)
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_end = n
	music.stream = w
	music.play()
	music.stream_paused = muted

func _exit_tree() -> void:
	if job >= 0:
		WorkerThreadPool.wait_for_task_completion(job)

func play(k: String, db := -8.0) -> void:
	var t := Time.get_ticks_msec()
	if muted or t - last.get(k, -999) < 45:
		return
	last[k] = t
	var p := pool[pi]
	pi = (pi + 1) % pool.size()
	p.stream = bank[k]
	p.volume_db = db - 3.0
	p.pitch_scale = randf_range(0.92, 1.09)
	p.play()

func toggle() -> void:
	muted = not muted
	music.stream_paused = muted
