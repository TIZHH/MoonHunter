extends RefCounted

static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/thin_ice.json"))
var active=false
var phase="idle"
var foe=null
var p=Vector2.ZERO
var radius:float=rules.radius
var owner=-1
var index=0
var left=0.0
var duration=0.0
var progress=0.0
var lured=false
var extended=false
var pending=false
var reason=""
var hits=0
var counters=0
var impacts=0
var hint=""
var _targets=[]

func _enter(state,seconds,message):
	phase=state
	duration=seconds
	left=seconds
	progress=0.0
	hint=message

func _retire():
	if foe!=null:
		foe.erase("ice_beast")
		if foe.hp>0: foe.hp=0
	foe=null
	pending=false
	_targets.clear()
	_enter("idle",0.0,"")

func begin(enabled:bool):
	_retire()
	active=enabled
	index=0
	p=Vector2.ZERO
	owner=-1
	lured=false
	extended=false
	reason=""
	hits=0
	counters=0
	impacts=0

func outside(point:Vector2) -> bool:
	return p.distance_squared_to(point)>radius*radius

func touches_wall(g,center:Vector2,axis:Vector2) -> bool:
	var foot=center if axis==Vector2.ZERO else Geometry2D.get_closest_point_to_segment(p,center-axis,center+axis)
	return foot.distance_to(p)<=radius+g.crossing.wall_half_width+0.0001

func _aim(g):
	var bait=g.live_decoy()
	lured=bait!=null
	var field=g.FIELD.grow(-rules.beast_radius)
	var point=bait.p if lured else g.hero
	p=point.clamp(field.position,field.end)
	owner=bait.get("mask",g.current()) if lured else g.current()
	hint="假身引兽 · 把怪群留在冰上" if lured else "水下有影 · 引入怪群再撤"

func _lock(g):
	if g.enemies.size()>=g.MOB_LIMIT:
		_retire()
		return
	var state=g.encounter_rng.state
	foe=g.spawn(3,p)
	g.encounter_rng.state=state
	foe.ice_beast=true
	foe.r=int(rules.beast_radius)
	foe.hp=rules.hp
	foe.maxhp=foe.hp
	foe.dir=p.direction_to(g.hero) if p!=g.hero else Vector2.DOWN
	_enter("lock",rules.lock,"冰面开裂 · 离开红圈")
	g.fx("ring",p,g.RED,0.25,foe.r+18)
	g.play_fx("warning")

func _collect(g,pulling):
	_targets.clear()
	var limit=int(rules.pull_limit if pulling else rules.limit)
	for e in g.enemies:
		if e.hp<=0 or e.k>=g.BOSS or e.has("ice_beast") or e.has("knot") or e.has("hare") or g.fixed_caster(e): continue
		var dist=p.distance_squared_to(e.p)
		if pulling:
			if dist<=radius*radius or dist>rules.pull_radius**2: continue
		elif dist>(radius+e.r)**2: continue
		var slot=_targets.size()
		while slot>0 and dist<p.distance_squared_to(_targets[slot-1].p): slot-=1
		if slot>=limit: continue
		if _targets.size()>=limit: _targets.pop_back()
		_targets.insert(slot,e)

func freeze(g,e,mask:int) -> bool:
	if phase!="lock" or pending or extended or not is_same(e,foe) or e.hp<=0 or e.ice<=0: return false
	extended=true
	owner=mask if mask>=0 else g.current()
	duration+=rules.extension
	left+=rules.extension
	progress=1.0-left/duration
	_collect(g,true)
	for target in _targets:
		var from=target.p
		g.interrupt_attack(target,g.MINT)
		target.push=Vector2.ZERO
		target.p=g.bound(p+(from-p).limit_length(rules.pull_to))
		g.fx("bolt",from,g.MINT,0.21,1,target.p)
	var count=_targets.size()
	_targets.clear()
	g.fx("pull",p,g.MINT,0.28,rules.pull_radius,p)
	g.fx("note",p+Vector2.UP*40,g.MINT,0.7,0,Vector2.ZERO,0,0,"冻结 · 拉入 %d 敌"%count if count else "冻结 · 延缓塌陷")
	g.play_fx("frost")
	return true

func contact(g,e,mask:int) -> bool:
	if phase!="lock" or pending or not is_same(e,foe) or e.hp<=0 or not outside(g.hero): return false
	# Called before the weapon does damage. Let the real hit finish first.
	pending=true
	owner=mask if mask>=0 else g.current()
	return true

func defeat(g,e,mask:int):
	if not is_same(e,foe) or e.hp>0: return
	foe=null
	if phase=="lock":
		owner=mask if mask>=0 else g.current()
		_impact(g,"kill")

func _impact(g,trigger):
	# Commit before applying any damage. A lethal hit on the beast, including
	# a fuse triggered by the surrounding pack, cannot burst this ice twice.
	_enter("impact",rules.impact,"")
	pending=false
	impacts+=1
	reason=trigger
	if trigger!="timeout": counters+=1
	_collect(g,false)
	var color=g.FLAME if trigger=="wall" else g.MINT
	g.fx("frost_ring",p,color,0.35,radius)
	g.burst(p,color,12)
	g.play_fx("crack")
	g.impact_time=maxf(g.impact_time,0.045)
	if trigger=="timeout" and g.dash<=0 and g.invul<=0 and not outside(g.hero):
		g.hurt(rules.source,p-g.hero)
	if foe!=null and foe.hp>0: g.damage(foe,rules.backlash,false,owner)
	for victim in _targets:
		if victim.hp<=0: continue
		hits+=1
		g.fx("cut",victim.p,color,0.19,23)
		g.damage(victim,rules.damage,false,owner)
	_targets.clear()
	var label="冰面塌陷"
	match reason:
		"manual": label=g.MASKS[owner]+"破冰"
		"wall": label="火墙融冰"
		"kill": label="击倒破冰兽"
	hint=label+" · 波及 %d 敌"%hits if hits else label

func tick(g,dt):
	if not active: return
	var due=false
	while index<rules.events.size() and g.elapsed+0.000001>=rules.events[index]:
		index+=1
		due=true
	if phase=="idle":
		if due and g.enemies.size()<g.MOB_LIMIT:
			extended=false
			hits=0
			reason=""
			_enter("track",rules.track,"")
			_aim(g)
			g.play_fx("raise")
		return
	if foe!=null and foe.hp<=0: defeat(g,foe,owner)
	if phase=="track": _aim(g)
	elif phase=="lock":
		if pending:
			_impact(g,"manual")
			return
		if outside(g.hero):
			for z in g.zones:
				if z.k!="wall" or z.t<=0 or not z.get("lake_wall",false): continue
				if not touches_wall(g,z.p,z.axis): continue
				owner=z.mask
				_impact(g,"wall")
				return
			hint="圈外手瞄破冰兽 · 普攻提前破冰"
		else:
			hint="冻结延时 · 快离开红圈" if extended else "冰面开裂 · 离开红圈"
	left=maxf(0.0,left-dt)
	if left<0.000001: left=0.0
	progress=1.0-left/duration
	if left>0: return
	match phase:
		"track": _lock(g)
		"lock": _impact(g,"timeout")
		"impact": _retire()
