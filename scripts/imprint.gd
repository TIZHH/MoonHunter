extends RefCounted

static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/imprint.json"))
var shape=preload("res://scripts/imprint_shape.gd").new()
var active=false
var phase="idle"
var index=0
var foe=null
var source=Vector2.ZERO
var left=0.0
var duration=0.0
var progress=0.0
var partner=-1
var sampled=false
var manual=false
var counter=false
var counters=0
var hits=0
var hint=""
var notice=""
var notice_left=0.0
var _targets=[]

func _enter(state,seconds,message):
	phase=state
	duration=seconds
	left=seconds
	progress=0.0
	hint=message

func _report(message):
	notice=message
	notice_left=rules.notice

func _retire():
	if foe!=null:
		foe.erase("scribe")
		if foe.hp>0: foe.hp=0
		foe=null
	_enter("idle",0.0,"")

func begin(enabled:bool):
	_retire()
	active=enabled
	index=0
	source=Vector2.ZERO
	partner=-1
	sampled=false
	manual=false
	counter=false
	counters=0
	hits=0
	notice=""
	notice_left=0.0
	_targets.clear()

func _fallback(g):
	var mask=g.current()
	var dir=g.hero.direction_to(source)
	if dir==Vector2.ZERO: dir=g.look
	partner=g.pair[1-g.hand]
	shape.build(g,mask,g.hero,dir,g.imprint_form(mask))

func _spawn(g):
	if g.enemies.size()>=g.MOB_LIMIT: return
	var right=g.hero.x<g.CENTER.x or (g.hero.x==g.CENTER.x and index%2==1)
	var gap=rules.fox_distance if g.current()==g.FOX else rules.distance
	var room=g.FIELD.grow(-rules.radius)
	source=(g.hero+Vector2.RIGHT*(gap if right else -gap)).clamp(room.position,room.end)
	var state=g.encounter_rng.state
	foe=g.spawn(0,source)
	g.encounter_rng.state=state
	foe.scribe=true
	foe.r=int(rules.radius)
	foe.hp=rules.hp
	foe.maxhp=rules.hp
	foe.dir=source.direction_to(g.hero)
	sampled=false
	manual=false
	counter=false
	hits=0
	_enter("record",rules.record,"按住左键瞄准照影师 · 留下攻击方向")
	_fallback(g)
	g.fx("ring",source,g.GOLD,0.25,foe.r+15)
	g.play_fx("raise")

func record(g,mask:int,p:Vector2,dir:Vector2,form:int,by_hand:bool) -> bool:
	if phase!="record" or foe==null or foe.hp<=0 or mask!=g.current(): return false
	if manual and not by_hand: return false
	if dir==Vector2.ZERO: return false
	if by_hand and not manual:
		g.fx("ring",p,g.MINT,0.22,22)
		g.play_fx("pluck")
	sampled=true
	manual=by_hand
	partner=g.pair[1-g.hand]
	shape.build(g,mask,p,dir.normalized(),form)
	if manual: hint="已记手瞄 · 最后一击定影"
	return true

func defeat(g,e):
	if foe==null or not is_same(foe,e) or e.hp>0: return
	foe=null
	if phase!="record" and phase!="lock": return
	_enter("idle",0.0,"")
	_report("照影师倒下 · 偷招中断")
	g.fx("interrupt",source,g.MINT,0.26)
	g.play_fx("crack")

func _collect(g,scribe):
	_targets.clear()
	# Always reserve the first hit for the caster when the imprint covers it.
	if shape.contains(scribe.p,scribe.r): _targets.append(scribe)
	var first=_targets.size()
	for e in g.enemies:
		if e.hp<=0 or e.k>=g.BOSS or is_same(e,scribe) or e.has("hare") or e.has("knot"): continue
		if not shape.contains(e.p,e.r): continue
		var distance=shape.origin.distance_squared_to(e.p)
		var slot=_targets.size()
		while slot>first and distance<shape.origin.distance_squared_to(_targets[slot-1].p):
			slot-=1
		if slot>=rules.limit: continue
		if _targets.size()>=rules.limit: _targets.pop_back()
		_targets.insert(slot,e)

func _resolve(g):
	# Enter flash before damage. A lethal imprint, fuse or frost burst can
	# call defeat immediately and must not cancel this committed attack.
	var scribe=foe
	_enter("flash",rules.flash,"")
	var danger=shape.contains(g.hero,g.PLAYER_RADIUS)
	_collect(g,scribe)
	counter=not danger and not _targets.is_empty() and is_same(_targets[0],scribe)
	if danger and g.invul<=0 and g.dash<=0: g.hurt(rules.source,-shape.dir)
	g.fx("ring",shape.origin,g.HUES[shape.mask],0.22,31)
	g.play_fx("crack")
	for e in _targets:
		if e.hp<=0: continue
		hits+=1
		g.burst(e.p,g.HUES[shape.mask],4)
		g.damage(e,rules.damage,false,shape.mask)
	if hits>0: g.impact_time=maxf(g.impact_time,0.032)
	if counter:
		counters+=1
		var label="照影反击 · 击破照影师"
		for e in _targets:
			if e.hp>0:
				g.post_shot.fire(g,shape.origin,partner,e)
				label="照影反击 · "+g.MASKS[partner]+"援射"
				break
		_report(label)
	else:
		_report("照影命中 %d 敌"%hits if hits>0 else "照影消散")
	_targets.clear()

func tick(g,dt):
	if not active: return
	notice_left=maxf(0.0,notice_left-dt)
	if notice_left<=0: notice=""
	if foe!=null and foe.hp<=0: defeat(g,foe)
	var due=false
	while index<rules.events.size() and g.elapsed+0.000001>=rules.events[index]:
		index+=1
		due=true
	if phase=="idle":
		if due: _spawn(g)
		return
	if phase=="record" and not sampled: _fallback(g)
	left=maxf(0.0,left-dt)
	if left<0.000001: left=0.0
	progress=1.0-left/duration
	if left>0: return
	match phase:
		"record":
			_enter("lock",rules.lock,"走出红影 · 让它打中照影师")
			g.fx("ring",shape.origin,g.RED,0.21,31)
			g.play_fx("warning")
		"lock": _resolve(g)
		"flash": _retire()
