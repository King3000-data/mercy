class_name SfxAudit
extends RefCounted
## Automated SFX quality gate, shared by tests/test_sfx.gd and the sound lab.
## Decodes every stream of every event through AudioStreamPlayback.mix_audio() (no audio device
## needed, works headless) and checks:
##   - every event resolves to existing, loadable files (and every layer id resolves)
##   - integrated loudness (ITU-R BS.1770 K-weighting, 400 ms blocks on a 10 ms hop, -70 LUFS
##     absolute and -10 LU relative gates; files under 400 ms: mean square) within the category target
##   - no clipping: sample peak below PEAK_MAX_DB (files are mastered to -1 dBTP)
##   - file size within budget
##   - pools of 4-8 variations for one-shot events (loops/beds may have fewer)
## Targets are documented in godot/docs/sound-design.md; keep them in sync with the build script.

## Category -> integrated loudness target (LUFS; mono files measured as dual-mono, as played).
const TARGETS := {
	"ui": -21.0,
	"foley": -26.0, # footsteps, cloth, armour movement
	"swing": -23.0,
	"combat": -17.0, # weapon impacts, parry, block (loudest family)
	"impact": -19.0, # body falls, drops, landings, collapse
	"voice": -20.0, # enemy barks, player efforts
	"creature": -19.0, # demons, hounds
	"env": -22.0, # doors, bells, one-shot world events
	"sacred": -25.0, # prayer tones, save chime
	"loop": -27.0, # spatial loops (fire, flame pool, demon breath)
	"ambience": -31.0, # 2D beds (wind, insects, church room, crowd)
}
const TOLERANCE_LU := 1.5
const PEAK_MAX_DB := -0.5
const BUDGET_ONESHOT := 256 * 1024
const BUDGET_LOOP := 2 * 1024 * 1024
const BUDGET_TOTAL := 48 * 1024 * 1024
const POOL_MIN := 4
const POOL_MAX := 8
## Seconds analysed per file (long loops are statistically stable after this).
const MAX_SECONDS := 32.0


## Integrated loudness + sample peak of a stream. Returns {lufs, peak_db, seconds, ok}.
static func analyze(stream: AudioStream, max_seconds := MAX_SECONDS) -> Dictionary:
	var out := {"lufs": -70.0, "peak_db": -120.0, "seconds": 0.0, "ok": false}
	if stream == null:
		return out
	var was_loop := false
	if stream is AudioStreamOggVorbis:
		was_loop = stream.loop
		stream.loop = false
	var pb := stream.instantiate_playback()
	if pb == null:
		if stream is AudioStreamOggVorbis:
			stream.loop = was_loop
		return out
	pb.start(0.0)
	var max_frames := int(minf(stream.get_length(), max_seconds) * 48000.0) + 4096
	# mix_audio() outputs at the AudioServer mix rate (often 44.1 kHz); scale so we get one output
	# frame per 48 kHz source sample, which keeps the 48 kHz K-filter and 100 ms blocks exact.
	var rate_scale := AudioServer.get_mix_rate() / 48000.0
	# K-weighting: two cascaded biquads, BS.1770 coefficients for 48 kHz.
	var b0 := 1.53512485958697
	var b1 := -2.69169618940638
	var b2 := 1.19839281085285
	var a1 := -1.69065929318241
	var a2 := 0.73248077421585
	var c1 := -1.99004745483398
	var c2 := 0.99007225036621
	var lx1 := 0.0; var lx2 := 0.0; var ly1 := 0.0; var ly2 := 0.0; var lz1 := 0.0; var lz2 := 0.0
	var rx1 := 0.0; var rx2 := 0.0; var ry1 := 0.0; var ry2 := 0.0; var rz1 := 0.0; var rz2 := 0.0
	var pk := 0.0
	var quarters := PackedFloat64Array() # K-weighted energy (L+R) per 10 ms
	var acc := 0.0
	var acc_n := 0
	var n := 0
	while n < max_frames:
		var buf: PackedVector2Array = pb.mix_audio(rate_scale, 4096)
		if buf.is_empty():
			break
		for v in buf:
			var l := v.x
			var r := v.y
			pk = maxf(pk, maxf(absf(l), absf(r)))
			var yl := b0 * l + b1 * lx1 + b2 * lx2 - a1 * ly1 - a2 * ly2
			var zl := yl - 2.0 * ly1 + ly2 - c1 * lz1 - c2 * lz2
			lx2 = lx1; lx1 = l; ly2 = ly1; ly1 = yl; lz2 = lz1; lz1 = zl
			var yr := b0 * r + b1 * rx1 + b2 * rx2 - a1 * ry1 - a2 * ry2
			var zr := yr - 2.0 * ry1 + ry2 - c1 * rz1 - c2 * rz2
			rx2 = rx1; rx1 = r; ry2 = ry1; ry1 = yr; rz2 = rz1; rz1 = zr
			acc += zl * zl + zr * zr
			acc_n += 1
			if acc_n == 480:
				quarters.append(acc)
				acc = 0.0
				acc_n = 0
		n += buf.size()
		if not pb.is_playing():
			break
	if stream is AudioStreamOggVorbis:
		stream.loop = was_loop
	var n_real := mini(n, int(round(stream.get_length() * 48000.0)))
	out["peak_db"] = linear_to_db(pk) if pk > 0.0 else -120.0
	out["seconds"] = n_real / 48000.0
	out["ok"] = n > 0
	if acc_n > 0 and n_real < 19200:
		quarters.append(acc) # partial 10 ms only matters for sub-block files (matches build meter)
	if n_real < 19200:
		# shorter than one 400 ms block: mean-square over the file itself
		var e := 0.0
		for q in quarters:
			e += q
		out["lufs"] = _lk(e / maxf(n_real, 1)) if n_real > 0 else -70.0
		return out
	# 400 ms blocks on a 10 ms hop (only blocks fully inside the real file length)
	var subs := mini(quarters.size(), n_real / 480)
	var blocks := PackedFloat64Array()
	var run := 0.0
	for i in subs:
		run += quarters[i]
		if i >= 40:
			run -= quarters[i - 40]
		if i >= 39:
			blocks.append(run / 19200.0)
	var gated := PackedFloat64Array()
	for z in blocks:
		if _lk(z) > -70.0:
			gated.append(z)
	var lufs := -70.0
	if not gated.is_empty():
		var rel := _lk(_mean(gated)) - 10.0
		var g2 := PackedFloat64Array()
		for z in gated:
			if _lk(z) > rel:
				g2.append(z)
		lufs = _lk(_mean(g2))
	out["lufs"] = lufs
	out["peak_db"] = linear_to_db(pk) if pk > 0.0 else -120.0
	out["seconds"] = n / 48000.0
	out["ok"] = n > 0
	return out


static func _lk(z: float) -> float:
	return -0.691 + 10.0 * log(maxf(z, 1e-20)) / log(10.0)


static func _mean(a: PackedFloat64Array) -> float:
	var s := 0.0
	for v in a:
		s += v
	return s / maxf(a.size(), 1)


static func target_for(ev: SfxEvent) -> float:
	return TARGETS.get(ev.category, -20.0)


## Full audit of a bank. Returns {errors: PackedStringArray, rows: Array[Dictionary], files, bytes}.
## `resolver` = Callable(id: String) -> bool. `analyse_audio` = false skips decoding.
static func run(events: Dictionary, resolver: Callable, analyse_audio := true) -> Dictionary:
	var errors: PackedStringArray = []
	var rows: Array = []
	var seen := {}
	var total_bytes := 0
	for id in events:
		var ev: SfxEvent = events[id]
		if not TARGETS.has(ev.category):
			errors.append("%s: unknown category '%s'" % [id, ev.category])
		if ev.streams.is_empty():
			errors.append("%s: no streams" % id)
		if not ev.loop and ev.streams.size() > 0 and (ev.streams.size() < POOL_MIN or ev.streams.size() > POOL_MAX):
			errors.append("%s: pool of %d (want %d-%d)" % [id, ev.streams.size(), POOL_MIN, POOL_MAX])
		var refs: Array = []
		refs.append_array(Array(ev.layers))
		refs.append_array(Array(ev.tail_layers))
		for k in ev.intensity_layers:
			refs.append_array(Array(ev.intensity_layers[k]))
		for l in refs:
			if not resolver.call(String(l)):
				errors.append("%s: layer '%s' does not resolve" % [id, l])
		for s in ev.streams:
			if s == null:
				errors.append("%s: null stream" % id)
				continue
			var path := s.resource_path
			if path == "" or not ResourceLoader.exists(path):
				errors.append("%s: missing file %s" % [id, path])
				continue
			var size := 0
			var fa := FileAccess.open(path, FileAccess.READ)
			if fa:
				size = fa.get_length()
			var budget := BUDGET_LOOP if ev.loop else BUDGET_ONESHOT
			if size > budget:
				errors.append("%s: %s is %d KiB (budget %d KiB)" % [id, path.get_file(), size / 1024, budget / 1024])
			if seen.has(path):
				continue
			seen[path] = true
			total_bytes += size
			var row := {"event": String(id), "file": path, "bytes": size, "category": ev.category}
			if analyse_audio:
				var a := analyze(s)
				row.merge(a)
				var tgt := target_for(ev)
				if not a.ok:
					errors.append("%s: %s could not be decoded" % [id, path.get_file()])
				elif absf(a.lufs - tgt) > TOLERANCE_LU:
					errors.append("%s: %s loudness %.1f LUFS (target %.1f ±%.1f)" % [id, path.get_file(), a.lufs, tgt, TOLERANCE_LU])
				if a.peak_db > PEAK_MAX_DB:
					errors.append("%s: %s peak %.2f dBFS (clipping risk)" % [id, path.get_file(), a.peak_db])
			rows.append(row)
	if total_bytes > BUDGET_TOTAL:
		errors.append("total SFX size %d MiB over budget %d MiB" % [total_bytes / 1048576, BUDGET_TOTAL / 1048576])
	return {"errors": errors, "rows": rows, "files": seen.size(), "bytes": total_bytes}
