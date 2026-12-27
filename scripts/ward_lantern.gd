extends RefCounted

const BASIC_SHOT=["p","v","mask","t"]
static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/ward_lantern.json"))
var count:int=0
var left:float=0.0
var owner:int=-1
var partner:int=-1
var steals:int=0
var blocks:int=0
var fired:int=0
var hits:int=0
var angle:float=0.0
var notice=""
var notice_left:float=0.0
var _epoch=0
var _caught=[]
var _targets=[]

func clear_lights():
	count=0
	left=0.0
	_caught.clear()

func new_ward():
	# Never combine a stray pellet from the last shield with the new escort.
	_epoch+=1

func reset():
	new_ward()
	clear_lights()
	owner=-1
	partner=-1
	steals=0
	blocks=0
	fired=0
	hits=0
	angle=0.0
	notice=""
	notice_left=0.0
	_targets.clear()

func _report(text):
	notice=text
	notice_left=rules.notice

func pos(g,i:int) -> Vector2:
	return g.hero+Vector2.from_angle(angle+i*PI)*rules.orbit

func _linked(h,e) -> bool:
	if not e.get("warded",false) or e.hp<=0: return false
	if e.p.distance_squared_to(h.foe.p)>h.WARD_RADIUS*h.WARD_RADIUS: return false
	for guard in h.links:
		if is_same(guard,e): return true
	return false

func contact(g,e,mask:int,reserve:int,volley:Dictionary) -> bool:
	var h=g.hunt
	if not g.free_build.active or not h.active() or h.foe.k!=h.PRIEST: return false
	if count>0 or h.ward<=0 or h.silence>0 or volley.get("lantern_done",false): return false
	if mask==reserve or mask not in g.pair or reserve not in g.pair or not _linked(h,e): return false
	# The first guard only needs to have been linked at contact. Its death
	# before another pellet lands must not invalidate the same volley.
	if volley.get("lantern_epoch",-1)!=_epoch:
		volley.lantern_epoch=_epoch
		volley.lantern_guard=e
		volley.lantern_owner=mask
		volley.lantern_partner=reserve
		g.fx("ring",e.p,g.GOLD,0.18,e.r+8)
		return false
	if mask!=volley.lantern_owner or reserve!=volley.lantern_partner or is_same(e,volley.lantern_guard): return false
	volley.lantern_done=true
	var first=volley.lantern_guard.p
	volley.erase("lantern_guard")
	h.ward=0.0
	h.unlink()
	owner=mask
	partner=reserve
	steals+=1
	count=2
	left=rules.duration
	angle=g.hero.direction_to(h.foe.p).angle()+PI*0.5
	g.fx("bolt",first,g.GOLD,0.27,1,pos(g,0))
	g.fx("bolt",e.p,g.GOLD,0.27,1,pos(g,1))
	g.fx("ring",g.hero,g.MINT,0.28,rules.radius)
	g.burst(h.foe.p,g.GOLD,8)
	g.play_fx("lantern")
	_report("夺灯 · 挡弹或按 E 反击")
	return true

func tick(g,dt):
	notice_left=maxf(0.0,notice_left-dt)
	if notice_left<=0: notice=""
	if count<=0: return
	if not g.hunt.active():
		clear_lights()
		return
	angle=fposmod(angle+dt*rules.speed,TAU)
	left=maxf(0.0,left-dt)
	if left<=0.000001:
		for i in count: g.burst(pos(g,i),g.GOLD,4)
		clear_lights()
		_report("灯火消散")

func block(g,shot,start:Vector2,end:Vector2) -> bool:
	if count<=0 or not g.hunt.active(): return false
	if shot.size()!=BASIC_SHOT.size() or not shot.has_all(BASIC_SHOT): return false
	if shot.mask!=-1 or shot.t<=0: return false
	for prior in _caught:
		if is_same(prior,shot): return false
	var foot=start if start==end else Geometry2D.get_closest_point_to_segment(g.hero,start,end)
	if foot.distance_squared_to(g.hero)>rules.radius**2: return false
	# Preserve the actual angle of the remaining lamp, even when lamp 0
	# intercepted. The combat shot loop owns removal of the spent projectile.
	var i=1 if count==2 and pos(g,1).distance_squared_to(foot)<pos(g,0).distance_squared_to(foot) else 0
	var origin=pos(g,i)
	count-=1
	blocks+=1
	if count>0:
		_caught.append(shot)
		if i==0: angle=fposmod(angle+PI,TAU)
	else:
		clear_lights()
	g.fx("bolt",origin,g.GOLD,0.19,1,foot)
	g.fx("ring",foot,g.MINT,0.2,20)
	g.burst(foot,g.GOLD,5)
	g.play_fx("parry")
	_report("灯火挡弹 · 还剩一盏" if count else "灯火挡弹 · 双灯已尽")
	return true

func _eligible(g,e) -> bool:
	if e.hp<=0 or e.k>=g.BOSS or e.has("knot") or e.has("hare") or g.fixed_caster(e): return false
	for prior in _targets:
		if is_same(prior,e): return false
	return true

func _collect(g,goal,r):
	_targets.clear()
	# The two paths share one target list. Keep the nearest contacts first
	# and reserve a separate guaranteed impact for the priest.
	for e in g.enemies:
		if not _eligible(g,e): continue
		for i in count:
			var start=pos(g,i)
			var foot=start if start==goal else Geometry2D.get_closest_point_to_segment(e.p,start,goal)
			if foot.distance_squared_to(e.p)>(r.width+e.r)**2: continue
			var dist=g.hero.distance_squared_to(e.p)
			var slot=_targets.size()
			while slot>0 and dist<g.hero.distance_squared_to(_targets[slot-1].p): slot-=1
			if slot<rules.limit:
				if _targets.size()>=rules.limit: _targets.pop_back()
				_targets.insert(slot,e)
			break

func _jump_target(g,goal,r):
	if partner!=g.STAG or _targets.size()>=rules.limit: return null
	var best=r.jump*r.jump
	var victim=null
	for e in g.enemies:
		if not _eligible(g,e): continue
		var distance=goal.distance_squared_to(e.p)
		if distance>best: continue
		best=distance
		victim=e
	return victim

func _strike(g,e,r,amount):
	if e.hp<=0: return
	match partner:
		g.CROW:
			g.chill(e,int(r.layers),partner,false)
			g.fx("frost_ring",e.p,g.HUES[partner],0.21,28)
		g.FOX:
			g.fx("cut",e.p,g.HUES[partner],0.2,32)
			if e.ice>0:
				e.ice=0
				amount+=r.shatter
				g.fx("frost_ring",e.p,g.WHITE,0.21,39)
		g.WOLF: g.ignite(e,0,partner,false)
	g.burst(e.p,g.HUES[partner],5)
	g.damage(e,amount,false,partner)

func cast(g) -> bool:
	var h=g.hunt
	if count<=0 or not h.active() or h.foe.k!=h.PRIEST: return false
	var priest=h.foe
	var goal=priest.p
	var r=rules.masks[partner]
	var color=g.HUES[partner]
	var lamps=count
	_collect(g,goal,r)
	var jump=_jump_target(g,goal,r)
	for i in lamps:
		var origin=pos(g,i)
		match partner:
			g.CROW: g.fx("beam",origin,color,0.23,r.width,goal)
			g.FOX: g.fx("sever",origin,color,0.23,r.width,goal)
			g.WOLF: g.fx("fireline",origin,color,0.26,r.width,goal)
			g.STAG: g.fx("bolt",origin,color,0.26,1,goal)
		g.fx("ember",origin,g.GOLD,0.2,0,goal)
	# Commit the cast before any chill, kill or fuse can reset the shield.
	clear_lights()
	hits=0
	fired+=1
	g.play_fx(r.cue)
	g.impact_time=maxf(g.impact_time,0.04)
	_strike(g,priest,r,r.priest*lamps)
	for e in _targets:
		if e.hp<=0: continue
		hits+=1
		_strike(g,e,r,r.damage)
	_targets.clear()
	if jump!=null and jump.hp>0:
		hits+=1
		g.fx("bolt",goal,color,0.21,1,jump.p)
		_strike(g,jump,r,r.jump_damage)
	var result="穿透 %d 敌"%hits if hits else "命中祭司"
	_report(g.MASKS[partner]+"反击 · "+("双灯" if lamps==2 else "单灯")+result)
	return true
