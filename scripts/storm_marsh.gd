extends RefCounted

static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/storm_marsh.json"))
var active=false
var index=0
var phase="idle"
var left=0.0
var duration=0.0
var progress=0.0
var p=Vector2.ZERO
var at=Vector2.ZERO
var goal=Vector2.ZERO
var foe=null
var friendly=false
var frozen=false
var hits=0
var hint=""

func _enter(state,seconds,message):
	phase=state
	duration=seconds
	left=seconds
	progress=0.0
	hint=message

func _dismiss():
	if foe==null: return
	foe.erase("eel")
	if foe.hp>0: foe.hp=0
	foe=null

func _retire():
	_dismiss()
	_enter("idle",0.0,"")
	friendly=false
	frozen=false
	p=Vector2.ZERO
	at=Vector2.ZERO
	goal=Vector2.ZERO

func begin(enabled:bool):
	_retire()
	active=enabled
	index=0
	hits=0

func _rise(g):
	var room=g.FIELD.grow(-rules.inset)
	var right=g.hero.x<g.CENTER.x or (g.hero.x==g.CENTER.x and index%2==1)
	var offset=Vector2.RIGHT*(rules.offset if right else -rules.offset)
	p=(g.hero+offset).clamp(room.position,room.end)
	at=p
	goal=p
	hits=0
	_enter("rise",rules.rise,"雷鳗即将浮出")
	g.fx("ring",p,g.GOLD,rules.rise,rules.radius)
	g.play_fx("raise")

func _spawn(g):
	if g.enemies.size()>=g.MOB_LIMIT:
		_retire()
		return
	var state=g.encounter_rng.state
	foe=g.spawn(3,p)
	g.encounter_rng.state=state
	foe.eel=true
	foe.r=int(rules.eel_radius)
	foe.hp=rules.hp
	foe.maxhp=rules.hp
	foe.dir=p.direction_to(g.hero) if g.hero!=p else Vector2.DOWN
	_enter("charge",rules.charge,"打飞雷鳗 · 或离开水洼")
	g.fx("ring",p,g.GOLD,0.23,foe.r+15)
	g.play_fx("warning")
	g.marsh_surge.lure(g)

func freeze(g) -> bool:
	if phase!="charge" or frozen or foe==null or foe.hp<=0 or foe.ice<=0: return false
	frozen=true
	duration+=rules.extension
	left+=rules.extension
	progress=1.0-left/duration
	hint="冻结延缓放电 · 趁机打飞雷鳗"
	g.fx("frost_ring",p,g.MINT,0.27,foe.r+30)
	g.fx("note",p+Vector2.UP*40,g.MINT,0.65,0,Vector2.ZERO,0,0,"冻结 · 延缓放电")
	return true

func launch(g,landing:Vector2) -> bool:
	if phase!="charge" or foe==null or foe.hp<=0: return false
	goal=g.bound(landing)
	friendly=true
	foe.dir=p.direction_to(goal)
	foe.push=Vector2.ZERO
	_enter("fly",rules.fly,"雷鳗离水 · 岸上放电")
	g.fx("ring",p,g.MINT,0.25,foe.r+10)
	g.burst(p,g.GOLD,6)
	g.play_fx("thud")
	return true

func defeat(_g,e):
	if foe==null or not is_same(e,foe) or e.hp>0: return
	# An airborne discharge belongs to the flight, not the enemy's life.
	# Leave the fixed landing point and countdown intact if the eel dies.
	foe=null
	if phase=="charge": _retire()

func _shock(g):
	# Commit first so an enemy death triggered by the splash cannot
	# discharge twice or cancel another victim's turn.
	_enter("shock",rules.shock,"岸上反击" if friendly else "水洼放电")
	if friendly:
		g.marsh_surge.resolve(g)
		_dismiss()
		return
	g.fx("ring",p,g.RED,rules.shock,rules.radius)
	g.fx("slam",p,g.GOLD,0.24,foe.r+20)
	g.play_fx("zap")
	if g.hero.distance_squared_to(p)<=rules.radius**2 and g.dash<=0 and g.invul<=0:
		hits=1
		g.hurt(rules.source,p-g.hero)

func tick(g,dt):
	if not active: return
	if phase=="idle":
		if index<rules.events.size() and g.elapsed+0.000001>=rules.events[index]:
			index+=1
			if g.enemies.size()<g.MOB_LIMIT: _rise(g)
		return
	if foe!=null and foe.hp<=0:
		defeat(g,foe)
		if phase=="idle": return
	left=maxf(0.0,left-dt)
	if left<0.000001: left=0.0
	progress=1.0-left/duration
	if phase=="fly": at=goal if left<=0 else p.lerp(goal,progress)
	if foe!=null:
		foe.p=at
		foe.push=Vector2.ZERO
	if left>0: return
	match phase:
		"rise": _spawn(g)
		"charge","fly": _shock(g)
		"shock": _enter("rest",rules.rest,"")
		"rest": _retire()
