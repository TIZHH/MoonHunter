extends RefCounted

static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/live_wire.json"))
var active=false
var bell=false
var foe=null
var a=Vector2.ZERO
var b=Vector2.ZERO
var width=0.0
var phase="idle"
var hint=""
var duration=0.0
var progress=0.0
var left=0.0
var index=0
var counters=0
var hit=false
var countered=false
var grounded=false
var owner=-1
var targets=[]
var dash_side=0
var crossed=false
var last_step=Vector2.ZERO

func _enter(state,seconds,message):
	phase=state
	duration=seconds
	progress=0.0
	left=seconds
	hint=message
	dash_side=0
	crossed=false

func _retire():
	if foe!=null: foe.hp=0
	foe=null
	bell=false
	_enter("idle",0.0,"")
	targets.clear()

func _reset_line():
	hit=false
	grounded=false
	countered=false
	owner=-1
	targets.clear()

func begin(enabled:bool):
	_retire()
	_reset_line()
	active=enabled
	index=0
	counters=0
	a=Vector2.ZERO
	b=Vector2.ZERO
	width=0.0

func clear():
	begin(false)

func _place(g,target,axis):
	_reset_line()
	width=g.PLAYER_RADIUS+rules.half_width
	var area=g.FIELD.grow(-rules.inset)
	var normal=Vector2(axis.y,-axis.x)
	if normal.dot(target-g.CENTER)>0: normal=-normal
	var margin=axis.abs()*rules.min_reach
	var pivot=(target+normal*rules.offset).clamp(area.position+margin,area.end-margin)
	# Keep a way around both ends, including for a target near a corner.
	var low=-rules.reach
	var high=rules.reach
	for i in 2:
		if absf(axis[i])<0.00001: continue
		var first=(area.position[i]-pivot[i])/axis[i]
		var last=(area.end[i]-pivot[i])/axis[i]
		low=maxf(low,minf(first,last))
		high=minf(high,maxf(first,last))
	a=pivot+axis*low
	b=pivot+axis*high
	_enter("warning",rules.warning,"金线安全 · 变红再冲刺横穿")
	g.play_fx("warning")

func _spawn(g,event):
	var bait=g.live_decoy()
	var axis=Vector2(event[1],event[2]).normalized()
	_place(g,bait.p if bait!=null else g.hero,axis)
	var state=g.encounter_rng.state
	foe=g.spawn(0,a)
	g.encounter_rng.state=state
	foe.wirer=true
	foe.r=int(rules.radius)
	foe.hp=rules.hp
	foe.maxhp=foe.hp
	foe.speed=0
	foe.dir=axis
	foe.lured=bait!=null
	g.fx("ring",a,g.GOLD,0.24,34)
	if g.coil.active: g.coil.spawn(g)

func absorb(e,amount) -> float:
	if phase=="warning" and is_same(e,foe) and e.ice<=0: return amount*rules.shield_multiplier
	return amount

func defeat(g,e):
	if not is_same(e,foe) or e.hp>0: return
	foe=null
	if phase=="return": return
	if phase=="warning" or phase=="live":
		g.fx("note",a,g.MINT,0.6,0,Vector2.ZERO,0,0,"击破断索")
	_retire()

func begin_bell(g,target) -> float:
	_retire()
	if g.boss==null or g.boss.hp<=0: return 0.0
	bell=true
	_place(g,target,Vector2.DOWN)
	return rules.warning+rules.live

func tick_bell(g,dt) -> bool:
	if not bell: return true
	_advance(g,dt)
	return not bell

func start_single(g,number):
	# A short encounter has its own clock. Do not fast-forward the hero or
	# mutate the shared event table to play a particular wire.
	index=int(number)
	_spawn(g,rules.events[index-1])

func tick_single(g,dt):
	if phase!="idle": _advance(g,dt)

func tick(g,dt):
	if not active or bell: return
	var due=-1
	while index<rules.events.size() and g.elapsed>=rules.events[index][0]:
		due=index
		index+=1
	if phase=="idle":
		if due>=0 and g.enemies.size()<g.MOB_LIMIT: _spawn(g,rules.events[due])
		return
	_advance(g,dt)

func _connected(g) -> bool:
	if bell:
		if g.boss!=null and g.boss.hp>0: return true
		_retire()
		return false
	if foe==null or foe.hp<=0:
		_retire()
		return false
	if foe.ice>0:
		_enter("rest",rules.rest,"架线者冰封 · 电索已断")
		g.fx("interrupt",a,g.HUES[g.CROW],0.32)
		g.fx("note",a,g.MINT,0.63,0,Vector2.ZERO,0,0,"冰封断索")
		return false
	return true

func _advance(g,dt):
	if (bell or phase=="warning" or phase=="live") and not _connected(g): return
	if g.dash<=0: dash_side=0
	left=maxf(0.0,left-dt)
	progress=1.0-left/duration
	if left<=0.000001:
		match phase:
			"warning":
				_enter("live",rules.live,"已通电 · 按空格冲刺穿到对面")
				g.play_fx("zap")
			"live","return":
				if bell or foe==null: _retire()
				else: _enter("rest",rules.rest,"架线者易伤 · 趁机追击" if countered else "")
				return
			"rest":
				_retire()
				return
	if phase!="live": return
	var silk_owner=g.ground_wire()
	if silk_owner>=0:
		_counter(g,silk_owner,true)
		return
	if hit or g.dash>0 or g.invul>0: return
	var foot=Geometry2D.get_closest_point_to_segment(g.hero,a,b)
	if foot.distance_squared_to(g.hero)<=width*width:
		hit=true
		g.hurt(rules.bell_source if bell else rules.source,foot-g.hero)
		hint="仍可冲刺横穿 · 回击电索"

func dash(g,old,next) -> bool:
	if phase!="live" or not _connected(g) or old==next: return false
	# One dash spans several physics steps. Arm outside the hot band, cross
	# the finite centre segment, then actually leave through its opposite side.
	var axis=a.direction_to(b)
	var before=axis.cross(old-a)
	var after=axis.cross(next-a)
	if dash_side==0 or not old.is_equal_approx(last_step):
		dash_side=int(signf(before)) if absf(before)>=width else 0
		crossed=false
	last_step=next
	if dash_side==0: return false
	if before*dash_side>=0 and after*dash_side<0:
		var point=old.lerp(next,before/(before-after))
		var along=axis.dot(point-a)
		crossed=along>0 and along<a.distance_to(b)
	if not crossed or after*dash_side>-width: return false
	_counter(g,g.dash_owner,false)
	return true

func _counter(g,mask,silk):
	# Switch first. Direct kills and fuse callbacks must not rearm this wire.
	countered=true
	counters+=1
	grounded=silk
	owner=mask if mask>=0 else g.current()
	_enter("return",rules["return"],"牵丝接地 · 电流回击" if silk else "穿索反击")
	if not bell and g.coil.active: g.coil.counter(g,a,b,owner)
	var caster=g.boss if bell else foe
	var damage=g.bell_lanes.rules.backlash if bell else rules.backlash
	var weak=g.bell_lanes.rules.weak_seconds if bell else rules.weak_seconds
	targets.append(caster)
	g.fx("bolt",b,g.MINT,0.23,0,a)
	g.fx("note",caster.p,g.GOLD,0.67,0,Vector2.ZERO,0,0,"接地反击" if silk else "穿索反击")
	g.fx("pulse",caster.p,g.MINT,0.25,56)
	g.burst(caster.p,g.GOLD,9)
	g.play_fx("crack")
	g.impact_time=maxf(g.impact_time,0.05)
	g.damage(caster,damage,false,owner)
	if caster.hp>0: caster.weak=maxf(caster.weak,weak)
	for e in g.enemies:
		if targets.size()-1>=rules.limit: break
		if e.hp<=0 or is_same(e,caster) or e.k>=g.BOSS or e.has("hare") or e.has("knot"): continue
		var foot=Geometry2D.get_closest_point_to_segment(e.p,a,b)
		var reach=rules.half_width+e.r
		if foot.distance_squared_to(e.p)>reach*reach: continue
		targets.append(e)
		g.fx("ring",e.p,g.MINT,0.16,21)
		g.damage(e,rules.damage,false,owner)
	g.relay_wire(a,b,owner,targets)
	if bell and caster.hp<=0: _retire()
