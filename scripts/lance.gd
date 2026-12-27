extends RefCounted

static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/lance.json"))
var active=false
var echo=false
var phase="idle"
var members=[]
var marked=[false,false,false]
var marked_count=0
var dir=Vector2.ZERO
var end=Vector2.ZERO
var left=0.0
var duration=0.0
var progress=0.0
var lured=false
var hit=false
var notice=""
var notice_left=0.0
var breaks=0
var index=0
var owner=-1

func _enter(state,seconds):
	phase=state
	duration=seconds
	left=seconds
	progress=0.0

func _clear(retire:bool):
	_enter("idle",0.0)
	for e in members:
		e.erase("lancer")
		e.lured=false
		if retire and e.hp>0: e.hp=0
	members.clear()
	marked.fill(false)
	marked_count=0
	lured=false

func begin(enabled:bool):
	_clear(true)
	active=enabled
	echo=false
	dir=Vector2.ZERO
	end=Vector2.ZERO
	hit=false
	notice=""
	notice_left=0.0
	breaks=0
	index=0
	owner=-1

func begin_bell(g) -> float:
	begin(true)
	echo=true
	_spawn(g)
	return rules.track+rules.lock

func _aim(g):
	var bait=g.live_decoy()
	lured=bait!=null
	var y=bait.p.y if lured else g.hero.y
	var radius=members[0].r
	y=clampf(y,g.FIELD.position.y+radius,g.FIELD.end.y-radius)
	end=Vector2(g.FIELD.end.x if dir.x>0 else g.FIELD.position.x,y)
	for e in members:
		e.p.y=y
		e.lured=lured

func _spawn(g):
	if g.enemies.size()+marked.size()>g.MOB_LIMIT: return
	# From the farther side, alternating on a tie. The tail is within
	# straight-beam reach when the hunter starts in the middle of the field.
	var right=g.hero.x<g.CENTER.x or (g.hero.x==g.CENTER.x and index%2==1)
	dir=Vector2.LEFT if right else Vector2.RIGHT
	var x=maxf(g.CENTER.x,g.hero.x+rules.head_gap) if right else minf(g.CENTER.x,g.hero.x-rules.head_gap)
	var head=Vector2(x,g.hero.y)
	var state=g.encounter_rng.state
	for i in marked.size():
		var e=g.spawn(3,head-dir*rules.spacing*i)
		e.lancer=i
		e.hp=rules.hp
		e.maxhp=e.hp
		e.dir=dir
		members.append(e)
	g.encounter_rng.state=state
	hit=false
	_enter("track",rules.track)
	_aim(g)
	for e in members: g.fx("ring",e.p,g.GOLD,0.24,e.r+12)
	g.play_fx("raise")

func _open() -> bool:
	return active and (phase=="track" or phase=="lock")

func touch(g,e,mask=-1) -> bool:
	if not _open() or e==null or not e.has("lancer"): return false
	var slot=int(e.lancer)
	if slot<0 or slot>=members.size() or not is_same(e,members[slot]): return false
	if e.hp<=0: return break_rank(g,"击杀",mask)
	if marked[slot]: return false
	marked[slot]=true
	marked_count+=1
	g.fx("ring",e.p,g.MINT,0.21,e.r+12)
	g.burst(e.p,g.MINT,4)
	if marked_count==marked.size(): return break_rank(g,"合击",mask)
	g.play_fx("pluck")
	return true

func break_rank(g,reason:String,mask=-1) -> bool:
	if not _open(): return false
	owner=mask if mask>=0 else g.current()
	breaks+=1
	# Echo riders vanish without extra kill callbacks. The rider whose death
	# broke the rank still contributes its bolt, but is already being retired.
	for e in members:
		if echo and g.boss!=null:
			g.fx("bolt",e.p,g.MINT,0.31,1,g.boss.p)
		if e.hp<=0: continue
		if not echo:
			e.dismounted=e.lancer
			e.bound_until=maxf(e.get("bound_until",0.0),g.elapsed+rules.stun)
			e.weak=maxf(e.weak,rules.weak)
		g.fx("interrupt",e.p,g.MINT,0.28)
		g.burst(e.p,g.GOLD,5)
	_clear(echo)
	notice=reason+("破阵 · 回击守钟者" if echo else "破阵 · 落马易伤")
	# One shared charge, no reserve attacks, extra casts or reset of either E timer.
	if g.bond.enabled:
		g.bond.ready=true
		g.dash_cd=maxf(g.dash,0.0)
		g.fx("ring",g.hero,g.MINT,0.28,47)
		g.play_fx("ready")
	notice_left=rules.notice
	g.impact_time=maxf(g.impact_time,0.04)
	g.play_fx("crack")
	return true

func _rush(g,travel):
	var alive=false
	for e in members:
		if e.hp<=0: continue
		var old=e.p
		e.p=old+dir*travel
		# The warning is a horizontal strip for the hero's centre. Sweep
		# each rider separately so a fallen or frozen rider has no hitbox.
		if not hit and e.ice<=0 and g.invul<=0 and g.dash<=0:
			var along=(g.hero-old).dot(dir)
			if absf(g.hero.y-old.y)<=rules.width and along>=-e.r and along<=travel+e.r:
				hit=true
				g.hurt(rules.source,-dir)
		if (e.p-end).dot(dir)>=e.r:
			e.hp=0
			e.erase("lancer")
		else:
			alive=true
	if not alive or left<=0: _clear(true)

func tick(g,dt):
	if notice_left>0:
		notice_left=maxf(0.0,notice_left-dt)
		if notice_left<=0: notice=""
	if not active: return
	var due=false
	while not echo and index<rules.events.size() and g.elapsed+0.000001>=rules.events[index]:
		index+=1
		due=true
	if phase=="idle":
		if due: _spawn(g)
		return
	if _open():
		for e in members:
			if e.hp<=0 or e.ice>0:
				break_rank(g,"击杀" if e.hp<=0 else "冰封")
				return
	var step=minf(dt,left)
	left=maxf(0.0,left-dt)
	if left<0.000001: left=0.0
	progress=1.0-left/duration
	match phase:
		"track":
			_aim(g)
			if left<=0:
				_enter("lock",rules.lock)
				g.fx("ring",members[0].p,g.RED,0.26,rules.width)
				g.play_fx("warning")
		"lock":
			if left<=0:
				var tail=members.back()
				_enter("rush",(tail.p.distance_to(end)+tail.r)/rules.speed)
				g.play_fx("dash")
		"rush":
			_rush(g,step*rules.speed)
