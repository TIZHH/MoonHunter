extends RefCounted

const Contact=preload("res://scripts/night_wall_contact.gd")
# A spent blade still returns, but cannot consume another parry, shield or
# decoy slot. Normal enemy shots have mask -1 and friendly shots have mask >=0.
const SPENT=-2
var blade=null
var cut_at=-INF
var _struck=[]
var _targets=[]
var _entries=[]

func reset():
	blade=null
	cut_at=-INF
	_clear_path()

func _clear_path():
	_struck.clear()
	_targets.clear()
	_entries.clear()

func active():
	return blade!=null and blade.t>0 and blade.reaver.hp>0

func dangerous():
	return active() and not blade.spent

func duration(r):
	var distance=r.reach+r.overshoot
	return distance/r.out_speed+r.pause+(distance+r.flank)/r.back_speed+r.warning_gap

func aim(g,e,r):
	e.cut_owner=g.current()
	var side=e.dir.orthogonal()
	if side.dot(g.CENTER-e.p)<0: side=-side
	e.reaver_flank=g.bound(e.p+side*r.flank)
	# Clip the entire ray rather than clamping its x and y independently.
	var length=g.charge_length(e.p,e.dir,e.p.distance_to(e.lock)+r.overshoot)
	e.lock=g.bound(e.p+e.dir*length)

func _end_tip(g):
	var creatures=g.night.creatures
	var r=creatures.by_id.reaver
	if creatures.hint==r.name+" · "+r.tip: creatures.until=-INF

func launch(g,e,r):
	_end_tip(g)
	_clear_path()
	g.projectile(e.p,e.p.direction_to(e.lock)*r.out_speed)
	blade=g.shots.back()
	blade.reaver=e
	blade.cuts=0
	blade.spent=false
	blade.stage="out"
	blade.tip=e.lock
	blade.home=e.p
	blade.flank=e.reaver_flank
	blade.left=0.0
	g.play_fx("slash")

func sidestep(g,e,dt,speed):
	if not active() or not is_same(e,blade.reaver): return false
	if blade.stage=="out":
		e.p=g.bound(e.p.move_toward(blade.flank,dt*speed))
		blade.home=e.p
	if e.p!=blade.p: e.dir=e.p.direction_to(blade.p)
	return true

func cancel(g,e):
	_end_tip(g)
	if blade==null or not is_same(e,blade.reaver): return
	if blade.t>0:
		blade.t=0
		g.shots.erase(blade)
		g.fx("ring",blade.p,g.MINT,0.2,18)
	blade=null
	_clear_path()

func reflect(g,b,amount):
	if b.reaver.hp<=0: return
	b.reflected=true
	g.fx("rebound",b.p,g.GOLD,g.night.creatures.by_id.reaver.flash,0,b.reaver.p)
	g.damage(b.reaver,amount,false,g.FOX,b.p)

func _decoy(g,b,next,bait):
	if bait!=null and bait.caught<g.decoy.capacity:
		var caught=Contact.circle(b.p,next,bait.p,g.decoy.catch_radius)
		if caught>=0: return caught
	return INF

func _already_cut(foe):
	for other in _struck:
		if is_same(foe,other): return true
	return false

# The preview and the travelled segment use the same short, stable list.
# Equal entry times keep spawn order. An interception wins a tie.
func _trace(g,b,next,stop,r):
	_targets.clear()
	_entries.clear()
	var left=int(r.cut_limit)-b.cuts
	if left<=0 or stop<=0: return
	for foe in g.enemies:
		if not g.night.hammer.ordinary_runner(foe) or _already_cut(foe): continue
		var at=Contact.circle(b.p,next,foe.p,r.radius)
		if at<0 or at>=stop: continue
		var i=_entries.size()
		while i>0 and _entries[i-1]>at: i-=1
		if i>=left: continue
		if _entries.size()>=left:
			_entries.pop_back()
			_targets.pop_back()
		_entries.insert(i,at)
		_targets.insert(i,foe)

func targets(g,b):
	if not is_same(blade,b) or not dangerous() or b.stage=="out":
		_targets.clear()
		return _targets
	var stop=_decoy(g,b,b.home,g.live_decoy())
	_trace(g,b,b.home,stop,g.night.creatures.by_id.reaver)
	return _targets

func _cut(g,b,next,stop,r):
	_trace(g,b,next,stop,r)
	for foe in _targets:
		if foe.hp<=0: continue
		_struck.append(foe)
		b.cuts+=1
		cut_at=g.elapsed
		if b.cuts==1:
			g.night.recap.record(g,"reaver_cut")
			g.play_fx("crack")
			if not g.subtle: g.impact_time=maxf(g.impact_time,r.cut_stop)
		foe.bound_until=maxf(foe.get("bound_until",0.0),g.elapsed+r.cut_stagger)
		g.fx("reaver_cut",foe.p,g.MINT,r.cut_flash,foe.r,Vector2.ZERO,b.v.angle())
		g.damage(foe,r.cut_damage*g.power,false,b.reaver.cut_owner,b.p)
		# A kill can set off a mark and remove the thrower mid-step.
		if b.t<=0: return

func _contact(g,b,next,bait,r):
	if b.spent: return
	var hunter=Contact.circle(b.p,next,g.hero,r.radius) if g.invul<=0 else -1.0
	var caught=_decoy(g,b,next,bait)
	if b.stage=="back" and b.cuts<r.cut_limit:
		_cut(g,b,next,minf(caught,hunter if hunter>=0 else INF),r)
		if b.t<=0: return
	if caught<INF and (hunter<0 or caught<=hunter):
		b.t=0
		g.catch_decoy(bait,b.p.lerp(next,caught))
		return
	if hunter<0: return
	b.spent=true
	b.mask=SPENT
	g.hurt(r.name,-b.v)

# Advance at most three legs. Lock the return at the start of the pause,
# so a late shove cannot silently move the red line after it was shown.
func travel(g,b,dt,bait):
	if not is_same(blade,b) or b.reaver.hp<=0:
		b.t=0
		return
	var r=g.night.creatures.by_id.reaver
	var remaining=minf(dt,b.t)
	for i in 3:
		if remaining<=0: break
		if b.stage=="wait":
			var hold=minf(remaining,b.left)
			b.left-=hold
			remaining-=hold
			if b.left>0: break
			b.stage="back"
			b.v=b.p.direction_to(b.home)*r.back_speed
			if not b.spent: g.play_fx("slash")
			continue
		var out=b.stage=="out"
		var end=b.tip if out else b.home
		var speed=r.out_speed if out else r.back_speed
		var time=b.p.distance_to(end)/speed
		var next=end if remaining>=time else b.p.move_toward(end,speed*remaining)
		_contact(g,b,next,bait,r)
		if b.t<=0: return
		b.p=next
		if remaining<time: break
		if not out:
			b.t=0
			return
		remaining-=time
		b.home=b.reaver.p
		b.stage="wait"
		b.left=r.pause
		b.v=Vector2.ZERO
		if not b.spent: g.play_fx("raise")
	b.t-=dt
