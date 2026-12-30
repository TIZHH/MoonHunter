extends RefCounted

# Cache mono PCM at boot. Only the existing AudioStreamPlayer pool is used
# during combat. Noise must not advance the loot, aim or critical-hit RNG.
static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/solo_sound.json"))
var _next={}

func reset():
	_next.clear()

func make(g):
	for id in rules.sounds:
		if not g.sounds.has(id):
			g.sounds[id]=_render(id,rules.sounds[id])

# Each layer specifies type, delay in ms, duration in ms and gain, then:
# pressure: initial Hz, final Hz, time constant in ms
# band: low and high cutoff in Hz
# metal: principal resonance in Hz
func _mix(mix:PackedFloat32Array,layer,rng:RandomNumberGenerator):
	var rate=float(rules.rate)
	var start=roundi(layer[1]*0.001*rate)
	var length=roundi(layer[2]*0.001*rate)
	var gain=float(layer[3])
	var v=float(layer[4])
	var w=float(layer[5]) if layer.size()>5 else 0.0
	var attack=1.0/(0.0007*rate)
	var lo=0.0
	var hi=0.0
	var a=1.0-exp(-TAU*v/rate)
	var b=1.0-exp(-TAU*w/rate)
	var scale=sqrt((2.0-b)/b) if b>0.0 else 0.0
	var sweep=0.001*layer[6] if layer.size()>6 else 0.0
	var phase=0.0
	var kind=layer[0]
	for i in length:
		var t=i/rate
		var fade=1.0-float(i)/length
		var envelope=gain*minf(1.0,i*attack)*fade*fade
		var sample=0.0
		match kind:
			"pressure":
				phase+=TAU*(w+(v-w)*exp(-t/sweep))/rate
				sample=sin(phase)+0.26*sin(phase*1.94)
			"band":
				# Successive low-pass and high-pass remove DC and avoid
				# the constant high hiss of unfiltered white noise.
				hi+=b*(rng.randf_range(-1,1)-hi)
				lo+=a*(hi-lo)
				sample=(hi-lo)*scale
			"metal":
				phase=TAU*v*t
				sample=sin(phase)+0.55*sin(phase*1.73)+0.31*sin(phase*2.43)
		mix[start+i]+=sample*envelope

func _render(id,patch) -> AudioStreamWAV:
	var rate=int(rules.rate)
	var rng=RandomNumberGenerator.new()
	rng.seed=hash(id)
	var length=0
	for layer in patch[1]:
		length=maxi(length,roundi(layer[1]*0.001*rate)+roundi(layer[2]*0.001*rate))
	var mix=PackedFloat32Array()
	mix.resize(length)
	for layer in patch[1]: _mix(mix,layer,rng)
	# The existing mixer plays these samples at -3 dB. Bound each cue
	# before voice overlap, retaining headroom for red-line warnings.
	var gain=32767.0*patch[0]
	var raw=PackedByteArray()
	raw.resize(2*length)
	for i in length: raw.encode_s16(2*i,roundi(tanh(mix[i])*gain))
	var wav=AudioStreamWAV.new()
	wav.format=AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate=rate
	wav.data=raw
	return wav

func _ready_for(g,event) -> bool:
	if g.elapsed<_next.get(event,0.0): return false
	# A fast game advances the combat clock faster than the audio clock.
	_next[event]=g.elapsed+rules.gaps[event]*g.run_rules.speeds[g.speed_index]
	return true

func _report(g) -> String:
	var w=g.firearm.profile
	if w.cannon: return "wolf_cannon"
	if w.storm: return "wolf_storm"
	if w.demolition: return "wolf_shell"
	if w.bore>0 or w.radius>=rules.large_radius or (w.last and g.firearm.ammo==0):
		return "wolf_bore"
	if w.interval<=rules.rapid_interval: return "wolf_storm"
	return "wolf_gun"

func fire(g,kind,_dir):
	if g.solo_id!=1 or not g.sound_on: return
	match kind:
		"shot":
			if not _ready_for(g,"shot"): return
			g.play_fx(_report(g))
			if g.firearm.barrels==2: g.play_fx("wolf_second")
		"skill":
			g.play_fx("wolf_shock")
		"reload":
			if _ready_for(g,"mechanism"): g.play_fx("wolf_eject")
		"loaded":
			if _ready_for(g,"mechanism"): g.play_fx("wolf_close")

func impact(g,crit,source,dead):
	if g.solo_id!=1 or not g.sound_on: return
	if source=="blast" or source=="shard": return
	if crit:
		if _ready_for(g,"critical"):
			g.play_fx("wolf_critical")
			_next.impact=_next.critical
	elif _ready_for(g,"impact"):
		g.play_fx("wolf_break" if dead else "wolf_hit")

func blast(g):
	if g.solo_id==1 and g.sound_on and _ready_for(g,"blast"):
		g.play_fx("wolf_blast")
