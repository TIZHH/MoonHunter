extends RefCounted

static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/windmill.json"))
var active=false
var mills:Array[Vector2]=[]
var lit=[false,false]
var inside=-1
var phase="idle"
var start=Vector2.ZERO
var end=Vector2.ZERO
var dir=Vector2.RIGHT
var p=Vector2.ZERO
var left=0.0
var duration=0.0
var progress=0.0
var owner=-1
var hits=0
var waves=0
var counters=0
var index=0
var foe=null
var kite_phase="idle"
var kite_duration=0.0
var kite_left=0.0
var kite_progress=0.0
var life=0.0
var aim=Vector2.DOWN
var target=Vector2.ZERO
var lured=false
var notice=""
var notice_left=0.0
var _destination=-1
var _seen=[]

func _init():
	for pos in rules.mills: mills.append(Vector2(pos[0],pos[1]))

func _kite_state(state,seconds):
	kite_phase=state
	kite_duration=seconds
	kite_left=seconds
	kite_progress=0.0

func _retire():
	if notice_left>0 and kite_phase=="down": notice="纸鸢妖已击败" if foe!=null and foe.hp<=0 else "纸鸢妖已退场"
	if foe!=null:
		foe.erase("kite")
		foe.lured=false
		if foe.hp>0: foe.hp=0
	foe=null
	life=0.0
	lured=false
	aim=Vector2.DOWN
	target=Vector2.ZERO
	_kite_state("idle",0.0)

func begin(enabled:bool):
	_retire()
	active=enabled
	lit.fill(enabled)
	inside=-1
	phase="idle"
	start=Vector2.ZERO
	end=Vector2.ZERO
	dir=Vector2.RIGHT
	p=Vector2.ZERO
	left=0.0
	duration=0.0
	progress=0.0
	owner=-1
	hits=0
	waves=0
	counters=0
	index=0
	notice=""
	notice_left=0.0
	_destination=-1
	_seen.clear()

func defeat(_g,e):
	if foe!=null and is_same(foe,e) and e.hp<=0: _retire()

func _track(g):
	var bait=g.live_decoy()
	lured=bait!=null
	foe.lured=lured
	target=bait.p if lured else g.hero
	if target!=foe.p: aim=foe.p.direction_to(target)
	foe.dir=aim

func _spawn(g):
	if foe!=null or g.enemies.size()>=g.MOB_LIMIT: return
	var perch=rules.perches[1 if g.hero.x<=g.CENTER.x else 0]
	var state=g.encounter_rng.state
	foe=g.spawn(2,Vector2(perch[0],perch[1]))
	g.encounter_rng.state=state
	foe.kite=true
	foe.r=int(rules.kite_radius)
	foe.hp=rules.hp
	foe.maxhp=rules.hp
	life=rules.life
	_kite_state("track",rules.track)
	_track(g)
	g.fx("ring",foe.p,g.GOLD,0.25,foe.r+13)
	g.play_fx("raise")

func _kite(g,dt):
	life=maxf(0.0,life-dt)
	if life<=0.000001 or foe.hp<=0:
		_retire()
		return
	if kite_phase=="track": _track(g)
	if kite_phase in ["track","lock"] and (foe.ice>0 or foe.get("bound_until",0.0)>g.elapsed): return
	kite_left=maxf(0.0,kite_left-dt)
	kite_progress=1.0-kite_left/kite_duration
	if kite_left>0.000001: return
	if kite_phase=="track":
		_kite_state("lock",rules.lock)
		g.play_fx("warning")
	elif kite_phase=="lock":
		_kite_state("spent",life)
		foe.lured=false
		lured=false
		for angle in rules.angles:
			g.projectile(foe.p,aim.rotated(angle)*rules.shot_speed)
			var shot=g.shots.back()
			shot.kite=true
			shot.t=rules.shot_life
		g.fx("pulse",foe.p,g.GOLD,0.22,35)
		g.play_fx("arrow")

func _circle(point) -> int:
	for i in mills.size():
		if mills[i].distance_squared_to(point)<=rules.radius*rules.radius: return i
	return -1

func width() -> float:
	return rules.width if owner<0 else rules.masks[owner].get("width",rules.width)

func _launch(g,side):
	lit[side]=false
	_destination=1-side
	start=mills[side]
	end=mills[_destination]
	p=start
	dir=start.direction_to(end)
	phase="wave"
	duration=rules.duration
	left=duration
	progress=0.0
	waves+=1
	owner=g.pair[1-g.hand]
	hits=0
	g.fx("ring",start,g.HUES[owner],0.28,rules.radius)
	g.play_fx("dash")

func cast(g) -> bool:
	# E can be queued on the very frame the hero steps into a circle.
	# Sample the new position, not the previous tick's automatic entry.
	if not active or phase!="idle": return false
	var side=_circle(g.hero)
	if side<0 or lit[side]: return false
	inside=side
	_launch(g,side)
	return true

func _eligible(g,e) -> bool:
	if e.hp<=0 or e.k>=g.BOSS or e.has("hare") or e.has("knot"): return false
	for old in _seen:
		if is_same(e,old): return false
	return true

func _strike(g,e,r):
	hits+=1
	_seen.append(e)
	if owner==g.CROW: g.chill(e,int(r.layers),owner,false)
	elif owner==g.FOX: g.fx("cut",e.p,g.HUES[owner],0.18,24)
	elif owner==g.WOLF: g.ignite(e,0,owner,false)
	g.burst(e.p,g.HUES[owner],4)
	g.damage(e,r.damage,false,owner)

func _jump(g,origin,r):
	var best=INF
	var other=null
	for e in g.enemies:
		if e.has("kite") or not _eligible(g,e): continue
		var distance=origin.distance_squared_to(e.p)
		if distance>=best or distance>r.jump*r.jump: continue
		best=distance
		other=e
	if other!=null:
		g.fx("bolt",origin,g.HUES[owner],0.22,1,other.p)
		_strike(g,other,r)

func _down(g,e):
	_kite_state("down",life)
	e.lured=false
	lured=false
	counters+=1
	notice="纸鸢妖坠地 · 趁易伤追击"
	notice_left=rules.notice
	g.fx("interrupt",e.p,g.MINT,0.32)
	g.burst(e.p,g.GOLD,8)
	g.impact_time=maxf(g.impact_time,0.04)
	g.play_fx("crack")

func _crossed(e,old) -> bool:
	# Sweep only the moving face, never the trailing wake.
	return (e.p-old).dot(dir)>=-e.r and (e.p-p).dot(dir)<=e.r and absf(e.p.y-p.y)<=width()+e.r

func _sweep(g,old):
	var r=rules.masks[owner]
	var limit=int(rules.limit)
	var before=hits
	# Reserve one contact while the kite is ahead. If it spawns after a
	# saturated wave took off, the front still interrupts without a 7th hit.
	if foe!=null and _eligible(g,foe) and (foe.p-old).dot(dir)>=-foe.r:
		if _crossed(foe,old):
			var e=foe
			var fell=kite_phase!="down"
			if fell: _down(g,e)
			if hits<limit:
				_strike(g,e,r)
				if owner==g.STAG and hits<limit: _jump(g,e.p,r)
			if fell and e.hp>0: e.weak=maxf(e.weak,rules.weak)
		else: limit-=1
	for e in g.enemies:
		if hits>=limit: break
		if e.has("kite") or not _eligible(g,e) or not _crossed(e,old): continue
		_strike(g,e,r)
		if owner==g.STAG and hits<limit: _jump(g,e.p,r)
	if hits>before: g.play_fx(r.cue)

func _advance(g,dt):
	var old=p
	left=maxf(0.0,left-dt)
	if left<=0.000001: left=0.0
	progress=1.0-left/duration
	p=start.lerp(end,progress)
	_sweep(g,old)
	if left>0: return
	lit[_destination]=true
	phase="idle"
	_seen.clear()
	g.fx("ring",end,g.MINT,0.30,rules.radius)
	g.play_fx("ready")

func tick(g,dt):
	if not active: return
	if notice_left>0:
		notice_left=maxf(0.0,notice_left-dt)
		if notice_left<=0: notice=""
	var due=false
	while index<rules.events.size() and g.elapsed+0.000001>=rules.events[index]:
		index+=1
		due=true
	if due: _spawn(g)
	var side=_circle(g.hero)
	# Entering early while the wave travels cannot queue a free reversal.
	if phase=="idle" and side>=0 and side!=inside and lit[side]: _launch(g,side)
	inside=side
	# A wave reaching the kite on its firing frame wins the interruption.
	if phase=="wave": _advance(g,dt)
	if foe!=null and not due: _kite(g,dt)
