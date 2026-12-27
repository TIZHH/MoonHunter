extends RefCounted

static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/lantern_river.json"))
var active=false
var index=0
var phase="idle"
var foe=null
var source=Vector2.ZERO
var dir=Vector2.LEFT
var boat=Vector2.ZERO
var start=Vector2.ZERO
var end_pos=Vector2.ZERO
var progress=0.0
var left=0.0
var duration=0.0
var shots=0
var sealed=false
var blocks=0
var sweep_flash=0.0
var flash_boat=Vector2.ZERO
var flash_source=Vector2.ZERO
var hint=""
var notice=""
var notice_left=0.0

func _enter(state,seconds,message):
	phase=state
	duration=seconds
	left=seconds
	progress=0.0
	hint=message

func _retire():
	sealed=false
	if foe!=null:
		foe.erase("river_archer")
		if foe.hp>0: foe.hp=0
		foe=null
	_enter("idle",0.0,"")

func begin(enabled:bool):
	_retire()
	active=enabled
	index=0
	source=Vector2.ZERO
	dir=Vector2.LEFT
	boat=Vector2.ZERO
	start=Vector2.ZERO
	end_pos=Vector2.ZERO
	shots=0
	blocks=0
	sweep_flash=0.0
	flash_boat=Vector2.ZERO
	flash_source=Vector2.ZERO
	notice=""
	notice_left=0.0

func defeat(g,e):
	if foe==null or not is_same(e,foe) or e.hp>0: return
	_retire()
	g.lantern.stock=0
	notice="弓手倒下 · 箭雨中止"
	notice_left=rules.notice

func covered(point:Vector2) -> bool:
	return foe!=null and (point-boat).dot(dir)>=0 and absf(point.y-boat.y)<=rules.cover

func until_shot() -> float:
	if phase!="drift" or shots>=rules.shots.size(): return 0.0
	return maxf(0.0,rules.shots[shots]-(duration-left))

func _path(g):
	var top=g.FIELD.position.y+rules.radius
	var bottom=g.FIELD.end.y-rules.radius
	var sign_y=1 if index%2==1 else -1
	if g.hero.y<top+rules.lead: sign_y=1
	elif g.hero.y>bottom-rules.lead: sign_y=-1
	var x=g.hero.x-dir.x*rules.offset
	start=Vector2(x,clampf(g.hero.y-sign_y*rules.lead,top,bottom))
	end_pos=Vector2(x,clampf(g.hero.y+sign_y*rules.trail,top,bottom))
	# At the very edge a clamped boat would already be too far from a
	# stationary hunter on shot one. Shorten that run without a jump.
	var fraction=rules.shots[0]/rules.drift
	if absf(start.lerp(end_pos,fraction).y-g.hero.y)>rules.cover-rules.margin:
		var first_y=g.hero.y+sign_y*(rules.cover-rules.margin)
		end_pos.y=clampf(start.y+(first_y-start.y)/fraction,top,bottom)

func _spawn(g):
	if g.enemies.size()>=g.MOB_LIMIT: return
	g.lantern.clear()
	var right=g.hero.x<g.CENTER.x or (g.hero.x==g.CENTER.x and index%2==1)
	dir=Vector2.LEFT if right else Vector2.RIGHT
	_path(g)
	boat=start
	source=Vector2(g.FIELD.end.x-rules.inset if right else g.FIELD.position.x+rules.inset,boat.y)
	var state=g.encounter_rng.state
	foe=g.spawn(3,source)
	g.encounter_rng.state=state
	foe.river_archer=true
	foe.dir=dir
	foe.r=int(rules.radius)
	foe.hp=rules.hp
	foe.maxhp=foe.hp
	shots=0
	blocks=0
	sweep_flash=0.0
	notice=""
	notice_left=0.0
	_enter("drift",rules.drift,"跟船走 · 站在船后青带接箭")
	g.fx("ring",boat,g.MINT,0.29,rules.cover)
	g.fx("ring",source,g.GOLD,0.25,foe.r+12)
	g.play_fx("raise")

func _move(age):
	progress=clampf(age/duration,0.0,1.0)
	left=maxf(0.0,duration-age)
	boat=end_pos if left<=0 else start.lerp(end_pos,progress)
	source.y=boat.y
	foe.p=source
	foe.push=Vector2.ZERO

func seal(g):
	if phase!="drift" or shots>=rules.shots.size() or sealed: return
	sealed=true
	g.fx("frost_ring",source,g.HUES[g.CROW],0.33,rules.cover)
	g.play_fx("frost")

func _shoot(g):
	shots+=1
	# The string holds one volley even if a fox shatters the archer's ice.
	if sealed:
		sealed=false
		foe.ice=0
		sweep_flash=0.0
		g.fx("sever",source,g.HUES[g.CROW],0.35,12,boat)
		g.fx("frost_ring",boat,g.HUES[g.CROW],0.26,rules.cover)
		g.play_fx("crack")
		g.lantern.catch_arrow(g)
		return
	sweep_flash=rules.flash
	flash_boat=boat
	flash_source=source
	g.fx("ring",source,g.GOLD,0.19,32)
	g.play_fx("arrow")
	if covered(g.hero):
		blocks+=1
		g.fx("ring",boat,g.MINT,0.22,rules.cover)
		g.lantern.catch_arrow(g)
	elif g.invul<=0 and g.dash<=0:
		g.hurt(rules.source,-dir)

func tick(g,dt):
	if not active: return
	notice_left=maxf(0.0,notice_left-dt)
	if notice_left<=0: notice=""
	if foe!=null and foe.hp<=0: defeat(g,foe)
	if phase=="idle":
		sweep_flash=maxf(0.0,sweep_flash-dt)
		if index<rules.events.size() and g.elapsed+0.000001>=rules.events[index]:
			index+=1
			_spawn(g)
		return
	if phase=="drift":
		var age=duration-left
		# Sample each volley at its own position, even if a long frame
		# spans two deadlines. A reflected arrow may kill the caster.
		while shots<rules.shots.size() and until_shot()<=dt+0.000001:
			dt=maxf(0.0,dt-until_shot())
			age=rules.shots[shots]
			_move(age)
			_shoot(g)
			if foe==null: return
			if foe.hp<=0:
				defeat(g,foe)
				return
		if shots<rules.shots.size():
			_move(age+dt)
			sweep_flash=maxf(0.0,sweep_flash-dt)
			return
		_enter("open",rules.open,"灯船停靠 · 趁收弓反击")
	sweep_flash=maxf(0.0,sweep_flash-dt)
	left=maxf(0.0,left-dt)
	progress=1.0-left/duration
	if left<0.000001:
		_retire()
		g.lantern.stock=0
