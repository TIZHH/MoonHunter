extends RefCounted

static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/quarry.json"))
const BASIC_SHOT=["p","v","mask","t"]
var active=false
var phase="idle"
var foe=null
var source=Vector2.ZERO
var dir=Vector2.LEFT
var p=Vector2.ZERO
var end=Vector2.ZERO
var radius:float=rules.radius
var left=0.0
var duration=0.0
var progress=0.0
var index=0
var counters=0
var hits=0
var blocked=0
var owner=-1
var notice=""
var notice_left=0.0
var impact_left=0.0
var launch=Vector2.ZERO
var trigger=""
var lured=false
var hit_player=false
var _old=Vector2.ZERO
var _hero=Vector2.ZERO
var _seen=[]
var _targets=[]

func _enter(state,seconds):
	phase=state
	left=seconds
	duration=seconds
	progress=0.0

func _retire():
	if foe!=null:
		foe.erase("quarry")
		if foe.hp>0: foe.hp=0
	foe=null
	lured=false
	_seen.clear()
	_targets.clear()
	_enter("idle",0.0)

func begin(enabled:bool):
	_retire()
	active=enabled
	source=Vector2.ZERO
	dir=Vector2.LEFT
	p=Vector2.ZERO
	end=Vector2.ZERO
	_old=Vector2.ZERO
	_hero=Vector2.ZERO
	index=0
	counters=0
	hits=0
	blocked=0
	owner=-1
	hit_player=false
	notice=""
	notice_left=0.0
	impact_left=0.0
	launch=Vector2.ZERO
	trigger=""

func _report(text):
	notice=text
	notice_left=rules.notice

func _aim(g):
	var bait=g.live_decoy()
	lured=bait!=null
	foe.lured=lured
	var target=bait.p if lured else g.hero
	if not source.is_equal_approx(target): dir=source.direction_to(target)
	foe.dir=dir
	p=source+dir*rules.offset
	# Clip the ray, not the endpoint, so the warning and roll share an axis.
	var field=g.FIELD.grow(-radius)
	var reach=rules.travel
	for axis in 2:
		if absf(dir[axis])<0.00001: continue
		var wall=field.end[axis] if dir[axis]>0 else field.position[axis]
		reach=minf(reach,(wall-p[axis])/dir[axis])
	end=p+dir*maxf(0.0,reach)

func _spawn(g):
	if g.enemies.size()>=g.MOB_LIMIT: return
	var right=g.hero.x<g.CENTER.x or (g.hero.x==g.CENTER.x and index%2==1)
	dir=Vector2.LEFT if right else Vector2.RIGHT
	var bounds=g.FIELD.grow(-radius-rules.offset)
	source=(g.hero-dir*rules.distance).clamp(bounds.position,bounds.end)
	var state=g.encounter_rng.state
	foe=g.spawn(3,source)
	g.encounter_rng.state=state
	foe.quarry=true
	foe.hp=rules.hp
	foe.maxhp=rules.hp
	foe.r=int(rules.caster_radius)
	owner=-1
	hits=0
	hit_player=false
	_enter("track",rules.track)
	_aim(g)
	_old=p
	g.fx("ring",source,g.GOLD,0.27,foe.r+15)
	g.play_fx("raise")

func defeat(_g,e):
	if foe==null or not is_same(foe,e) or e.hp>0: return
	foe=null
	if phase=="track" or phase=="lock":
		_retire()
		_report("巨像倒下 · 滚石中断")
	elif phase=="rest":
		_retire()
		_report(trigger+" · 巨像倒下")
	elif phase!="return":
		_report("巨像倒下 · 滚石仍在")

func _reversible() -> bool:
	return active and (phase=="track" or phase=="lock" or phase=="roll" or phase=="cover")

func can_cast(g,card,point:Vector2) -> bool:
	if not _reversible(): return false
	if card==g.WIND: return point.distance_squared_to(p)<=g.WIND_REACH**2
	if card==g.THROW: return point.distance_squared_to(p)<=rules.throw_radius**2
	return false

func cast(g,card,point:Vector2,mask:int) -> bool:
	if not can_cast(g,card,point): return false
	_reverse(g,mask,"聚风" if card==g.WIND else "远投")
	return true

func freeze(g,e,mask:int) -> bool:
	if not _reversible() or foe==null or not is_same(e,foe) or e.hp<=0 or e.ice<=0: return false
	_reverse(g,mask,"冰封")
	return true

func _reverse(g,mask,reason):
	owner=mask if mask>=0 else g.current()
	counters+=1
	lured=false
	if foe!=null: foe.lured=false
	end=source
	dir=p.direction_to(end)
	# Keep reversals at point blank range visible without slowing long rolls.
	launch=p
	trigger=g.MASKS[owner]+" · "+reason+"反击"
	_enter("return",maxf(rules.min_return_time,p.distance_to(end)/rules.return_speed))
	_report(trigger)
	g.fx("ring",p,g.HUES[owner],0.26,radius+18)
	g.burst(p,g.HUES[owner],8)
	g.play_fx("parry")

# Swept relative motion handles crossing paths between consecutive frames.
func _crosses(start:Vector2,finish:Vector2,width:float) -> bool:
	var a=start-_old
	var b=finish-p
	var foot=a if a==b else Geometry2D.get_closest_point_to_segment(Vector2.ZERO,a,b)
	return foot.length_squared()<=width*width

func block(g,shot,old:Vector2) -> bool:
	if not active or phase=="idle" or phase=="rest" or shot.mask!=-1 or shot.t<=0: return false
	if shot.size()!=BASIC_SHOT.size() or not shot.has_all(BASIC_SHOT): return false
	if not _crosses(old,shot.p,radius): return false
	blocked+=1
	g.fx("ring",p,g.MINT,0.16,radius+3)
	g.play_fx("pluck")
	return true

func _sweep(g):
	if hits>=rules.limit: return
	for e in g.enemies:
		if e.hp<=0 or e.k>=g.BOSS or e.has("quarry") or e.has("breed") or e.has("hare") or e.has("knot") or g.fixed_caster(e): continue
		if not _crosses(e.p,e.p,radius+e.r): continue
		var seen=false
		for prior in _seen:
			if is_same(e,prior):
				seen=true
				break
		if seen: continue
		var slot=_targets.size()
		while slot>0 and (e.p-_targets[slot-1].p).dot(dir)<0: slot-=1
		if slot>=rules.limit-hits: continue
		if _targets.size()>=rules.limit-hits: _targets.pop_back()
		_targets.insert(slot,e)
	for victim in _targets:
		if victim.hp<=0: continue
		_seen.append(victim)
		hits+=1
		g.fx("cut",victim.p,g.HUES[owner],0.18,22,Vector2.ZERO,dir.angle())
		g.damage(victim,rules.damage,false,owner)
	_targets.clear()

func _impact(g):
	_seen.clear()
	impact_left=rules.shatter_time
	if not g.subtle: g.shaken=maxf(g.shaken,0.09)
	g.burst(source,g.GOLD,12)
	g.fx("ring",source,g.HUES[owner],0.27,radius*2)
	g.play_fx("crack")
	g.impact_time=maxf(g.impact_time,0.045)
	if foe==null:
		_retire()
		_report(trigger+(" · 碾过 %d 敌"%hits if hits else " · 巨石碎裂"))
		return
	# Commit before damage: a lethal hit can synchronously call defeat().
	_enter("rest",rules.rest)
	g.damage(foe,rules.crush,false,owner)
	if foe!=null:
		foe.weak=maxf(foe.weak,rules.rest)
		_report(trigger+" · 巨像易伤")
	else:
		_report(trigger+" · 击倒巨像")

func tick(g,dt):
	if not active: return
	impact_left=maxf(0.0,impact_left-dt)
	if notice_left>0:
		notice_left=maxf(0.0,notice_left-dt)
		if notice_left<=0: notice=""
	var previous=_hero
	_hero=g.hero
	_old=p
	if foe!=null and foe.hp<=0: defeat(g,foe)
	var due=false
	while index<rules.events.size() and g.elapsed+0.000001>=rules.events[index]:
		index+=1
		due=true
	if phase=="idle":
		if due: _spawn(g)
		return
	if foe!=null:
		foe.p=source
		foe.push=Vector2.ZERO
	left=maxf(0.0,left-dt)
	if left<0.000001: left=0.0
	progress=1.0-left/duration if duration>0 else 1.0
	if phase=="track":
		_aim(g)
		if left<=0:
			_enter("lock",rules.lock)
			g.play_fx("warning")
	elif phase=="lock" and left<=0:
		_enter("roll",p.distance_to(end)/rules.speed)
		g.play_fx("boom")
	elif phase=="roll":
		p=end if left<=0 else p.move_toward(end,dt*rules.speed)
		if not hit_player and g.dash<=0 and g.invul<=0 and _crosses(previous,g.hero,radius+g.PLAYER_RADIUS):
			hit_player=true
			g.hurt(rules.source,-dir)
		if left<=0:
			_enter("cover",rules.cover)
			g.fx("ring",p,g.MINT,0.22,radius)
			g.play_fx("ready")
	elif phase=="return":
		p=launch.lerp(end,progress)
		_sweep(g)
		if left<=0: _impact(g)
	elif left<=0:
		_retire()
