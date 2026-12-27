extends RefCounted

static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/bamboo.json"))
var active=false
var phase="idle"
var source=Vector2.ZERO
var cover=Vector2.ZERO
var radius:float=rules.radius
var axis=Vector2.LEFT
var half_angle=0.0
var front=0.0
var left=0.0
var duration=0.0
var progress=0.0
var index=0
var foe=null
var owner=-1
var counters=0
var hits=0
var reason=""
var notice=""
var notice_left=0.0
var echoed=false
var _targets=[]
var _previous=Vector2.ZERO

func _place(turn):
	source=Vector2(rules.bush[0],rules.bush[1])
	cover=Vector2(rules.shelter[0],rules.shelter[1])
	if turn%2==1:
		source.x=2*rules.mirror_x-source.x
		cover.x=2*rules.mirror_x-cover.x
	axis=source.direction_to(cover)
	half_angle=asin(radius/source.distance_to(cover))

func _enter(state,seconds):
	phase=state
	duration=seconds
	left=seconds
	progress=0.0

func _retire():
	if foe!=null:
		foe.erase("bamboo_foe")
		if foe.hp>0: foe.hp=0
	foe=null
	_enter("idle",0.0)
	if index<rules.events.size(): _place(index)

func begin(enabled:bool):
	index=0
	_retire()
	active=enabled
	owner=-1
	counters=0
	hits=0
	front=0.0
	reason=""
	notice=""
	notice_left=0.0
	echoed=false
	_targets.clear()
	_previous=Vector2.ZERO

func _report(text):
	notice=text
	notice_left=rules.notice

func safe(point:Vector2) -> bool:
	if not active or source==point: return false
	# Segment contact includes the bush itself and the two tangent rays,
	# but excludes the region between the sound source and the bush.
	var foot=Geometry2D.get_closest_point_to_segment(cover,source,point)
	return foot.distance_to(cover)<=radius+0.0001

func _start(g):
	_place(index-1)
	front=0.0
	reason=""
	owner=-1
	hits=0
	echoed=false
	_enter("rustle",rules.rustle)
	g.fx("ring",source,g.GOLD,0.25,radius)
	g.play_fx("raise")

func _wave(g):
	var far=Vector2(maxf(source.x-g.FIELD.position.x,g.FIELD.end.x-source.x),
		maxf(source.y-g.FIELD.position.y,g.FIELD.end.y-source.y))
	_enter("wave",(far.length()+rules.width+g.PLAYER_RADIUS)/rules.speed)
	g.fx("ring",source,g.RED,0.22,radius)
	g.play_fx("warning")

func _expose(g):
	_enter("exposed",rules.exposed)
	if g.enemies.size()>=g.MOB_LIMIT: return
	var state=g.encounter_rng.state
	foe=g.spawn(3,source)
	g.encounter_rng.state=state
	foe.bamboo_foe=true
	foe.r=int(rules.foe_radius)
	foe.hp=rules.hp
	foe.maxhp=foe.hp
	foe.dir=source.direction_to(g.hero) if source!=g.hero else axis
	g.fx("ring",source,g.MINT,0.26,foe.r+12)
	g.burst(source,g.GOLD,7)

func defeat(_g,e):
	if foe==null or not is_same(foe,e) or e.hp>0: return
	_retire()
	_report("竹哨狸已击败")

func _eligible(g,e) -> bool:
	if e.hp<=0 or e.k>=g.BOSS or e.has("bamboo_foe") or e.has("knot") or e.has("hare") or g.fixed_caster(e): return false
	for prior in _targets:
		if is_same(e,prior): return false
	return true

func _collect(g,r):
	_targets.clear()
	for e in g.enemies:
		if not _eligible(g,e): continue
		var foot=source if g.hero==source else Geometry2D.get_closest_point_to_segment(e.p,g.hero,source)
		if e.p.distance_squared_to(foot)>(r.width+e.r)**2: continue
		var dist=g.hero.distance_squared_to(e.p)
		var slot=_targets.size()
		while slot>0 and dist<g.hero.distance_squared_to(_targets[slot-1].p): slot-=1
		if slot>=rules.limit: continue
		if _targets.size()>=rules.limit: _targets.pop_back()
		_targets.insert(slot,e)

func _jump(g,r):
	if owner!=g.STAG or _targets.size()>=rules.limit: return null
	var best=r.jump*r.jump
	var target=null
	for e in g.enemies:
		if not _eligible(g,e): continue
		var distance=source.distance_squared_to(e.p)
		if distance>best: continue
		best=distance
		target=e
	return target

func _strike(g,e,r,damage):
	match owner:
		g.CROW:
			g.chill(e,int(r.layers),owner,false)
			g.fx("frost_ring",e.p,g.HUES[owner],0.2,e.r+12)
		g.FOX:
			g.fx("cut",e.p,g.HUES[owner],0.19,30)
			if e.ice>0:
				e.ice=0
				damage+=r.shatter
				g.fx("frost_ring",e.p,g.WHITE,0.21,42)
		g.WOLF: g.ignite(e,0,owner,false)
	g.burst(e.p,g.HUES[owner],4)
	g.damage(e,damage*(rules.boost if reason=="via" else 1.0),false,owner)

func _counter(g,partner,kind):
	reason=kind
	counters+=1
	owner=partner
	_expose(g)
	var r=rules.masks[owner]
	var hue=g.HUES[owner]
	var goal=source
	_collect(g,r)
	var jump=_jump(g,r)
	match owner:
		g.CROW: g.fx("beam",g.hero,hue,0.24,r.width,goal)
		g.FOX: g.fx("sever",g.hero,hue,0.24,r.width,goal)
		g.WOLF: g.fx("fireline",g.hero,hue,0.28,r.width,goal)
		g.STAG: g.fx("bolt",g.hero,hue,0.23,1,goal)
	if reason=="shade": g.fx("ring",g.hero,g.MINT,0.28,radius)
	if reason=="via": g.fx("ring",cover,g.GOLD,0.3,radius)
	g.play_fx(r.cue)
	g.impact_time=maxf(g.impact_time,0.04)
	if foe!=null: _strike(g,foe,r,r.foe)
	for victim in _targets:
		if victim.hp<=0: continue
		hits+=1
		_strike(g,victim,r,r.damage)
	_targets.clear()
	if jump!=null and jump.hp>0:
		hits+=1
		g.fx("bolt",goal,hue,0.23,1,jump.p)
		_strike(g,jump,r,r.jump_damage)
	var label="竹影反击" if kind=="shade" else ("穿竹强击" if kind=="via" else "打断竹哨")
	_report(label+" · "+g.MASKS[owner]+r.tip)

func contact(g,mask:int,partner:int,via:bool) -> bool:
	if not active or phase!="rustle" or mask==partner or mask not in g.pair or partner not in g.pair: return false
	_counter(g,partner,"via" if via else "manual")
	return true

func _advance(g,previous):
	var old=front
	front=(duration-left)*rules.speed
	# Compare signed distances on both frames. A dash can move through the
	# whole crest between samples; crossing it spends this wave either way.
	var before=source.distance_to(previous)-old
	var after=source.distance_to(g.hero)-front
	var reach=rules.width+g.PLAYER_RADIUS
	if reason=="" and minf(before,after)<=reach and maxf(before,after)>=-reach:
		if safe(g.hero):
			_counter(g,g.pair[1-g.hand],"shade")
			return
		if g.dash>0 or g.invul>0:
			reason="dodge"
			_report("避开音波")
		else:
			reason="hit"
			g.hurt(rules.source,source-g.hero)
	if left<=0: _expose(g)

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
		due=true
	if phase=="idle":
		if due: _start(g)
		return
	left=maxf(0.0,left-dt)
	if left<0.000001: left=0.0
	progress=1.0-left/duration
	if phase=="wave":
		_advance(g,previous)
	elif left<=0:
		if phase=="rustle": _wave(g)
		else: _retire()
