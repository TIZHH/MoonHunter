extends SceneTree

var bank=preload("res://scripts/solo_sound.gd").new()
var sounds={}
var solo_id=1
var sound_on=true
var speed_index=0
var run_rules={"speeds":[1.0,2.0]}
var elapsed=0.0
var firearm={"ammo":1,"barrels":1,"profile":{"cannon":false,"storm":false,
	"demolition":false,"bore":0,"last":false,"radius":4,"interval":0.35,
	"volley":false,"star":false,"moon":false,"dual":false,"heavy":false,"feather":false,"headshot":false}}
var played=[]
var failures=0

func check(ok,label):
	if not ok:
		print("FAIL ",label)
		failures+=1

func play_fx(id):
	check(sounds.has(id),"unknown cue "+id)
	played.append(id)

func waveforms():
	var start=Time.get_ticks_msec()
	bank.make(self)
	var time=Time.get_ticks_msec()-start
	var cached=sounds.wolf_gun
	bank.make(self)
	check(is_same(cached,sounds.wolf_gun),"reuse generated streams")
	var bytes=0
	var unique={}
	for id in sounds:
		var wav=sounds[id]
		var pcm=wav.data
		bytes+=pcm.size()
		unique[hash(pcm)]=true
		check(wav.format==AudioStreamWAV.FORMAT_16_BITS and wav.mix_rate==22050 and not wav.stereo,id+" format")
		check(pcm.size()>0 and pcm.size()%2==0 and wav.get_length()<0.5,id+" duration")
		check(pcm.decode_s16(0)==0 and pcm.decode_s16(pcm.size()-2)==0,id+" no edge click")
		var power=0.0
		var peak=0.0
		for i in range(0,pcm.size(),2):
			var v=pcm.decode_s16(i)/32768.0
			peak=maxf(peak,absf(v))
			power+=v*v
		var rms=sqrt(2*power/pcm.size())
		check(peak<=0.25 and rms>0.005 and rms<0.1,id+" level")
	check(unique.size()==sounds.size() and sounds.size()>=27,"distinct patches")
	check(bytes<=192*1024,"bounded PCM")
	print("solo PCM ",sounds.size()," streams ",bytes," bytes ",time," ms to synthesize")

func routing():
	var w=firearm.profile
	bank.fire(self,"shot",Vector2.RIGHT)
	for key in ["bore","storm","cannon","demolition"]:
		elapsed+=1
		w[key]=1
		bank.fire(self,"shot",Vector2.RIGHT)
		w[key]=0
	check(played==["wolf_gun","wolf_bore","wolf_storm","wolf_cannon","wolf_shell"],"distinct shot reports")
	played.clear()
	firearm.barrels=2
	elapsed+=1
	bank.fire(self,"shot",Vector2.RIGHT)
	firearm.barrels=1
	firearm.ammo=0
	w.last=true
	elapsed+=1
	bank.fire(self,"shot",Vector2.RIGHT)
	bank.fire(self,"reload",Vector2.RIGHT)
	elapsed+=1
	bank.fire(self,"loaded",Vector2.RIGHT)
	check(played==["wolf_gun","wolf_second","wolf_bore","wolf_eject","wolf_close"],"second barrel and odd final shell")
	played.clear()
	for i in 12:
		bank.impact(self,true,"shot",false)
		bank.impact(self,false,"shot",true)
		bank.blast(self)
	check(played==["wolf_critical","wolf_blast"],"one critical and one blast per burst")
	bank.reset()
	played.clear()
	elapsed=0
	bank.impact(self,false,"shard",true)
	bank.impact(self,false,"blast",true)
	bank.impact(self,false,"shot",true)
	check(played==["wolf_break"],"reset timers, no duplicate splash hits")
	sound_on=false
	bank.fire(self,"skill",Vector2.UP)
	bank.blast(self)
	bank.impact(self,true,"shot",true)
	check(played==["wolf_break"],"muted")
	sound_on=true
	bank.reset()
	played.clear()
	for kind in ["breach","focus","crossfire","sunder","detonate"]:
		elapsed+=1
		for i in 2: bank.fire(self,kind,Vector2.RIGHT)
	check(played==["bow_heavy","bow_lance","bow_dual","bow_ricochet","wolf_blast"],"one accent per wolf event")

func bow_routing():
	bank.reset()
	played.clear()
	solo_id=0
	speed_index=1
	var w=firearm.profile
	# After switching hunter, start at zero and preserve all three shots
	# of a normal burst even at 2x and with the first haste upgrade.
	elapsed=0
	bank.fire(self,"shot",Vector2.RIGHT)
	w.volley=true
	for i in 3:
		elapsed=1+i*4.0/60
		bank.fire(self,"shot",Vector2.RIGHT)
	w.volley=false
	check(played==["bow_string","bow_volley","bow_volley","bow_volley"],"three-shot burst")
	played.clear()
	for form in ["star","moon"]:
		elapsed+=1
		w[form]=true
		bank.fire(self,"shot",Vector2.RIGHT)
		for i in 24: bank.fire(self,"return" if form=="moon" else "ricochet",Vector2.ZERO)
		w[form]=false
	check(played==["bow_star","bow_ricochet","bow_moon","bow_return"],"one turn sound per group")
	played.clear()
	for mod in ["dual","heavy","feather"]:
		elapsed+=1
		w[mod]=true
		bank.fire(self,"shot",Vector2.RIGHT)
		w[mod]=false
	check(played==["bow_string","bow_dual","bow_string","bow_heavy","bow_string","bow_feather"],"mod accents")
	played.clear()
	bank.fire(self,"rapid",Vector2.RIGHT)
	bank.impact(self,false,"shot",false)
	elapsed+=1
	bank.impact(self,false,"shot",true)
	for headshot in [false,true]:
		elapsed+=1
		w.headshot=headshot
		for i in 16:
			bank.impact(self,true,"shot",false)
			bank.impact(self,false,"shot",true)
	check(played==["bow_rapid","bow_hit","bow_break","bow_critical","bow_headshot"],"rapid, hits and crit priority")
	elapsed+=1
	played.clear()
	sound_on=false
	for kind in ["shot","rapid","ricochet","return"]: bank.fire(self,kind,Vector2.RIGHT)
	bank.impact(self,true,"shot",false)
	check(played.is_empty(),"bow mute")
	sound_on=true

func bow_overlap():
	var w=firearm.profile
	w.headshot=true
	w.heavy=true
	w.dual=true
	w.feather=true
	var rate=int(bank.rules.rate)
	for form in ["volley","star","moon"]:
		w[form]=true
		bank.reset()
		var mix=PackedFloat32Array()
		mix.resize(rate*2)
		var voices=[]
		var maximum=0
		# Flood the router with a hit, critical and turn on every tick.
		# Even with pitch variation, leave channels for warnings.
		for i in 120:
			elapsed=i/60.0
			var at=elapsed/2.0
			played.clear()
			bank.fire(self,"shot",Vector2.RIGHT)
			if form!="volley": bank.fire(self,"return" if form=="moon" else "ricochet",Vector2.ZERO)
			if i==48: bank.fire(self,"rapid",Vector2.RIGHT)
			bank.impact(self,false,"shot",false)
			bank.impact(self,true,"shot",false)
			voices=voices.filter(func(end): return end>at)
			var start=roundi(at*rate)
			for id in played:
				voices.append(at+sounds[id].get_length()/0.96)
				var pcm=sounds[id].data
				for j in range(0,pcm.size(),2):
					mix[start+(j>>1)]+=pcm.decode_s16(j)/32768.0*db_to_linear(-3)
			maximum=maxi(maximum,voices.size())
		var peak=0.0
		for v in mix: peak=maxf(peak,absf(v))
		check(maximum<=10 and peak>0.05 and peak<0.8,form+" overlap headroom")
		print("bow 2x ",form," max voices ",maximum,", synthetic peak ",snappedf(peak,0.001))
		w[form]=false

func overlap():
	bank.reset()
	var rate=int(bank.rules.rate)
	var mix=PackedFloat32Array()
	mix.resize(rate*2)
	speed_index=1
	firearm.profile.storm=true
	firearm.barrels=2
	for i in 12:
		# Advance 0.15 game seconds at double speed. Stack impacts, blasts
		# and an E on top of a worst-case rapid pair of shots.
		elapsed=0.15*i
		played.clear()
		bank.fire(self,"shot",Vector2.RIGHT)
		if i==2: bank.fire(self,"skill",Vector2.RIGHT)
		bank.blast(self)
		bank.impact(self,false,"shot",false)
		bank.impact(self,true,"shot",false)
		if i==1: check(played.size()==2,"real-time impact throttle at 2x")
		var start=roundi(elapsed*rate/2.0)
		for id in played:
			var pcm=sounds[id].data
			for j in range(0,pcm.size(),2):
				mix[start+(j>>1)]+=pcm.decode_s16(j)/32768.0*db_to_linear(-3)
	var peak=0.0
	for v in mix: peak=maxf(peak,absf(v))
	check(peak>0.05 and peak<0.8,"burst headroom")
	print("solo 2x overlap synthetic peak ",snappedf(peak,0.001))

func _initialize():
	waveforms()
	routing()
	overlap()
	bow_routing()
	bow_overlap()
	print("solo sound failures: ",failures)
	quit(int(failures>0))
