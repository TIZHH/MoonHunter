extends RefCounted

const BASIC_SHOT=["p","v","mask","t"]
static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/forge_shift.json"))
var active=false
var safe=false
var lane=Rect2()
var hot=Rect2()
var targets:Array[Vector2]=[]
var radius:float=rules.radius
var hint=""
var partner=-1
var relayed=false
var hits=0
var cleared=0
var _event=-1
var _victims=[]

func begin():
	active=false
	safe=false
	lane=Rect2()
	hot=Rect2()
	targets.clear()
	hint=""
	partner=-1
	relayed=false
	hits=0
	cleared=0
	_event=-1
	_victims.clear()

func warn(g):
	var stage=g.stage
	if not g.valve.active or stage.id!=stage.FORGE or not stage.warning: return
	var i=stage.hazard_index
	# A valve wave keeps its original rules even if its runner couldn't spawn.
	if i<0 or i>=g.valve.rules.events.size() or g.valve.rules.events[i]: return
	if stage.rects.size()!=2 or i==_event: return
	begin()
	_event=i
	active=true
	for grate in stage.rects: targets.append(grate.get_center())
	hint="按住左键打铜闸关火"

func prompt(g):
	var sub=partner if safe else g.pair[1-g.hand]
	var effect=g.MASKS[sub]+rules.masks[sub].tip
	if not safe: return hint+"  ·  另一侧由"+effect
	if relayed: return hint
	if g.card_cd>0:
		if g.other_card_cd<=0: return effect+"  ·  站在青道，换面后按 E 再击"
		return effect+"  ·  青道免受炉火"
	return effect+"  ·  站在青道按 E 再击"

func ignite():
	# An unclaimed switch vanishes when the grate starts to burn.
	if active and not safe: begin()

func _current(g) -> bool:
	if not active or not g.valve.active or g.stage.id!=g.stage.FORGE: return false
	if g.stage.hazard_index!=_event or g.stage.rects.size()!=2: return false
	# Buffered E can land just before the stage tick clears an expired lane.
	var rule=g.stage.rules[g.stage.FORGE]
	return g.elapsed<rule.hazards[_event].at+rule.warning+rule.duration

func pick(a:Vector2,b:Vector2,pad:float=0.0) -> int:
	if not active or safe: return -1
	var reach=radius+maxf(pad,0.0)
	var which=-1
	var first=INF
	for i in targets.size():
		var at=0.0
		if a.distance_squared_to(targets[i])>reach*reach:
			if a==b: continue
			at=Geometry2D.segment_intersects_circle(a,b,targets[i],reach)
			if at<0: continue
		if at<first:
			first=at
			which=i
	return which

func hit(g,a:Vector2,b:Vector2,pad:float,reserve:int) -> bool:
	if not _current(g) or not g.stage.warning or reserve<0 or reserve>=rules.masks.size(): return false
	var which=pick(a,b,pad)
	if which<0: return false
	safe=true
	lane=g.stage.rects[which]
	hot=g.stage.rects[1-which]
	partner=reserve
	hint=g.MASKS[partner]+"转火"
	g.fx("ring",lane.get_center(),g.MINT,0.26,radius+16)
	g.burst(lane.get_center(),g.MINT,8)
	_strike(g)
	return true

func _inside(r:Rect2,p:Vector2) -> bool:
	# Match route_stages._inside, including the far edges of the playfield.
	return p.x>=r.position.x and p.x<=r.end.x and p.y>=r.position.y and p.y<=r.end.y

func can_relay(g) -> bool:
	return safe and not relayed and _current(g) and _inside(lane,g.hero)

func relay(g) -> bool:
	if not can_relay(g): return false
	relayed=true
	hint=g.MASKS[partner]+"再击  ·  青道免受炉火"
	_strike(g)
	return true

func _collect(g,origin):
	_victims.clear()
	# Lightning starts at the hot gate, then travels to the next nearest
	# enemy on that grate. Other partners prioritize distance to the gate.
	while _victims.size()<rules.limit:
		var best=INF
		var victim=null
		for e in g.enemies:
			if e.hp<=0 or e.k>=g.BOSS or e.has("hare") or e.has("knot") or not _inside(hot,e.p): continue
			var distance=origin.distance_squared_to(e.p)
			if distance>=best: continue
			var used=false
			for prior in _victims:
				if is_same(e,prior):
					used=true
					break
			if used: continue
			best=distance
			victim=e
		if victim==null: break
		_victims.append(victim)
		if partner==g.STAG: origin=victim.p
	# A live chain may finish on one charging foe outside the furnace.
	# This spends a normal slot and never starts another chain.
	if partner!=g.STAG or _victims.is_empty() or _victims.size()>=rules.limit: return
	var nearest=null
	var distance=rules.masks[partner].jump**2
	for e in g.enemies:
		if e.hp<=0 or e.k>=g.BOSS or e.has("hare") or e.windup<=0 or _inside(hot,e.p): continue
		var d=origin.distance_squared_to(e.p)
		if d>distance: continue
		nearest=e
		distance=d
	if nearest!=null: _victims.append(nearest)

func _sever(g,limit):
	# A shot may have triggered the gate inside update_shots. Leave recycling
	# to that loop so its remaining projectile references stay valid.
	for shot in g.shots:
		if cleared>=limit: break
		if shot.size()!=BASIC_SHOT.size() or not shot.has_all(BASIC_SHOT): continue
		if shot.mask!=-1 or shot.t<=0 or not _inside(hot,shot.p): continue
		shot.t=0
		cleared+=1
		g.fx("cut",shot.p,g.GOLD,0.19,24)

func _strike(g):
	hits=0
	cleared=0
	var r=rules.masks[partner]
	var hue=g.HUES[partner]
	var gate=hot.get_center()
	var top=Vector2(gate.x,hot.position.y)
	var bottom=Vector2(gate.x,hot.end.y)
	g.fx("bolt",lane.get_center(),hue,0.23,1,gate)
	match partner:
		g.CROW: g.fx("beam",bottom,hue,0.24,hot.size.x*0.5,top)
		g.FOX:
			g.fx("sever",bottom,hue,0.23,hot.size.x*0.5,top)
			_sever(g,r.intercepts)
		g.WOLF: g.fx("fireline",bottom,hue,0.28,hot.size.x*0.5,top)
		g.STAG: g.fx("bolt",bottom,hue,0.26,1,top)
	g.play_fx(r.cue)
	g.impact_time=maxf(g.impact_time,0.035)
	_collect(g,gate)
	var previous=gate
	# At most one ice/fire reaction per transfer, using the usual bounded
	# secondary effect. All gate damage is indirect and keeps its first owner.
	var react=true
	for victim in _victims:
		if victim.hp<=0: continue
		hits+=1
		var amount=r.damage
		match partner:
			g.CROW:
				var can_freeze=victim.burn>0 and victim.ice<=0 and victim.immune<=0
				g.chill(victim,int(r.layers),partner,react)
				if can_freeze: react=false
				g.fx("frost_ring",victim.p,hue,0.19,26)
			g.FOX: g.fx("cut",victim.p,hue,0.19,25)
			g.WOLF:
				var can_flare=victim.burn<=0 and victim.ice>0
				if victim.burn>0:
					amount+=r.bonus
					g.fx("pulse",victim.p,hue,0.2,32)
				g.ignite(victim,0,partner,react)
				if can_flare: react=false
			g.STAG:
				if victim.windup>0: g.interrupt_attack(victim,hue)
				g.fx("bolt",previous,hue,0.23,1,victim.p)
				previous=victim.p
		g.burst(victim.p,hue,4)
		g.damage(victim,amount,false,partner)
	_victims.clear()
