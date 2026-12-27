extends RefCounted

static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/powder_store.json"))
var active=false
var index=0
var phase="idle"
var left=0.0
var duration=0.0
var progress=0.0
var foe=null
var start=Vector2.ZERO
var barrels:Array[Vector2]=[Vector2.ZERO,Vector2.ZERO]
var spark=Vector2.ZERO
var slot=0
var hits=0
var flash=0.0
var blast_slot=-1
var hint=""

func _enter(state,seconds,message):
	phase=state
	duration=seconds
	left=seconds
	progress=0.0
	hint=message

func _retire():
	if foe!=null:
		foe.erase("fire_rat")
		if foe.hp>0: foe.hp=0
		foe=null
	flash=0.0
	_enter("idle",0.0,"")

func begin(enabled:bool):
	_retire()
	active=enabled
	index=0
	start=Vector2.ZERO
	barrels.fill(Vector2.ZERO)
	spark=Vector2.ZERO
	slot=0
	hits=0
	blast_slot=-1

func _warn(g):
	var room=g.FIELD.grow(-rules.inset)
	var right=g.hero.x<g.CENTER.x or (g.hero.x==g.CENTER.x and index%2==1)
	barrels[1]=g.hero.clamp(room.position,room.end)
	start=barrels[1]+Vector2.RIGHT*(rules.distance if right else -rules.distance)
	barrels[0]=start.lerp(barrels[1],0.5)
	spark=start
	slot=0
	hits=0
	blast_slot=-1
	var state=g.encounter_rng.state
	foe=g.spawn(3,start)
	g.encounter_rng.state=state
	foe.fire_rat=true
	foe.hp=rules.hp
	foe.maxhp=rules.hp
	foe.r=int(rules.rat_radius)
	foe.dir=start.direction_to(barrels[0])
	_enter("warn",rules.warn,"引火鼠准备点火")
	g.fx("ring",start,g.GOLD,rules.warn,foe.r+14)
	g.play_fx("warning")
	g.kegs.reset_wave(g)

func defeat(_g,e):
	if foe==null or not is_same(e,foe) or e.hp>0: return
	foe=null
	# Once claimed, the two barrels no longer depend on the rat.
	if phase!="claimed": _retire()

func claim(g) -> bool:
	if phase!="burn" or foe==null or foe.hp<=0: return false
	_enter("claimed",rules.claimed,"夺火成功")
	g.fx("ring",spark,g.MINT,0.25,36)
	g.play_fx("thud")
	return true

func _burn():
	_enter("burn",rules.burn,"手瞄火头或下一桶 · 夺火")

func _blast(g):
	blast_slot=slot
	spark=barrels[slot]
	flash=rules.flash
	slot+=1
	if slot<barrels.size(): _burn()
	else: _enter("rest",rules.rest,"")
	g.fx("ring",spark,g.RED,rules.flash,rules.radius)
	g.fx("pulse",spark,g.FLAME,rules.flash,rules.radius*0.75)
	g.burst(spark,g.GOLD,10)
	g.play_fx("boom")
	if g.hero.distance_squared_to(spark)<=rules.radius**2 and g.dash<=0 and g.invul<=0:
		hits+=1
		g.hurt(rules.source,spark-g.hero)

func tick(g,dt):
	if not active: return
	if phase=="idle":
		if index<rules.events.size() and g.elapsed+0.000001>=rules.events[index]:
			index+=1
			if g.enemies.size()<g.MOB_LIMIT: _warn(g)
		return
	if foe!=null:
		if foe.hp<=0: defeat(g,foe)
		else:
			foe.p=start
			foe.push=Vector2.ZERO
	# Carry surplus time across the fuse joint without skipping either blast.
	while phase!="idle" and dt>0.0:
		var step=minf(dt,left)
		dt-=step
		flash=maxf(0.0,flash-step)
		left-=step
		if left<0.000001: left=0.0
		progress=1.0-left/duration
		if phase=="burn":
			var origin=start if slot==0 else barrels[0]
			spark=origin.lerp(barrels[slot],progress)
		if left>0: return
		match phase:
			"warn": _burn()
			"burn": _blast(g)
			"claimed","rest": _retire()
