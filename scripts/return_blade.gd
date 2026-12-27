extends RefCounted

static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/return_blade.json"))

var phase="idle"
var origin=Vector2.ZERO
var dest=Vector2.ZERO
var p=Vector2.ZERO
var owner=-1
var heated=false
var claimed=false
var left=0.0
var duration=0.0
var progress=0.0
var notice_until=0.0
var hits=0
var fire_point=null
var mirror_point=null
var _mirror_passed=false
var _seen=[]

func reset():
	phase="idle"
	origin=Vector2.ZERO
	dest=Vector2.ZERO
	p=Vector2.ZERO
	owner=-1
	heated=false
	claimed=false
	left=0.0
	duration=0.0
	progress=0.0
	notice_until=0.0
	hits=0
	fire_point=null
	mirror_point=null
	_mirror_passed=false
	_seen.clear()

func _enter(next,seconds):
	phase=next
	duration=seconds
	left=duration
	progress=0.0

func launch(g,mask,site):
	reset()
	owner=mask
	origin=site
	p=origin
	_enter("aim",rules.aim)
	_preview(g)

func mirror_crossing(g,start,finish):
	if not g.reed.claimable() or not g.reed._crosses(start,finish): return null
	return Geometry2D.segment_intersects_segment(start,finish,g.reed.a,g.reed.b)

# A crossing is useful only if the returning edge reaches the water
# before the incoming arrow does. During tracking the pivot can still move.
func in_time(g,site,finish,contact,wait_time) -> bool:
	if contact==null or not g.reed.claimable(): return false
	var r=g.reed
	var available=r.left
	if r.phase=="track": available+=r.rules.lock
	if r.phase!="fly": available+=r.source.distance_to(r.pivot)/r.rules.speed
	var fraction=site.distance_to(contact)/maxf(0.0001,site.distance_to(finish))
	return wait_time+rules.duration*fraction<=available+0.00001

func can_claim(g) -> bool:
	if phase=="idle" or _mirror_passed: return false
	var delay=left if phase=="aim" else -progress*duration
	return in_time(g,origin,dest,mirror_point,delay)

func _preview(g):
	dest=g.hero
	fire_point=g.fire_crossing(origin,dest)
	mirror_point=mirror_crossing(g,origin,dest)

func _crossings(g,travel):
	if not heated and fire_point!=null and origin.distance_to(fire_point)<=travel+0.0001:
		heated=true
		g.fx("ring",fire_point,g.HUES[g.WOLF],0.17,26)
		g.burst(fire_point,g.HUES[g.WOLF],5)
	if not _mirror_passed and mirror_point!=null and origin.distance_to(mirror_point)<=travel+0.0001:
		# A crossing is spent even if the archer died or another action claimed the mirror.
		_mirror_passed=true
		if g.reed.claimable():
			claimed=g.reed.claim_blade(g,owner,mirror_point)

func _already_hit(e) -> bool:
	for prior in _seen:
		if is_same(e,prior): return true
	return false

func _sweep(g,old):
	if g.saw.active: g.saw_counter.blade(g,old,p)
	if g.pendulum.active: g.pendulum.cut(g,old,p,rules.width,owner,"回刃")
	var length=old.distance_to(p)
	var travelled=origin.distance_to(old)
	var before=hits
	# Resolve first contact in flight order, even if a single frame covers the whole path.
	# The bounded rescan skips enemies already killed by an earlier hit's ice shatter.
	while hits<int(rules.limit):
		var victim=null
		var first=INF
		for e in g.enemies:
			if e.hp<=0 or _already_hit(e): continue
			var reach=rules.width+e.r
			var fraction=0.0
			if old.distance_squared_to(e.p)>reach*reach:
				if length<=0.0: continue
				fraction=Geometry2D.segment_intersects_circle(old,p,e.p,reach)
				if fraction<0.0: continue
			if fraction<first:
				first=fraction
				victim=e
		if victim==null: break
		_crossings(g,travelled+length*first)
		_seen.append(victim)
		hits+=1
		g.hit(victim,rules.damage,owner,g.FIRE if heated else -1,false,origin)
		var color=g.HUES[g.WOLF] if heated else g.HUES[owner]
		g.fx("cut",victim.p,color,0.14,16,Vector2.ZERO,(dest-origin).angle())
		g.burst(victim.p,color,4)
	# The blade still traverses fire and the mirror after the last damage slot.
	_crossings(g,origin.distance_to(p))
	if hits>before:
		g.impact_time=maxf(g.impact_time,0.024)
		g.play_fx("crack")

func tick(g,dt):
	if phase=="idle" or dt<=0.0: return
	if phase=="aim":
		_preview(g)
		if dt+0.000001<left:
			left-=dt
			progress=1.0-left/duration
			return
		dt=maxf(0.0,dt-left)
		_enter("return",rules.duration)
		g.play_fx("pluck")
		if dt<0.000001: return
	left=maxf(0.0,left-dt)
	if left<0.000001: left=0.0
	progress=1.0-left/duration
	var old=p
	p=dest if left==0.0 else origin.lerp(dest,progress)
	_sweep(g,old)
	if left==0.0:
		notice_until=g.elapsed+rules.notice
		phase="idle"
		_seen.clear()
