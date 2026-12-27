extends RefCounted

static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/fire_cart.json"))
var active=false
var phase="idle"
var index=0
var foe=null
var start=Vector2.ZERO
var end=Vector2.ZERO
var p=Vector2.ZERO
var dir=Vector2.RIGHT
var duration=0.0
var left=0.0
var progress=0.0
var turning=0.0
var marks=0
var hold=0.0
var owner=-1
var counters=0
var misses=0
var hits=0
var notice=""
var notice_left=0.0
var _pending=false
var _deployed=0
var _escorts=[]
var _seen=[]

func _enter(state,seconds):
	phase=state
	duration=seconds
	left=seconds
	progress=0.0

func _release_escorts():
	for e in _escorts: e.erase("cart_escort")
	_escorts.clear()

func _detach():
	if foe!=null:
		foe.erase("fire_cart")
		if foe.hp>0: foe.hp=0
	foe=null
	_pending=false
	_release_escorts()

func begin(enabled:bool):
	_detach()
	_enter("idle",0.0)
	active=enabled
	index=0
	start=Vector2.ZERO
	end=Vector2.ZERO
	p=Vector2.ZERO
	dir=Vector2.RIGHT
	turning=0.0
	marks=0
	hold=0.0
	owner=-1
	counters=0
	misses=0
	hits=0
	notice=""
	notice_left=0.0
	_deployed=0
	_seen.clear()

func _report(text):
	notice=text
	notice_left=rules.notice

func _spawn(g,kind,pos):
	var state=g.encounter_rng.state
	var enemy=g.spawn(kind,pos)
	g.encounter_rng.state=state
	return enemy

func _launch(g):
	if g.enemies.size()>=g.MOB_LIMIT: return
	dir=Vector2.RIGHT if index%2==1 else Vector2.LEFT
	var x1=g.FIELD.position.x+rules.inset
	var x2=g.FIELD.end.x-rules.inset
	start=Vector2(x1 if dir.x>0 else x2,g.CENTER.y+rules.lanes[index-1])
	end=Vector2(x2 if dir.x>0 else x1,start.y)
	p=start
	foe=_spawn(g,3,p)
	foe.fire_cart=true
	foe.r=int(rules.radius)
	foe.dir=dir
	foe.hp=rules.hp
	foe.maxhp=rules.hp
	marks=0
	hold=0.0
	hits=0
	owner=-1
	_deployed=0
	notice=""
	notice_left=0.0
	_enter("delivery",rules.duration)
	g.fx("ring",p,g.GOLD,0.26,foe.r+16)
	g.play_fx("raise")

func blocking(point:Vector2) -> bool:
	if phase!="delivery": return false
	var ahead=(point-p).dot(dir)
	return ahead>=0 and ahead<=rules.front and absf(point.y-p.y)<=rules.side

func width() -> float:
	return rules.width if owner<0 else rules.masks[owner].get("width",rules.width)

func _valid(e) -> bool:
	return foe!=null and is_same(foe,e) and foe.hp>0 and not _pending

func touch(g,e,_mask) -> bool:
	if not _valid(e): return false
	marks+=1
	g.fx("ring",p,g.MINT,0.18,foe.r+marks*4)
	if marks<rules.marks:
		g.play_fx("pluck")
		return false
	# This callback runs before weapon damage. Let that hit finish normally,
	# including a real killing blow; commit the reserve before a possible Q.
	owner=g.pair[1-g.hand]
	_pending=true
	return true

func gust(g,e,_mask) -> bool:
	if not _valid(e): return false
	_take(g,"聚风")
	return true

func defeat(g,e,_mask):
	if foe!=null and is_same(foe,e) and e.hp<=0: _take(g,"击破")

func _take(g,reason):
	if owner<0: owner=g.pair[1-g.hand]
	# Never resize enemies in a pull or damage callback. Zero HP prevents
	# further hits until combat drops the old body at the end of the frame.
	_detach()
	counters+=1
	dir=-dir
	turning=rules.turn
	_enter("return",p.distance_to(start)/rules.speed)
	_report(reason+" · "+g.MASKS[owner]+"接管")
	g.fx("ring",p,g.HUES[owner],0.25,width()+14)
	g.burst(p,g.HUES[owner],9)
	g.impact_time=maxf(g.impact_time,0.035)
	g.play_fx("parry")

func _escort(g,dt):
	# Only deploy a follower after there is actual deck behind the cart.
	# Interception before either milestone prevents the extra spawn.
	while _deployed<rules.escort_gaps.size() and p.distance_to(start)>=rules.escort_gaps[_deployed]:
		var gap=rules.escort_gaps[_deployed]
		_deployed+=1
		if g.enemies.size()>=g.MOB_LIMIT: continue
		var follower=_spawn(g,0,start)
		follower.cart_escort=gap
		follower.dir=dir
		_escorts.append(follower)
	for i in range(_escorts.size()-1,-1,-1):
		var e=_escorts[i]
		if e.hp<=0 or e.p.distance_to(g.hero)<=rules.escort_release:
			e.erase("cart_escort")
			_escorts.remove_at(i)
		elif e.ice<=0 and e.get("bound_until",0.0)<=g.elapsed:
			e.p=e.p.move_toward(p-dir*e.cart_escort,start.distance_to(end)*dt/rules.duration)

func _deliver(g):
	_detach()
	_enter("idle",0.0)
	misses+=1
	g.fx("ring",end,g.RED,0.35,56)
	g.play_fx("warning")
	var count=0
	for offset in rules.reinforcements:
		if g.enemies.size()>=g.MOB_LIMIT: break
		_spawn(g,0,end+Vector2.DOWN*offset)
		count+=1
	_report("送达烽台 · 追兵增援" if count>0 else "送达烽台")

func _eligible(g,e) -> bool:
	if e.hp<=0 or e.k>=g.BOSS or e.has("knot") or e.has("hare"): return false
	for victim in _seen:
		if is_same(victim,e): return false
	return true

func _strike(g,e,r):
	_seen.append(e)
	hits+=1
	if owner==g.CROW: g.chill(e,int(r.layers),owner,false)
	elif owner==g.WOLF: g.ignite(e,0,owner,false)
	elif owner==g.FOX: g.fx("cut",e.p,g.HUES[owner],0.18,24)
	g.burst(e.p,g.HUES[owner],4)
	g.damage(e,r.damage,false,owner)

func _jump(g,origin,r):
	var best=INF
	var target=null
	for e in g.enemies:
		if not _eligible(g,e): continue
		var distance=origin.distance_squared_to(e.p)
		if distance>=best or distance>r.jump*r.jump: continue
		best=distance
		target=e
	if target!=null:
		g.fx("bolt",origin,g.HUES[owner],0.22,1,target.p)
		_strike(g,target,r)

func _roll(g,dt):
	# Show the new pilot and swept lane before the wagon accelerates.
	if turning>0:
		var delay=minf(dt,turning)
		turning-=delay
		dt-=delay
		if turning<=0: g.play_fx("dash")
		if dt<=0: return
	var old=p
	p=p.move_toward(start,dt*rules.speed)
	left=p.distance_to(start)/rules.speed
	progress=1.0-left/duration if duration>0 else 1.0
	var r=rules.masks[owner]
	var before=hits
	for e in g.enemies:
		if hits>=rules.limit: break
		if not _eligible(g,e): continue
		var foot=p if old==p else Geometry2D.get_closest_point_to_segment(e.p,old,p)
		if foot.distance_to(e.p)>width()+e.r: continue
		var point=e.p
		_strike(g,e,r)
		if owner==g.STAG and hits<rules.limit: _jump(g,point,r)
	if hits>before: g.play_fx(r.cue)
	if p!=start: return
	_seen.clear()
	_enter("idle",0.0)
	g.fx("ring",p,g.HUES[owner],0.23,width())
	_report(g.MASKS[owner]+"反冲 · 命中 "+str(hits)+" 敌" if hits>0 else "运火中断 · 烽台没有增援")

func tick(g,dt):
	if not active: return
	if notice_left>0:
		notice_left=maxf(0,notice_left-dt)
		if notice_left<=0: notice=""
	var due=false
	while index<rules.events.size() and g.elapsed+0.000001>=rules.events[index]:
		index+=1
		due=true
	if phase=="idle":
		if due: _launch(g)
		return
	if phase=="return":
		_roll(g,dt)
		return
	if foe.hp<=0 or _pending:
		_take(g,"击破" if foe.hp<=0 else "三击")
		return
	if blocking(g.hero):
		hold=minf(rules.hold,hold+dt)
		if hold+0.000001>=rules.hold:
			_take(g,"拦车")
			return
	else:
		hold=0.0
		if foe.ice<=0 and foe.get("bound_until",0.0)<=g.elapsed:
			left=maxf(0.0,left-dt)
			if left<0.000001: left=0.0
			progress=1.0-left/duration
			p=start.lerp(end,progress)
	foe.p=p
	_escort(g,dt)
	if left<=0: _deliver(g)
