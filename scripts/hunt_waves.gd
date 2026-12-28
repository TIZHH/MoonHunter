extends RefCounted

static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/hunt_waves.json"))
var _batch=0
var _cursor=0
var _alive=[0,0,0,0]
var _rng=RandomNumberGenerator.new()

func _round(g):
	return rules.rounds[clampi(g.free_build.round_index(),0,rules.rounds.size()-1)]

func begin(g):
	_batch=0
	_cursor=0
	_alive.fill(0)
	# Previewing a name or retrying a wave must not advance encounter rolls.
	_rng.seed=g.hunt_seed*31+g.free_build.round_index()+g.free_build.cycle*17

func title(g) -> String:
	return _round(g).name

func cycle_scale(g) -> float:
	if not g.free_build.active: return 1.0
	var multiplier=1.0+rules.cycle_factor*g.free_build.cycle
	return multiplier*multiplier

func health_scale(g) -> float:
	if not g.free_build.active: return 1.0
	return _round(g).health*cycle_scale(g)

func _free(g,point:Vector2,kind:int) -> bool:
	for e in g.enemies:
		if e.hp<=0: continue
		var gap=rules.armor_spacing if kind==3 and e.k==3 else rules.spacing
		if point.distance_squared_to(e.p)<gap*gap: return false
	return true

# Sides run clockwise from east. Formation rows hold quarter turns from
# that side, lateral offset along the edge, then depth toward the centre.
func _site(g,room:Rect2,side:int,lane:float,jitter:float,row,kind:int):
	var face=(side+int(row[0]))%4
	var normal=face%2
	var tangent=1-normal
	var anchor=room.get_center()
	var lateral=anchor[tangent]+room.size[tangent]*0.5*lane+row[1]+jitter
	var fallback=null
	for flip in 2:
		var point=anchor
		point[normal]=room.end[normal]-row[2] if (face<2)==(flip==0) else room.position[normal]+row[2]
		for shift in rules.alternates:
			point[tangent]=clampf(lateral+shift,room.position[tangent],room.end[tangent])
			if point.distance_squared_to(g.hero)<rules.safe**2: continue
			if fallback==null: fallback=point
			if _free(g,point,kind): return point
	# Prefer replacing a crowded specialist with a runner to stacking
	# heavy attacks or spending a slot reserved by a route encounter.
	if kind==0: return fallback
	return null

func pack(g,n:int,rate:float):
	var wave=_round(g)
	var pace=wave.pace[_batch%wave.pace.size()]
	var delay=rules.boss_rate if g.boss!=null else rate
	g.next_spawn=g.elapsed+maxf(rules.min_rate,delay*pace)
	var count=mini(n,g.MOB_LIMIT-g.enemies.size())
	if count<=0: return
	var room=g.FIELD.grow(-rules.inset)
	var formation=rules.formations[wave.formation]
	var side=int(wave.sides[_batch%wave.sides.size()])
	var lane=wave.lanes[_batch%wave.lanes.size()]
	var jitter=_rng.randf_range(-rules.jitter,rules.jitter)
	_batch+=1
	_alive.fill(0)
	for e in g.enemies:
		if e.hp>0 and e.k>0 and e.k<g.BOSS and not g.fixed_caster(e):
			_alive[e.k]+=1
	var armored=false
	for i in count:
		# Advance by bodies, not packs. A road that pays one slot at a time
		# still sees the whole roster instead of just the front rank.
		var kind=int(wave.kinds[_cursor%wave.kinds.size()])
		_cursor+=1
		if g.boss!=null or (kind==3 and armored) or (kind>0 and _alive[kind]>=wave.caps[kind-1]):
			kind=0
		var row=formation[i%formation.size()]
		var point=_site(g,room,side,lane,jitter,row,kind)
		if point==null and kind!=0:
			kind=0
			point=_site(g,room,side,lane,jitter,row,kind)
		if point==null: continue
		g.spawn(kind,point)
		_alive[kind]+=1
		if kind==3: armored=true
