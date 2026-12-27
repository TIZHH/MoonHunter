extends RefCounted

static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/twin_scythe.json"))
var active=false
var phase="idle"
var center=Vector2.ZERO
var a=null
var b=null
var index=0
var left=0.0
var duration=0.0
var progress=0.0
var hint=""
var owner=-1
var counters=0
var cut_ready=false
var flash=0.0
var last_zone=""
var swept=0
var glow=0.0
var _targets=[]

func _enter(state,seconds,message):
	phase=state
	duration=seconds
	left=seconds
	progress=0.0
	hint=message

func _dismiss(e):
	if e==null: return
	e.erase("twin_scythe")
	if e.hp>0: e.hp=0

func _clear():
	_dismiss(a)
	_dismiss(b)
	a=null
	b=null
	cut_ready=false
	flash=0.0
	last_zone=""
	swept=0
	glow=0.0
	_targets.clear()
	_enter("idle",0.0,"")

func begin(enabled:bool):
	_clear()
	active=enabled
	index=0
	center=Vector2.ZERO
	owner=-1
	counters=0

func _puppet(g,pos):
	var e=g.spawn(0,pos)
	e.twin_scythe=true
	e.hp=rules.hp
	e.maxhp=rules.hp
	e.r=int(rules.radius)
	e.dir=pos.direction_to(center)
	g.fx("ring",pos,g.GOLD,0.23,e.r+12)
	return e

func _spawn(g):
	if g.enemies.size()+2>g.MOB_LIMIT: return
	var axis=Vector2.RIGHT if index%2==1 else Vector2.DOWN
	var offset=axis*rules.offset
	var inset=offset+Vector2.ONE*rules.radius
	center=g.hero.clamp(g.FIELD.position+inset,g.FIELD.end-inset)
	var state=g.encounter_rng.state
	a=_puppet(g,center-offset)
	b=_puppet(g,center+offset)
	g.encounter_rng.state=state
	owner=-1
	_enter("inner",rules.inner,"先出内圈 · 再回圆心")
	g.play_fx("warning")

func inside(point:Vector2) -> bool:
	return point.distance_squared_to(center)<=rules.inner_radius**2

func danger(point:Vector2) -> bool:
	if phase=="inner": return inside(point)
	return phase=="outer" and not inside(point) and point.distance_squared_to(center)<=rules.outer_radius**2

func _live() -> bool:
	return phase in ["inner","outer"] and a.hp>0 and b.hp>0

func _cancel(g):
	cut_ready=false
	owner=-1
	_enter("rest",rules.rest,"击倒一傀 · 合击中止")
	g.fx("interrupt",center,g.MINT,0.28)
	g.play_fx("crack")

func defeat(g,e):
	if phase not in ["inner","outer"] or e.hp>0: return
	if is_same(e,a) or is_same(e,b): _cancel(g)

func _across(e,start,end,width):
	var foot=start if start==end else Geometry2D.get_closest_point_to_segment(e.p,start,end)
	return foot.distance_squared_to(e.p)<=(width+e.r)**2

func cut(g,start:Vector2,end:Vector2,width:float) -> bool:
	if not _live() or cut_ready or g.current()!=g.FOX: return false
	if not _across(a,start,end,width) and not _across(b,start,end,width): return false
	owner=g.pair[1-g.hand]
	if phase=="inner":
		cut_ready=true
		hint="回斩截断外环 · 仍要躲内圈"
		g.fx("sever",a.p,g.HUES[owner],0.24,12,b.p)
		g.play_fx("parry")
	else: _counter(g)
	return true

func cast(g) -> bool:
	if phase!="outer" or not _live() or not inside(g.hero): return false
	owner=g.pair[1-g.hand]
	_counter(g)
	return true

func _strike(g,e,r,puppet=true):
	if e.hp<=0: return
	if puppet: g.fx("bolt",center,g.HUES[owner],0.24,1,e.p)
	else: g.fx("cut",e.p,g.HUES[owner],0.22,24,Vector2.ZERO,(center-e.p).angle()+PI/2)
	g.burst(e.p,g.HUES[owner],6)
	g.damage(e,rules.damage if puppet else rules.sweep_damage,false,owner)
	if e.hp<=0: return
	if puppet: e.weak=maxf(e.weak,rules.weak)
	match owner:
		g.CROW: g.chill(e,int(r.layers),owner,false)
		g.FOX:
			g.fx("cut",e.p,g.HUES[owner],0.2,26)
			if e.ice<=0:
				var margin=Vector2.ONE*e.r
				e.p=(e.p+center.direction_to(e.p)*r.push).clamp(g.FIELD.position+margin,g.FIELD.end-margin)
		g.WOLF: g.ignite(e,0,owner,false)

func _jump(g,r):
	var target=null
	var source=Vector2.ZERO
	var best=INF
	for e in g.enemies:
		if e.hp<=0 or e.k>=g.BOSS or e.has("twin_scythe") or e.has("hare") or e.has("knot"): continue
		if e in _targets: continue
		var from=a.p if e.p.distance_squared_to(a.p)<=e.p.distance_squared_to(b.p) else b.p
		var d=e.p.distance_squared_to(from)
		if d>r.jump*r.jump or d>=best: continue
		target=e
		source=from
		best=d
	if target!=null:
		g.fx("bolt",source,g.HUES[owner],0.23,1,target.p)
		g.damage(target,r.extra,false,owner)

# Snapshot the annulus before knockback, deaths or secondary effects.
# Reuse at most four entries. The center stays outside the sweep.
func _collect(g):
	_targets.clear()
	for e in g.enemies:
		if e.hp<=0 or e.k>=g.BOSS or g.fixed_caster(e) or e.has("hare") or e.has("knot"): continue
		if inside(e.p) or e.p.distance_squared_to(center)>rules.outer_radius**2: continue
		_targets.append(e)
		if _targets.size()>=rules.sweep_limit: break

func _counter(g):
	# Close the danger window first. A lethal impact on the first puppet
	# cannot cancel the second strike or schedule another counter.
	cut_ready=false
	counters+=1
	var r=rules.masks[owner]
	_enter("rest",rules.rest,g.MASKS[owner]+r.tip+" · 趁易伤追击")
	glow=rules.sweep_flash
	_collect(g)
	_strike(g,a,r)
	_strike(g,b,r)
	for e in _targets:
		if e.hp>0:
			swept+=1
			_strike(g,e,r,false)
	if owner==g.STAG: _jump(g,r)
	_targets.clear()
	if swept>0: hint=g.MASKS[owner]+"反扫外环 · 另中 %d 敌"%swept
	elif a.hp<=0 and b.hp<=0: hint="反击击破双镰"
	g.impact_time=maxf(g.impact_time,0.04)
	g.play_fx(r.cue)

func _swing(g):
	last_zone=phase
	flash=rules.flash
	g.play_fx("slash")
	if g.dash<=0 and g.invul<=0 and danger(g.hero):
		g.hurt(rules.inner_source if phase=="inner" else rules.outer_source,center-g.hero)
	if phase=="outer":
		_enter("rest",rules.rest,"双镰收势 · 趁机追击")
	elif cut_ready:
		_counter(g)
	else:
		_enter("outer",rules.outer,"回到内圈按 E 反击 · 或远离外环")
		g.play_fx("warning")

func tick(g,dt):
	if not active: return
	var due=false
	while index<rules.events.size() and g.elapsed+0.000001>=rules.events[index]:
		index+=1
		due=true
	if phase=="idle":
		if due: _spawn(g)
		return
	flash=maxf(0.0,flash-dt)
	glow=maxf(0.0,glow-dt)
	if phase!="rest" and not _live():
		_cancel(g)
		return
	# A grounded warning belongs to the pair. Freezing either puppet does
	# not move the circle or change the deadline already shown to the player.
	left=maxf(0.0,left-dt)
	if left<0.000001: left=0.0
	progress=1.0-left/duration
	if left>0: return
	if phase=="rest": _clear()
	else: _swing(g)
