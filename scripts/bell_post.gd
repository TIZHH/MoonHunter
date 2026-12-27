extends RefCounted

static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/bell_post.json"))
var windup:float=rules.window+rules.warning
var radius=rules.radius
var warning=rules.warning
var active=false
var phase="idle"
var hint=""
var p=Vector2.ZERO
var aim=Vector2.RIGHT
var dirs:Array[Vector2]=[]
var occupied=false
var progress=0.0
var left=0.0
var owner=-1
var fired=0

func clear():
	active=false
	phase="idle"
	hint=""
	p=Vector2.ZERO
	aim=Vector2.RIGHT
	dirs.clear()
	occupied=false
	progress=0.0
	left=0.0
	owner=-1
	fired=0

# Pick the first reachable ring with enough clearance. A cornered hunter
# may need the next ring to put the post beyond the Keeper's body.
func _site(g):
	var room=g.FIELD.grow(-radius)
	var best=g.CENTER
	var gap=-1.0
	for distance in rules.distances:
		for i in int(rules.directions):
			var candidate=(g.hero+Vector2.from_angle(TAU*i/rules.directions)*distance).clamp(room.position,room.end)
			if candidate.distance_to(g.hero)<radius*2: continue
			var separation=candidate.distance_to(g.boss.p)
			if separation>gap:
				gap=separation
				best=candidate
		if gap>=rules.clearance: break
	return best

func begin(g):
	clear()
	if g.boss==null or g.boss.hp<=0: return
	active=true
	phase="open"
	hint="进金圈或留假身 · 夺弩反击"
	p=_site(g)
	aim=p.direction_to(g.hero)
	left=rules.window
	g.fx("ring",p,g.GOLD,0.35,radius)
	g.play_fx("ready")

func _capture(g):
	phase="held"
	owner=g.current()
	hint=g.MASKS[owner]+"夺弩 · 连射守钟者"
	progress=1.0
	occupied=false
	left=rules.support
	g.play_fx("parry")
	g.fx("ring",p,g.HUES[owner],0.28,radius)
	g.fx("interrupt",g.boss.p,g.GOLD,0.4)

func _lock(g,bait):
	phase="hostile"
	hint="扇射锁定 · 侧移躲开红线"
	occupied=false
	left=warning
	aim=p.direction_to(bait.p if bait!=null else g.hero)
	if aim==Vector2.ZERO: aim=Vector2.UP
	for angle in rules.spread: dirs.append(aim.rotated(angle))
	g.play_fx("warning")

# True only on capture. Combat owns the boss pattern, windup and recovery.
func tick(g,dt) -> bool:
	if not active: return false
	if g.boss==null or g.boss.hp<=0:
		clear()
		return false
	var captured=false
	if phase=="open":
		var bait=g.live_decoy()
		occupied=p.distance_to(g.hero)<=radius or (bait!=null and p.distance_to(bait.p)<=radius)
		var spent=minf(dt,left)
		if occupied:
			spent=minf(spent,(1.0-progress)*rules.capture)
			progress+=spent/rules.capture
		dt-=spent
		left-=spent
		if progress>=1.0-0.00001:
			_capture(g)
			captured=true
		elif left<=0.00001: _lock(g,bait)
		else: return false
	left=maxf(0.0,left-dt)
	if phase=="held":
		while fired<rules.shots and rules.support-left+0.00001>=fired*rules.interval and g.boss.hp>0:
			aim=g.post_shot.fire(g,p,owner,g.boss)
			fired+=1
		if left<=0.00001 or g.boss.hp<=0: clear()
	elif phase=="hostile" and left<=0.00001:
		for dir in dirs:
			g.projectile(p,dir*rules.speed)
			g.shots.back().outpost_arrow=true
		g.play_fx("arrow")
		clear()
	return captured
