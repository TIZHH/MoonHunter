extends RefCounted

static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/twin_tomb.json"))
var active=false
var index=0
var phase="idle"
var members=[null,null]
var ghost=Vector2.ZERO
var down_slot=-1
var left=0.0
var duration=0.0
var progress=0.0
var hint=""
var notice=""
var notice_left=0.0
var revived=false
var clears=0

func _close():
	ghost=Vector2.ZERO
	down_slot=-1
	left=0.0
	duration=0.0
	progress=0.0
	phase="idle" if members[0]==null and members[1]==null else "spent"
	hint="" if phase=="idle" else "余下守墓兽不会再复生"

func begin(enabled:bool):
	for i in 2:
		var e=members[i]
		if e!=null and e.hp>0:
			e.erase("tomb_slot")
			e.hp=0
		members[i]=null
	_close()
	active=enabled
	index=0
	clears=0
	revived=false
	notice=""
	notice_left=0.0

func _report(message):
	notice=message
	notice_left=rules.notice

func _spawn(g,slot,at,copy):
	var state=g.encounter_rng.state
	var e=g.spawn(0,at)
	g.encounter_rng.state=state
	e.tomb_slot=slot
	e.r=int(rules.radius)
	e.speed=rules.speed
	e.maxhp=rules.hp
	e.hp=rules.copy_hp if copy else rules.hp
	e.dir=at.direction_to(g.hero)
	if copy:
		e.tomb_copy=true
		e.contact_after=g.elapsed+rules.grace
	members[slot]=e
	g.fx("ring",at,g.RED if copy else g.GOLD,0.26,e.r+11)

func _pair(g):
	if g.enemies.size()+2>g.MOB_LIMIT: return
	var right=g.hero.x<g.CENTER.x or (g.hero.x==g.CENTER.x and index%2==1)
	var edge=rules.spread+rules.radius
	var y=clampf(g.hero.y,g.FIELD.position.y+edge,g.FIELD.end.y-edge)
	var x=g.hero.x+(rules.distance if right else -rules.distance)
	for i in 2:
		_spawn(g,i,Vector2(x,y+(rules.spread if i else -rules.spread)),false)
	phase="pair"
	revived=false
	hint="压低两兽血量 · 接连击破"
	notice=""
	notice_left=0.0
	g.play_fx("raise")

func _revival_point(g) -> Vector2:
	var room=g.FIELD.grow(-rules.radius)
	var at=ghost.clamp(room.position,room.end)
	if at.distance_to(g.hero)>=rules.safe: return at
	# A downed beast can be against a wall. Rotate the escape vector,
	# rather than clamping it back onto a hunter guarding the grave.
	var axis=g.hero.direction_to(at)
	if axis==Vector2.ZERO: axis=Vector2.RIGHT if g.hero.x<=g.CENTER.x else Vector2.LEFT
	for i in 8:
		var angle=ceili(i*0.5)*(1 if i%2 else -1)*PI/4
		var candidate=g.hero+axis.rotated(angle)*(rules.safe+0.1)
		if room.has_point(candidate): return candidate
	return g.CENTER

func _expire(g):
	if g.enemies.size()<g.MOB_LIMIT:
		var at=_revival_point(g)
		_spawn(g,down_slot,at,true)
		revived=true
		if at!=ghost: g.fx("bolt",ghost,g.GOLD,0.22,1,at)
		_report("守墓兽复生 · 不会再起")
		g.play_fx("warning")
	else:
		_report("残影已散")
	_close()

func defeat(g,e,owner):
	var slot=e.get("tomb_slot",-1)
	if not active or e.hp>0 or slot<0 or slot>=2 or not is_same(members[slot],e): return
	# Leave the corpse's copy flag intact for the kill/reward callback.
	members[slot]=null
	if phase=="pair":
		down_slot=slot
		ghost=e.p
		duration=rules.window
		left=duration
		progress=0.0
		phase="down"
		hint="趁残影未散 · 追杀另一只"
		g.fx("ring",ghost,g.GOLD,0.26,rules.radius+16)
		g.play_fx("pluck")
	elif phase=="down":
		var first=ghost
		_close()
		clears+=1
		# A sweep can deal lethal damage immediately. Neither beast is
		# eligible for a second resolution while that damage propagates.
		g.soul.arm(g,first,e.p,owner)
	else:
		_close()

func tick(g,dt):
	if not active: return
	notice_left=maxf(0.0,notice_left-dt)
	if notice_left<=0: notice=""
	# A despawn outside normal combat is not a credited kill.
	for i in 2:
		var e=members[i]
		if e!=null and (e.hp<=0 or not g.enemies.has(e)):
			members[i]=null
			_close()
	var due=false
	while index<rules.events.size() and g.elapsed+0.000001>=rules.events[index]:
		index+=1
		due=true
	if phase=="idle":
		if due: _pair(g)
		return
	if phase!="down": return
	left=maxf(0.0,left-dt)
	progress=1.0-left/duration
	if left<0.000001: _expire(g)
