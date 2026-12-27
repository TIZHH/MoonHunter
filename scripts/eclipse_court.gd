extends RefCounted

static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/eclipse_court.json"))
const DIRECTIONS=[Vector2.RIGHT,Vector2.DOWN,Vector2.LEFT,Vector2.UP]
var active=false
var index=0
var phase="idle"
var left=0.0
var duration=0.0
var progress=0.0
var foe=null
var dir=Vector2.RIGHT
var p=Vector2.ZERO
var front=Vector2.ZERO
var statues:Array[Vector2]=[]
var crystals:Array[Vector2]=[]
var checked=false
var hits=0
var sheltered=false
var blocker=null
var hint=""
var _start=Vector2.ZERO
var _end=Vector2.ZERO
var _hero=Vector2.ZERO

func _enter(state,seconds,message):
	phase=state
	if state=="rest": crystals.clear()
	duration=seconds
	left=seconds
	progress=0.0
	hint=message

func _reset_result():
	checked=false
	hits=0
	sheltered=false
	blocker=null

func _retire():
	if foe!=null:
		foe.erase("moonlit")
		if foe.hp>0: foe.hp=0
		foe=null
	statues.clear()
	crystals.clear()
	_enter("idle",0.0,"")

func begin(enabled:bool):
	_retire()
	active=enabled
	index=0
	dir=Vector2.RIGHT
	p=Vector2.ZERO
	front=Vector2.ZERO
	_start=Vector2.ZERO
	_end=Vector2.ZERO
	_hero=Vector2.ZERO
	_reset_result()

func _warn(g):
	if g.enemies.size()>=g.MOB_LIMIT: return
	_reset_result()
	dir=DIRECTIONS[(index-1)%DIRECTIONS.size()]
	var edge=g.FIELD.size*dir*0.5
	_start=g.FIELD.get_center()-edge
	_end=g.FIELD.get_center()+edge
	front=_start
	p=_start+dir*rules.inset
	var base=g.CENTER-dir*rules.upstream
	var side=dir.orthogonal()*rules.offset
	statues.assign([base+side,base-side])
	var state=g.encounter_rng.state
	foe=g.spawn(3,p)
	g.encounter_rng.state=state
	foe.moonlit=true
	foe.hp=rules.hp
	foe.maxhp=rules.hp
	foe.r=int(rules.foe_radius)
	foe.dir=dir
	_enter("warn",rules.warn,"躲入石像或追兵背后的阴影")
	g.fx("ring",p,g.GOLD,0.28,foe.r+15)
	g.play_fx("warning")

func defeat(g,e):
	if foe==null or e.hp>0: return
	if is_same(foe,e):
		_retire()
		return
	# Auto-fire should not erase cover immediately after a successful freeze.
	# Two fixed positions per sweep, including a shatter on the lethal hit.
	if checked or phase not in ["warn","sweep"] or crystals.size()>=rules.crystals: return
	if e.ice<=0 and e.get("growth_ice_at",-1)!=g.elapsed: return
	if e.k>=g.BOSS or not g.FIELD.has_point(e.p): return
	for at in crystals:
		if at.distance_to(e.p)<rules.ice: return
	crystals.append(e.p)
	g.fx("ring",e.p,g.HUES[g.CROW],0.25,rules.ice)
	g.play_fx("frost")

func interrupt(g) -> bool:
	if phase!="warn" and phase!="sweep": return false
	_enter("rest",rules.rest,"扫光中断 · 追击照月使")
	g.fx("interrupt",p,g.MINT,0.33)
	g.play_fx("crack")
	return true

func shadow_width(g,e) -> float:
	if not g.FIELD.has_point(e.p): return 0.0
	if e.hp<=0 or e.k>=4 or e.has("moonlit") or e.has("hare") or e.has("breed") or e.has("knot"): return 0.0
	return rules.ice if e.ice>0 else rules.mob

func cover(g,point:Vector2):
	if phase!="warn" and phase!="sweep": return null
	for statue in statues:
		var offset=point-statue
		if offset.dot(dir)>=0 and absf(offset.cross(dir))<=rules.radius: return statue
	for crystal in crystals:
		var delta=point-crystal
		if delta.dot(dir)>=0 and absf(delta.cross(dir))<=rules.ice: return crystal
	# Prefer the closest living shield between the hunter and the light.
	var result=null
	var distance=INF
	for e in g.enemies:
		var width=shadow_width(g,e)
		if width<=0: continue
		var offset=point-e.p
		var depth=offset.dot(dir)
		if depth<0 or depth>=distance or absf(offset.cross(dir))>width: continue
		result=e.p
		distance=depth
	return result

func _cross(g,old:Vector2,from:Vector2,to:Vector2):
	if checked: return
	var before=(from-old).dot(dir)
	var after=(to-front).dot(dir)
	if before>0 and after>0: return
	# The shadow test uses the position at the crossing, not the end of
	# the frame. Commit it before reflect(), which can kill the caster.
	var t=before/(before-after) if before>0 else 0.0
	var point=from.lerp(to,t)
	checked=true
	blocker=cover(g,point)
	sheltered=blocker!=null
	if sheltered:
		hint="借影折光"
		g.eclipse_reply.reflect(g,point,blocker)
	elif g.dash>0 or g.invul>0:
		hint="避开扫光"
	else:
		hits=1
		hint="扫光已过"
		g.hurt(rules.source,-dir)

func tick(g,dt):
	if not active: return
	if foe!=null and foe.hp<=0: _retire()
	if phase=="idle":
		if index<rules.events.size() and g.elapsed+0.000001>=rules.events[index]:
			index+=1
			_warn(g)
		_hero=g.hero
		return
	foe.p=p
	foe.push=Vector2.ZERO
	while dt>0.000001 and phase!="idle":
		var span=minf(left,dt)
		var at=_hero.lerp(g.hero,span/dt)
		left-=span
		if left<0.000001: left=0.0
		progress=1.0-left/duration
		if phase=="sweep":
			var old=front
			front=_start.lerp(_end,progress)
			_cross(g,old,_hero,at)
		_hero=at
		dt-=span
		if left>0: return
		match phase:
			"warn":
				_enter("sweep",rules.sweep,"留在阴影里 · 或冲刺穿光")
				g.play_fx("bell")
			"sweep": _enter("rest",rules.rest,"")
			"rest": _retire()
