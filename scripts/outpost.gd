extends RefCounted

const FLAG=4
static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/outpost.json"))
var radius=rules.radius
var warning=rules.warning
var active=false
var phase="idle"
var p=Vector2.ZERO
var aim=Vector2.RIGHT
var dirs:Array[Vector2]=[]
var progress=0.0
var left=0.0
var owner=-1
var index=0
var captured=0
var fired=0
var next_shot=0.0
var occupied=false

func begin(enabled):
	active=enabled
	index=0
	captured=0
	_clear()

func _clear():
	phase="idle"
	owner=-1
	occupied=false
	progress=0.0
	left=0.0
	fired=0
	next_shot=0.0
	p=Vector2.ZERO
	aim=Vector2.RIGHT
	dirs.clear()

func _open(g,site):
	index+=1
	phase="open"
	p=Vector2(site[1],site[2])
	if g.hunt_seed & 512: p.x=2*g.CENTER.x-p.x
	aim=p.direction_to(g.hero)
	if aim==Vector2.ZERO: aim=Vector2.UP
	left=rules.window
	g.play_fx("ready")
	g.fx("ring",p,g.GOLD,0.42,radius)
	# The hunter can be waiting at the tower. Spawn the guard on the far side.
	var guards=0
	for e in g.enemies:
		if e.hp>0 and e.get("breed","")=="warden": guards+=1
	if guards>=rules.guards or g.enemies.size()>=g.MOB_LIMIT: return
	var side=1 if g.hero.x<p.x else -1
	var guard=g.foes.spawn(g,"warden",p+Vector2(side*rules.guard_gap,0))
	guard.post=p
	g.fx("ring",guard.p,g.RED,0.32,34)

func _capture(g):
	captured+=1
	owner=g.current()
	phase="held"
	left=rules.support
	progress=1.0
	g.play_fx("parry")
	g.fx("ring",p,g.HUES[owner],0.32,radius)
	g.fx("note",p+Vector2.UP*45,g.HUES[owner],0.72,0,Vector2.ZERO,0,0,"夺弩 · "+g.MASKS[owner])
	var stun=rules.guard_stun
	if g.thief.active and captured==1:
		stun=maxf(stun,rules.interval+g.thief.rules.delay)
	for e in g.enemies:
		if e.hp<=0 or e.get("breed","")!="warden" or e.post!=p: continue
		g.interrupt_attack(e,g.HUES[owner])
		e.breath=maxf(e.breath,stun)
		e.cd=maxf(e.cd,stun)
		g.fx("ring",e.p,g.GOLD,0.32,32)
	next_shot=g.elapsed

func _lock(g,bait):
	phase="hostile"
	left=warning
	aim=p.direction_to(bait.p if bait!=null else g.hero)
	if aim==Vector2.ZERO: aim=Vector2.UP
	for angle in rules.spread: dirs.append(aim.rotated(angle))
	g.play_fx("warning")

func tick(g,dt):
	if not active: return
	if phase=="idle":
		if index>=rules.sites.size(): return
		var site=rules.sites[index]
		if g.elapsed<site[0]: return
		_open(g,site)
	left=maxf(0,left-dt)
	if phase=="open":
		var bait=g.live_decoy()
		occupied=p.distance_to(g.hero)<=radius or (bait!=null and p.distance_to(bait.p)<=radius)
		# Standing and leaving a decoy can share the work, never double the rate.
		if occupied: progress+=dt/rules.capture
		if progress>=1.0-0.00001: _capture(g)
		elif left<=0: _lock(g,bait)
	if phase=="held":
		if fired<rules.shots and g.elapsed+0.00001>=next_shot:
			if fired!=1 or not g.thief.steal(g,self):
				aim=g.post_shot.fire(g,p,owner)
			fired+=1
			next_shot+=rules.interval
		if left<=0: _clear()
	elif phase=="hostile" and left<=0:
		for dir in dirs:
			g.projectile(p,dir*rules.speed)
			g.shots.back().outpost_arrow=true
		g.play_fx("arrow")
		_clear()
