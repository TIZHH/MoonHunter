extends RefCounted

static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/bell_tomb.json"))
var active=false
var phase="idle"
var p=Vector2.ZERO
var start=Vector2.ZERO
var foe=null
var index=0
var left=0.0
var duration=0.0
var progress=0.0
var broken=false
var fired=false
var warning=false
var rays:Array[Vector2]=[]

func _enter(state,seconds):
	phase=state
	duration=seconds
	left=seconds
	progress=0.0

func clear(g):
	if not active: return
	active=false
	g.tomb.begin(false)
	g.soul.clear()
	for i in range(g.shots.size()-1,-1,-1):
		var b=g.shots[i]
		if b.mask==-1 and b.get("tomb_event",-1)==index:
			b.t=0
			g.shots.remove_at(i)
	foe=null
	p=Vector2.ZERO
	start=Vector2.ZERO
	broken=false
	fired=false
	warning=false
	rays.clear()
	_enter("idle",0.0)

func begin(g,_target:Vector2) -> float:
	clear(g)
	if g.tomb.active or g.boss==null or g.boss.hp<=0: return 0.0
	active=true
	index+=1
	foe=g.boss
	start=foe.p
	var side=1 if g.hero.x<=g.CENTER.x else -1
	p=g.CENTER+Vector2(side*rules.offset,0)
	_enter("step",rules.step)
	g.fx("ring",p,g.GOLD,rules.step,foe.r+14)
	g.play_fx("raise")
	return rules.step+rules.guard+rules.warn

func _guard(g):
	var f=g.tomb
	if g.enemies.size()+2>g.MOB_LIMIT:
		# Don't punish a player with a volley they cannot interrupt.
		_enter("rest",rules.warn)
		return
	f.begin(true)
	f.index=f.rules.events.size()
	g.soul.clear()
	for i in 2:
		f._spawn(g,i,p+Vector2((2*i-1)*rules.spread,0),false)
		var e=f.members[i]
		e.speed=rules.speed
		e.hp=rules.hp
		e.maxhp=rules.hp
		e.contact_after=g.elapsed+rules.grace
	f.phase="pair"
	f.hint="让两兽倒地的连线穿过守钟者"
	_enter("guard",rules.guard)
	g.play_fx("bell")

func _warn(g):
	warning=true
	_enter("guard",rules.warn)
	var axis=p.direction_to(g.hero)
	if axis==Vector2.ZERO: axis=Vector2.DOWN
	var count=int(rules.count)
	for i in count:
		rays.append(axis.rotated(TAU*i/count)*rules.shot_speed)
	g.fx("ring",p,g.RED,0.24,foe.r+20)
	g.play_fx("warning")

func _fire(g):
	warning=false
	fired=true
	_enter("rest",rules.rest)
	# No new downed pair can open after the final counter window.
	g.tomb.begin(false)
	for velocity in rays:
		g.projectile(p,velocity)
		g.shots.back().tomb_event=index
	g.fx("ring",p,g.GOLD,0.26,foe.r+14)
	g.play_fx("arrow")

func protected_by_pair(g):
	return phase=="guard" and g.tomb.phase=="pair"

func counter(g) -> bool:
	if phase!="guard" or broken or fired or g.tomb.clears<=0: return false
	if foe==null or foe.hp<=0 or not is_same(foe,g.boss): return false
	# Resolve before indirect damage can invoke any further death effects.
	broken=true
	warning=false
	rays.clear()
	_enter("rest",rules.weak)
	g.fx("slam",p,g.MINT,0.31,foe.r+48)
	g.play_fx("crack")
	g.damage(foe,rules.damage,false,g.soul.owner)
	if foe!=null and foe.hp>0: foe.weak=maxf(foe.weak,rules.weak)
	return true

func tick(g,dt) -> bool:
	if not active: return true
	if foe==null or foe.hp<=0 or g.hp<=0 or not is_same(foe,g.boss):
		clear(g)
		return true
	left=maxf(0.0,left-dt)
	if left<0.000001: left=0.0
	progress=1.0-left/duration
	if phase=="step":
		foe.p=start.lerp(p,smoothstep(0.0,1.0,progress))
		if left<=0:
			foe.p=p
			foe.dir=p.direction_to(g.CENTER)
			_guard(g)
		return false
	foe.p=p
	# Combat resolves the sweep after the enemy loop. Even on the final
	# warning frame it has priority over firing or clearing the encounter.
	if g.soul.pending: return false
	if phase=="guard":
		if g.tomb.phase=="down":
			# Even a last-frame down gets its full window. Don't despawn
			# its copy in the same frame in which the warning resumes.
			var wait=g.tomb.left+(g.tomb.rules.grace if warning else 0.0)
			if left<wait:
				duration+=wait-left
				left=wait
				progress=1.0-left/duration
			return false
		if not warning and (left<=0 or g.tomb.clears>0):
			_warn(g)
		elif warning and left<=0:
			_fire(g)
	elif left<=0:
		clear(g)
		return true
	return false
