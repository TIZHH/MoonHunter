extends RefCounted

static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/honey.json"))
var active=false
var phase="idle"
var index=0
var foe=null
var source=Vector2.ZERO
var p=Vector2.ZERO
var target=Vector2.ZERO
var dir=Vector2.LEFT
var end=Vector2.ZERO
var radius:float=rules.radius
var left=0.0
var duration=0.0
var progress=0.0
var lured=false
var armed=false
var owner=-1
var victim=null
var reason=""
var counters=0
var hits=0
var hint=""
var notice=""
var notice_left=0.0
var _previous=Vector2.ZERO
var _travel=0.0
var _launch=Vector2.ZERO
var _targets=[]

func _enter(state,seconds,message):
	phase=state
	duration=seconds
	left=seconds
	progress=0.0
	hint=message

func _report(text):
	notice=text
	notice_left=rules.notice

func _retire():
	if foe!=null:
		foe.erase("beekeeper")
		if foe.hp>0: foe.hp=0
	foe=null
	victim=null
	armed=false
	lured=false
	_targets.clear()
	_enter("idle",0.0,"")

func begin(enabled:bool):
	_retire()
	active=enabled
	index=0
	source=Vector2.ZERO
	p=Vector2.ZERO
	target=Vector2.ZERO
	dir=Vector2.LEFT
	end=Vector2.ZERO
	owner=-1
	reason=""
	counters=0
	hits=0
	notice=""
	notice_left=0.0
	_previous=Vector2.ZERO
	_travel=0.0
	_launch=Vector2.ZERO

func marked() -> bool:
	return active and (phase=="warn" or phase=="chase")

func _aim(g):
	var bait=g.live_decoy()
	lured=bait!=null and bait.caught<g.decoy.capacity
	target=bait.p if lured else g.hero
	if p!=target: dir=p.direction_to(target)
	hint="假身引蜂 · 让开蜂群的去路" if lured else "花粉标记 · 手瞄命中敌人转移蜂群"
	if foe!=null: foe.dir=dir

func _spawn(g):
	if g.enemies.size()>=g.MOB_LIMIT: return
	var right=g.hero.x<g.CENTER.x or (g.hero.x==g.CENTER.x and index%2==1)
	dir=Vector2.LEFT if right else Vector2.RIGHT
	var room=g.FIELD.grow(-rules.keeper_radius)
	source=(g.hero-dir*rules.distance).clamp(room.position,room.end)
	var state=g.encounter_rng.state
	foe=g.spawn(0,source)
	g.encounter_rng.state=state
	foe.beekeeper=true
	foe.r=int(rules.keeper_radius)
	foe.hp=rules.hp
	foe.maxhp=rules.hp
	p=source+dir*rules.offset
	end=Vector2.ZERO
	owner=-1
	hits=0
	reason=""
	_travel=0.0
	_enter("warn",rules.warn,"")
	_aim(g)
	g.fx("ring",source,g.GOLD,0.27,foe.r+14)
	g.fx("ember",source,g.GOLD,0.2,0,p)
	g.play_fx("warning")

func defeat(_g,e):
	# The swarm is already loose. Preserve its mark and any committed return.
	if foe!=null and is_same(foe,e) and e.hp<=0: foe=null

func _turn(g,e,point,reserve,why):
	reason=why
	counters+=1
	owner=reserve
	victim=e
	target=point
	end=point
	_launch=p
	if p!=target: dir=p.direction_to(target)
	lured=false
	armed=false
	var time=clampf(p.distance_to(target)/rules.return_speed,rules.min_return,rules.max_return)
	var label="花粉已转移" if why=="manual" else ("聚风反吹" if why=="gust" else "追兵挡蜂")
	_enter("return",time,label+" · "+g.MASKS[owner]+g.post_shot.rules[owner].name+"准备")
	g.fx("ring",p,g.MINT,0.23,33)
	g.fx("ring",target,g.HUES[owner],0.28,40)
	g.burst(p,g.GOLD,6)
	g.play_fx("parry")

func transfer(g,e,reserve:int) -> bool:
	if not marked() or reserve not in g.pair or e==null or e.hp<=0 or e.k>=g.BOSS: return false
	if e.has("hare") or e.has("knot"): return false
	_turn(g,e,e.p,reserve,"manual")
	return true

func gust(g,origin:Vector2,reach:float,reserve:int) -> bool:
	if not marked() or reserve not in g.pair or origin.distance_to(p)>reach: return false
	_turn(g,foe,source,reserve,"gust")
	return true

func _lock(g):
	var reach=rules.dash_length
	for axis in 2:
		if absf(dir[axis])<0.00001: continue
		var edge=g.FIELD.end[axis] if dir[axis]>0 else g.FIELD.position[axis]
		reach=minf(reach,(edge-p[axis])/dir[axis])
	end=g.bound(p+dir*maxf(0.0,reach))
	_enter("lock",rules.lock,"蜂路锁定 · 横移避开或冲刺穿过")
	g.play_fx("raise")

func _miss(why,label):
	reason=why
	armed=false
	lured=false
	_enter("rest",rules.rest,"")
	_report(label)

func _fraction(start:Vector2,finish:Vector2,point:Vector2,reach:float) -> float:
	if start.distance_squared_to(point)<=reach*reach: return 0.0
	if start==finish: return INF
	var at=Geometry2D.segment_intersects_circle(start,finish,point,reach)
	return at if at>=0 else INF

func _sweep(g,old,previous):
	# Test the moving hunter in relative space. Only the first contact counts,
	# so enemies behind the hunter cannot undo an earlier collision.
	var first=_fraction(old-previous,p-g.hero,Vector2.ZERO,radius+g.PLAYER_RADIUS)
	var bait=g.live_decoy()
	var decoy=false
	if bait!=null and bait.caught<g.decoy.capacity:
		var at=_fraction(old,p,bait.p,g.decoy.catch_radius)
		if at!=INF and at<=first:
			first=at
			decoy=true
	var distance=old.distance_to(p)
	var skip=maxf(0.0,rules.arm_distance-_travel)
	_travel+=distance
	armed=_travel>=rules.arm_distance
	var caught=null
	if armed:
		var start=old.move_toward(p,skip)
		for e in g.enemies:
			if e.hp<=0 or e.k>=g.BOSS or e.has("beekeeper") or e.has("hare") or e.has("knot"): continue
			var at=_fraction(start,p,e.p,radius+e.r)
			if at==INF: continue
			var t=(skip+at*start.distance_to(p))/distance if distance>0 else 0.0
			if t<first:
				first=t
				caught=e
	if first==INF: return
	p=old.lerp(p,first)
	if caught!=null:
		_turn(g,caught,caught.p,g.pair[1-g.hand],"body")
	elif decoy:
		# Catching a swarm lights the decoy long enough for a dash follow-up,
		# even if E was pressed at the start of the warning.
		g.intercept_decoy(bait,old,bait.p)
		bait.t=maxf(bait.t,rules.bait_hold)
		_miss("bait","假身已收蜂 · 按空格冲刺引爆")
	elif g.dash>0 or g.invul>0:
		_miss("miss","避开蜂群")
	else:
		_miss("hit","蜂群散去")
		g.hurt(rules.source,-dir)

func _collect(g):
	_targets.clear()
	for e in g.enemies:
		if e.hp<=0 or e.k>=g.BOSS or e.has("hare") or e.has("knot"): continue
		var distance=p.distance_squared_to(e.p)
		if distance>(rules.blast+e.r)**2: continue
		var slot=_targets.size()
		while slot>0 and distance<p.distance_squared_to(_targets[slot-1].p): slot-=1
		if slot>=rules.limit: continue
		if _targets.size()>=rules.limit: _targets.pop_back()
		_targets.insert(slot,e)

func _burst(g):
	_enter("rest",rules.rest,"")
	g.fx("pulse",p,g.HUES[owner],0.3,rules.blast)
	g.burst(p,g.GOLD,10)
	g.play_fx("boom")
	g.impact_time=maxf(g.impact_time,0.04)
	g.honey_sting.release(g)
	_collect(g)
	for e in _targets:
		if e.hp<=0: continue
		hits+=1
		g.damage(e,rules.damage,false,owner)
	# A dead mark keeps its impact point. Limit the substitute aim to the
	# impact area instead of firing at an unrelated enemy across the arena.
	var priority=victim if victim!=null and victim.hp>0 else null
	if priority==null:
		for e in _targets:
			if e.hp>0:
				priority=e
				break
	if priority!=null: g.post_shot.fire(g,_launch,owner,priority)
	_targets.clear()
	victim=null
	var label="蜂爆命中 %d 名敌人"%hits if hits>0 else "目标已倒下 · 蜂群散去"
	if priority!=null: label+="  ·  "+g.MASKS[owner]+g.post_shot.rules[owner].name
	if g.honey_sting.hits>0: label+="  ·  蜂刺 × %d"%g.honey_sting.hits
	_report(label)

func _return(g):
	if victim!=null:
		target=victim.p
		if victim.hp<=0: victim=null
	end=target
	if p!=target: dir=p.direction_to(target)
	p=_launch.lerp(target,progress)
	if left<=0: _burst(g)

func tick(g,dt):
	if not active: return
	var previous=_previous
	_previous=g.hero
	notice_left=maxf(0.0,notice_left-dt)
	if notice_left<=0: notice=""
	if foe!=null and foe.hp<=0: defeat(g,foe)
	var due=false
	while index<rules.events.size() and g.elapsed+0.000001>=rules.events[index]:
		index+=1
		g.honey_sting.clear()
		due=true
	if phase=="idle":
		if due: _spawn(g)
		return
	var step=minf(left,dt)
	left=maxf(0.0,left-dt)
	if left<0.000001: left=0.0
	progress=1.0-left/duration
	if marked(): _aim(g)
	match phase:
		"warn":
			if left<=0: _enter("chase",rules.chase,hint)
		"chase","dash":
			var chasing=phase=="chase"
			var old=p
			var goal=target if chasing else end
			var speed=rules.bait_speed if lured else rules.speed
			p=p.move_toward(goal,step*(speed if chasing else rules.dash_speed))
			_sweep(g,old,previous)
			if left>0: return
			if phase=="chase": _lock(g)
			elif phase=="dash": _miss("miss","蜂群扑空")
		"lock":
			if left<=0:
				_enter("dash",maxf(0.00001,p.distance_to(end)/rules.dash_speed),"蜂群突进 · 让开直线")
				g.play_fx("arrow")
		"return": _return(g)
		"rest":
			if left<=0: _retire()
