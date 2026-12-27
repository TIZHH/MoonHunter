extends RefCounted

static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/coil_guard.json"))
var active=false
var attempted=false
var foe=null
var phase="idle"
var friendly=false
var p=Vector2.ZERO
var dir=Vector2.RIGHT
var end=Vector2.ZERO
var lured=false
var owner=-1
var duration=0.0
var left=0.0
var progress=0.0
var hint=""
var shots_fired=0
var discharges=0
var seen=[]

func begin(enabled:bool):
	if foe!=null: foe.hp=0
	_retire()
	active=enabled
	attempted=false
	p=Vector2.ZERO
	dir=Vector2.RIGHT
	end=Vector2.ZERO
	owner=-1
	shots_fired=0
	discharges=0

func _enter(state,seconds,message):
	phase=state
	duration=seconds
	left=seconds
	progress=0.0
	hint=message

func _retire():
	if friendly and foe!=null: foe.hp=0
	foe=null
	friendly=false
	lured=false
	seen.clear()
	_enter("idle",0.0,"")

func spawn(g):
	var wire=g.wire
	if not active or attempted or wire.bell or wire.index!=rules.index: return
	attempted=true
	if g.enemies.size()>=g.MOB_LIMIT or wire.foe==null: return
	p=wire.a.lerp(wire.b,rules.start)
	dir=wire.a.direction_to(wire.b)
	end=wire.b
	var state=g.encounter_rng.state
	foe=g.spawn(0,p)
	g.encounter_rng.state=state
	foe.coil=true
	foe.r=int(rules.radius)
	foe.hp=rules.hp
	foe.maxhp=foe.hp
	foe.speed=rules.speed
	foe.dir=dir
	_enter("march",wire.rules.warning,"甲卫沿线蓄雷 · 等通电再横穿")
	g.fx("ring",p,g.GOLD,0.28,38)

func anchored(e) -> bool:
	return foe!=null and is_same(e,foe) and (phase=="march" or phase=="charge" or phase=="aim")

func absorb(e,amount) -> float:
	if e.get("coil_ally",false): return 0.0
	if is_same(e,foe) and (phase=="march" or phase=="charge"): return amount*rules.shield
	return amount

func defeat(_g,e):
	if is_same(e,foe) and e.hp<=0: _retire()

func counter(g,a,b,mask) -> bool:
	if not active or foe==null or foe.hp<=0 or phase not in ["march","charge"]: return false
	var wire=g.wire
	if wire.bell or wire.index!=rules.index or wire.phase!="return": return false
	var foot=Geometry2D.get_closest_point_to_segment(foe.p,a,b)
	if foe.p.distance_to(foot)>wire.rules.half_width+foe.r: return false
	# Detach before the wire scans enemies. Existing references must neither
	# kill this ally nor detonate a stored fuse when it retires.
	g.enemies.erase(foe)
	friendly=true
	foe.coil_ally=true
	foe.burn=0.0
	foe.gen=0
	foe.mark=0.0
	foe.ice=0.0
	foe.frost=0
	foe.hurt=0.0
	foe.push=Vector2.ZERO
	p=foe.p
	end=p
	owner=mask if mask>=0 else g.current()
	_enter("friendly",rules.friendly.duration,"甲卫倒戈 · 正在放电")
	g.fx("ring",p,g.MINT,0.28,54)
	g.fx("note",p+Vector2.UP*31,g.MINT,0.72,0,Vector2.ZERO,0,0,"过载倒戈")
	return true

func _pulse(g):
	discharges+=1
	var rule=rules.friendly
	var count=0
	for i in int(rule.limit):
		var victim=null
		var best=rule.reach*rule.reach
		for e in g.enemies:
			if e.hp<=0 or e.k>=g.BOSS or e.has("wirer") or e.has("hare") or e.has("knot"): continue
			if e in seen: continue
			var distance=p.distance_squared_to(e.p)
			if distance<best or (distance==best and victim==null):
				victim=e
				best=distance
		if victim==null: break
		seen.append(victim)
		if count==0:
			end=victim.p
			if p!=end: dir=p.direction_to(end)
			foe.dir=dir
		count+=1
		g.fx("bolt",p,g.MINT,0.21,1,victim.p)
		g.fx("ring",victim.p,g.MINT,0.18,22)
		g.damage(victim,rule.damage,false,owner)
	g.fx("pulse",p,g.MINT,0.21,38)
	if count>0: g.play_fx("zap")

func _aim(g):
	var bait=g.live_decoy()
	lured=bait!=null
	foe.lured=lured
	var target=bait.p if lured else g.hero
	dir=p.direction_to(g.CENTER) if p.is_equal_approx(target) else p.direction_to(target)
	if dir==Vector2.ZERO: dir=Vector2.LEFT
	foe.dir=dir
	var reach=INF
	for axis in 2:
		if absf(dir[axis])<0.00001: continue
		var edge=g.FIELD.end[axis] if dir[axis]>0 else g.FIELD.position[axis]
		reach=minf(reach,(edge-p[axis])/dir[axis])
	end=p+dir*reach
	_enter("aim",rules.aim,"假身引走重弹 · 远离弹道" if lured else "重弹锁定 · 侧移或弹反")
	g.fx("ring",p,g.GOLD,0.21,38)
	g.play_fx("warning")

func _rest(message):
	lured=false
	foe.lured=false
	_enter("rest",rules.rest,message)

func _follow_wire(g):
	var wire=g.wire
	if wire.index!=rules.index or wire.foe==null or wire.foe.hp<=0 or wire.foe.ice>0 or wire.countered:
		_rest("电索已断 · 甲卫蓄雷中止")
		return
	if wire.phase=="rest" and phase=="charge":
		_aim(g)
		return
	if wire.phase not in ["warning","live"]:
		_rest("电索已断 · 甲卫蓄雷中止")
		return
	if wire.phase=="live" and phase=="march":
		_enter("charge",wire.rules.live,"通电了 · 横穿电索让甲卫倒戈")
	left=wire.left
	progress=wire.progress
	if foe.ice>0 or foe.get("bound_until",0)>g.elapsed: return
	var fraction=lerpf(rules.start,rules.socket,progress) if phase=="march" else lerpf(rules.socket,rules.finish,progress)
	p=wire.a.lerp(wire.b,fraction)
	foe.p=p

func tick(g,dt):
	if not active or foe==null: return
	if foe.hp<=0:
		_retire()
		return
	p=foe.p
	if phase=="march" or phase=="charge":
		_follow_wire(g)
		return
	if phase=="chase": return
	if phase=="aim" and (foe.ice>0 or foe.get("bound_until",0)>g.elapsed): return
	left=maxf(0.0,left-dt)
	progress=1.0-left/duration
	if phase=="friendly":
		# Each pulse may hit two new enemies. Even a long frame cannot exceed
		# the fixed cast count, and the first pulse follows the wire damage.
		while discharges<rules.friendly.pulses and progress*rules.friendly.pulses>=discharges+0.5:
			_pulse(g)
		if left<=0.000001:
			g.fx("ring",p,g.MINT,0.24,36)
			_retire()
	elif left<=0.000001:
		if phase=="aim":
			_rest("")
			shots_fired+=1
			g.projectile(p,dir*rules.shot_speed)
			g.shots.back().heavy_coil=true
			g.shots.back().coil_origin=p
			g.fx("pulse",p,g.GOLD,0.18,33)
			g.play_fx("thud")
		elif phase=="rest":
			_enter("chase",0.0,"")

func enemy(g,e,_dt) -> bool:
	if not is_same(e,foe): return false
	if phase=="chase":
		var bait=g.live_decoy()
		var target=bait.p if bait!=null else g.hero
		if not e.p.is_equal_approx(target): dir=e.p.direction_to(target)
		e.dir=dir
		return false
	if anchored(e): e.push=Vector2.ZERO
	return true
