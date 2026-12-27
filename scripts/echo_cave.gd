extends RefCounted

static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/echo_cave.json"))
var active=false
var pillar=Vector2.ZERO
var foe=null
var phase="idle"
var p=Vector2.ZERO
var dir=Vector2.LEFT
var end=Vector2.ZERO
var target=Vector2.ZERO
var radius:float=rules.radius
var width=0.0
var aligned=false
var lured=false
var progress=0.0
var left=0.0
var duration=0.0
var reflections=0
var owner=-1
var hint=""
var index=0
var source=Vector2.ZERO
var seen=[]

func begin(g,enabled:bool):
	_clear()
	active=enabled
	index=0
	reflections=0
	width=radius+g.PLAYER_RADIUS
	pillar=g.CENTER+Vector2(rules.pillar[0],rules.pillar[1])

func _enter(state,seconds):
	phase=state
	left=seconds
	duration=seconds
	progress=0.0

func _clear():
	if foe!=null: foe.hp=0
	foe=null
	_enter("idle",0.0)
	p=Vector2.ZERO
	dir=Vector2.LEFT
	end=Vector2.ZERO
	target=Vector2.ZERO
	source=Vector2.ZERO
	aligned=false
	lured=false
	owner=-1
	hint=""
	seen.clear()

func _spawn(g,event):
	source=g.CENTER+Vector2(event[1],event[2])
	var state=g.encounter_rng.state
	foe=g.spawn(0,source)
	g.encounter_rng.state=state
	foe.chime=true
	foe.r=int(rules.bat_radius)
	foe.hp=rules.hp
	foe.maxhp=foe.hp
	foe.speed=0
	p=source
	_enter("track",rules.track)
	_aim(g)
	g.fx("ring",p,g.GOLD,0.27,36)
	g.play_fx("warning")

func enemy(_g,e,_dt):
	if not is_same(e,foe): return
	e.p=source
	e.push=Vector2.ZERO
	e.dir=-dir if phase=="return" else dir

func defeat(_g,e):
	if is_same(e,foe) and e.hp<=0: _clear()

func _aim(g):
	var bait=g.live_decoy()
	lured=bait!=null
	target=bait.p if lured else g.hero
	if not p.is_equal_approx(target): dir=p.direction_to(target)
	foe.dir=dir
	# Clip the warning to the first point of contact, not the pillar centre.
	var offset=pillar-p
	var along=offset.dot(dir)
	var side=absf(offset.cross(dir))
	var combined=rules.pillar_radius+radius
	aligned=along>0 and side<=combined
	if aligned:
		end=p+dir*(along-sqrt(maxf(0,combined*combined-side*side)))
	else:
		var reach=INF
		for axis in 2:
			if absf(dir[axis])<0.00001: continue
			var edge=g.FIELD.end[axis] if dir[axis]>0 else g.FIELD.position[axis]
			reach=minf(reach,(edge-p[axis])/dir[axis])
		end=p+dir*reach
	if lured: hint="假身引声 · 让声波先撞石柱"
	elif aligned: hint="声路对准石柱 · 躲在柱后"
	else: hint="鸣钟蝠瞄准 · 绕到石柱背后"

func parry(g,origin,facing,move,beam_end=null) -> bool:
	if not active or phase!="fly" or foe==null or foe.hp<=0: return false
	if beam_end!=null:
		if not g.on_surge(origin,beam_end,p): return false
	elif not g.in_technique(move,origin,facing,p): return false
	g.parries+=1
	_reflect(g,g.FOX,"赤狐弹反")
	return true

func _reflect(g,mask,text):
	owner=mask
	reflections+=1
	end=source
	dir=-dir
	_enter("return",p.distance_to(end)/rules.return_speed)
	hint="回声穿敌 · 追击鸣钟蝠"
	g.fx("ring",p,g.MINT,0.24,48)
	g.fx("note",p,g.GOLD,0.64,0,Vector2.ZERO,0,0,text)
	g.burst(p,g.MINT,8)
	g.impact_time=maxf(g.impact_time,0.045)
	g.play_fx("parry")

func _outbound(g,start):
	if g.intercept_decoy(g.live_decoy(),start,p):
		hint="假身收下声波"
	elif g.dash<=0 and g.invul<=0 and _touches(start,g.hero,width):
		g.hurt(rules.source,-dir)
		hint="声波命中 · 下次绕到柱后"
	elif left>0:
		return
	elif aligned:
		_reflect(g,g.current(),"撞柱反射")
		return
	else:
		hint=""
	_enter("rest",rules.rest)

func _touches(start,point,reach):
	var foot=p if start==p else Geometry2D.get_closest_point_to_segment(point,start,p)
	return foot.distance_squared_to(point)<=reach*reach

func _returning(g,start):
	# The wave can still shatter armour after exhausting its damage budget.
	var brute=g.brute
	if brute.foe!=null and not brute.broken and _touches(start,brute.foe.p,radius+brute.foe.r):
		brute.echo(g,brute.foe,owner)
	# The bat has its own reserved impact. Piercing is indirect and bounded.
	for e in g.enemies:
		if seen.size()>=rules.pierce_limit: break
		if e.hp<=0 or is_same(e,foe) or e.k>=g.BOSS or e.has("hare") or e.has("knot"): continue
		if not _touches(start,e.p,radius+e.r) or seen.has(e): continue
		seen.append(e)
		g.fx("ring",e.p,g.MINT,0.14,19)
		g.damage(e,rules.pierce_damage,false,owner)
		if foe==null: return
	if left>0: return
	_enter("stun",rules.stun)
	hint="鸣钟蝠眩晕 · 趁易伤追击"
	g.fx("pulse",p,g.MINT,0.3,52)
	g.fx("note",p,g.GOLD,0.66,0,Vector2.ZERO,0,0,"震晕")
	g.play_fx("crack")
	g.impact_time=maxf(g.impact_time,0.045)
	g.damage(foe,rules.damage,false,owner)
	if foe!=null: foe.weak=maxf(foe.weak,rules.stun)

func tick(g,dt):
	if not active: return
	if foe!=null and foe.hp<=0: _clear()
	while index<rules.events.size() and g.elapsed>=rules.events[index][0]:
		var event=rules.events[index]
		index+=1
		if foe==null and g.enemies.size()<g.MOB_LIMIT:
			_spawn(g,event)
			return
	if foe==null: return
	if phase=="track" or phase=="lock":
		if foe.ice>0 or foe.get("bound_until",0)>g.elapsed: return
		if phase=="track": _aim(g)
	left=maxf(0,left-dt)
	progress=1.0-left/duration if duration>0 else 1.0
	if phase=="fly" or phase=="return":
		var start=p
		var speed=rules.speed if phase=="fly" else rules.return_speed
		p=end if left<=0 else p.move_toward(end,speed*dt)
		if phase=="fly": _outbound(g,start)
		else: _returning(g,start)
	elif left<=0:
		match phase:
			"track":
				_enter("lock",rules.lock)
				hint="声波已锁定 · 留在柱后" if aligned else "声波已锁定 · 侧移或用赤狐弹反"
				g.fx("ring",p,g.GOLD,0.18,28)
			"lock":
				_enter("fly",p.distance_to(end)/rules.speed)
				g.play_fx("warning")
			"stun","rest":
				g.fx("ring",foe.p,g.MINT,0.18,24)
				_clear()
