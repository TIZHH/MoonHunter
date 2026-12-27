extends RefCounted

static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/ice_crab.json"))
# Stable combat IDs for the pure loadout check used by both the guide and E.
const FOX=1
const WOLF=2
const WIND=0
const FIRE=4
const BAIT=6
var active=false
var shelled=false
var radius:float=rules.shell_radius
var reach:float=rules.reach
var blast_radius:float=rules.blast_radius
var width:float=rules.enemy.width
var p=Vector2.ZERO
var safe=Rect2()
var lane=Rect2()
var direction=Vector2.ZERO
var hint=""
var breaks=0
var released=0
var last_wave=-1

func begin(enabled:bool):
	active=enabled
	shelled=false
	p=Vector2.ZERO
	safe=Rect2()
	lane=Rect2()
	direction=Vector2.ZERO
	hint=""
	breaks=0
	released=0
	last_wave=-1

func warn(g):
	var index=g.stage.hazard_index
	if not active or not g.stage.warning or index==last_wave: return
	if index<0 or index>=rules.waves.size() or not rules.waves[index]: return
	if g.stage.rects.size()!=1 or g.stage.direction.x==0: return
	last_wave=index
	shelled=true
	lane=g.stage.rects[0]
	direction=g.stage.direction
	var origin=g.CENTER if index==0 else g.hero
	_place(origin-direction*rules.upstream)
	hint="躲在冰壳下游避潮 · 退潮后小心冲撞"
	g.fx("ring",p,g.HUES[g.CROW],0.3,radius+12)
	g.play_fx("frost")

func _destination(point:Vector2):
	# A pull against the wall must still leave a usable pocket downstream.
	var inset=Vector2(radius,rules.shelter_height*0.5)
	var low=lane.position+inset
	var high=lane.end-inset
	if direction.x>0: high.x-=rules.minimum_length
	else: low.x+=rules.minimum_length
	return point.clamp(low,high)

func _place(point:Vector2):
	p=_destination(point)
	var start=p+direction*radius
	var finish=start+direction*rules.shelter_length
	var size=Vector2(rules.shelter_length,rules.shelter_height)
	safe=Rect2((start+finish)*0.5-size*0.5,size).intersection(lane)

func protects(point:Vector2) -> bool:
	return active and shelled and point.x>=safe.position.x and point.x<=safe.end.x and point.y>=safe.position.y and point.y<=safe.end.y

func can_break(mask,card) -> bool:
	# A player opting into a position or lure should not sacrifice the cover.
	return card not in [WIND,BAIT] and (mask==FOX or mask==WOLF or card==FIRE)

func ready(g) -> bool:
	return shelled and g.stage.warning and g.card_cd<=0 and g.hero.distance_to(p)<=reach and can_break(g.current(),g.next_card())

func can_pull(g) -> bool:
	return shelled and g.stage.warning and g.card_cd<=0 and g.next_card()==WIND and g.hero.distance_to(p)<g.WIND_REACH

func wind_destination(g):
	return _destination(g.wind_center()) if shelled else p

func pull(g,center,origin,limit) -> bool:
	if not shelled or not g.stage.warning or p.distance_to(origin)>=limit: return false
	var old=p
	_place(center)
	if old.is_equal_approx(p): return false
	g.fx("bolt",old,g.MINT,0.22,1,p)
	g.fx("ring",p,g.MINT,0.21,radius+6)
	return true

func cast(g,mask,card) -> bool:
	if not shelled or not g.stage.warning or not can_break(mask,card): return false
	if g.hero.distance_to(p)>reach: return false
	# Consume first. Neither weapon swings nor follow-up effects can hit a shell.
	shelled=false
	safe=Rect2()
	breaks+=1
	var fire=mask==WOLF or card==FIRE
	var color=g.FLAME if fire else g.HUES[g.CROW]
	hint="冰壳破碎 · 快离开水道"
	g.fx("pulse" if fire else "frost_ring",p,color,0.31,blast_radius)
	g.fx("note",p,color,0.65,0,Vector2.ZERO,0,0,"破壳焰爆" if fire else "破壳冰爆")
	g.burst(p,color,12)
	g.play_fx("boom" if fire else "crack")
	g.impact_time=maxf(g.impact_time,0.045)
	var hits=0
	for e in g.enemies:
		if e.hp<=0 or e.has("hare") or e.has("knot") or e.k>=g.BOSS: continue
		if p.distance_to(e.p)>blast_radius+e.r: continue
		if fire: g.ignite(e,0,mask,hits==0)
		else: g.chill(e,int(rules.freeze_layers),mask,hits==0)
		g.damage(e,rules.damage,false,mask)
		hits+=1
		if hits>=rules.targets: break
	return true

func finish(g):
	hint=""
	if not shelled: return
	shelled=false
	safe=Rect2()
	if g.enemies.size()>=g.MOB_LIMIT: return
	var count=0
	for other in g.enemies:
		if other.hp>0 and other.has("crab"): count+=1
	if count>=rules.enemy.limit: return
	var rng=g.encounter_rng.state
	var e=g.spawn(0,p)
	g.encounter_rng.state=rng
	released+=1
	e.crab=true
	e.r=int(rules.enemy.radius)
	e.hp=rules.enemy.hp
	e.maxhp=e.hp
	e.speed=rules.enemy.speed
	e.crab_phase="warn"
	e.crab_hit=false
	e.crab_left=rules.enemy.warning
	e.crab_progress=0.0
	e.launch=p
	var bait=g.live_decoy()
	e.lured=bait!=null
	e.dir=p.direction_to(bait.p if e.lured else g.hero)
	if e.dir==Vector2.ZERO: e.dir=direction
	var length=rules.enemy.reach
	for axis in 2:
		if absf(e.dir[axis])<0.00001: continue
		var edge=g.FIELD.end[axis] if e.dir[axis]>0 else g.FIELD.position[axis]
		length=minf(length,(edge-e.p[axis])/e.dir[axis])
	e.lock=p+e.dir*length
	g.burst(p,g.HUES[g.CROW],7)
	g.play_fx("raise")

func _chase(e):
	e.crab_phase="chase"
	e.crab_progress=0.0
	e.crab_left=rules.enemy.rest
	e.lured=false

func interrupt(g,e,color) -> bool:
	if not e.has("crab"): return false
	if e.crab_phase!="chase":
		_chase(e)
		g.fx("interrupt",e.p,color,0.34)
	return true

func enemy(g,e,dt):
	if e.hp<=0 or e.ice>0 or e.get("bound_until",0)>g.elapsed: return
	e.crab_left=maxf(0,e.crab_left-dt)
	match e.crab_phase:
		"warn":
			e.p=e.launch
			e.push=Vector2.ZERO
			e.crab_progress=1.0-e.crab_left/rules.enemy.warning
			if e.crab_left<=0.000001:
				e.crab_phase="rush"
				e.crab_progress=0.0
				e.crab_left=rules.enemy.duration
				g.play_fx("dash")
		"rush":
			var old=e.launch.lerp(e.lock,e.crab_progress)
			e.crab_progress=1.0-e.crab_left/rules.enemy.duration
			e.p=e.launch.lerp(e.lock,e.crab_progress)
			e.push=Vector2.ZERO
			var contact=old if old==e.p else Geometry2D.get_closest_point_to_segment(g.hero,old,e.p)
			if not e.crab_hit and contact.distance_squared_to(g.hero)<=width*width:
				e.crab_hit=true
				if g.dash<=0: g.hurt("冰蟹冲撞",-e.dir)
			if e.crab_left<=0.000001:
				_chase(e)
				g.fx("ring",e.p,g.HUES[g.CROW],0.18,width)
		"chase":
			if e.crab_left>0: return
			var bait=g.live_decoy()
			var goal=bait.p if bait!=null else g.hero
			e.dir=e.p.direction_to(goal)
			e.p=e.p.move_toward(goal,e.speed*dt*(0.72 if e.frost>0 else 1.0))
			if e.p.distance_to(g.hero)<e.r+g.PLAYER_RADIUS and g.dash<=0:
				g.hurt("冰蟹追击",e.p-g.hero)
				e.crab_left=rules.enemy.rest
