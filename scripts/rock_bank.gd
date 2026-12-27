extends RefCounted

static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/rock_bank.json"))
var notice=""
var notice_left=0.0
var count=0
var owner=-1
var partner=-1
var bounces=0
var jumps=0
var _path=PackedVector2Array()
var _seen=[]
var _speed=0.0
var _power=1.0
var _radius=0.0

func clear():
	notice=""
	notice_left=0.0
	count=0
	owner=-1
	partner=-1
	bounces=0
	jumps=0
	_path.clear()
	_seen.clear()

func fade(dt):
	notice_left=maxf(0.0,notice_left-dt)

func near(g):
	return g.hero.distance_to(g.roller.p)<=rules.reach

func width(g):
	if g.roller.phase=="return": return _radius
	return rules.wide if g.growth.WIDE in g.growth.owned[g.current()] else g.roller.rules.radius

func reinforce(g):
	clear()
	var f=g.roller
	# Break the formation on the opposite bank. No enemies spawn on the hunter.
	for i in [-1,0,1]:
		var spot=f.origin+i*f.dir.orthogonal()*rules.guard_gap
		if g.enemies.size()>=g.MOB_LIMIT or spot.distance_to(g.hero)<rules.safe: continue
		var e=g.spawn(3 if i==0 else 0,spot)
		e.bound_until=g.elapsed+rules.guard_pause
		g.fx("ring",spot,g.GOLD,0.32,25)

func preview(g):
	var f=g.roller
	if f.phase=="return":
		var rest=_path.duplicate()
		rest[0]=f.p
		return rest
	var result=PackedVector2Array()
	if f.phase!="stun": return result
	var room=f.arena(g)
	var p=f.p
	var aim=g.cursor
	if g.bell_kind==g.ROLLER and g.bell_roller.armed and aim.distance_to(g.bell_roller.guide)<=g.bell_roller.rules.snap:
		aim=g.bell_roller.guide
	var d=p.direction_to(aim) if p.distance_to(aim)>5 else -f.dir
	# Fold outward aims back into the court. A ray through an exact corner
	# reflects both axes in one hit, just as the on-screen guide shows.
	if d.dot(f.dir)>0: d=d.bounce(f.dir)
	if absf(d.dot(f.dir))<0.04: d=(d-f.dir*0.05).normalized()
	result.append(p)
	var legs=3 if g.growth.FOCUSED in g.growth.owned[g.current()] else 2
	for i in legs:
		var distance=Vector2(INF,INF)
		for axis in 2:
			if absf(d[axis])<0.00001: continue
			var edge=room.end[axis] if d[axis]>0 else room.position[axis]
			distance[axis]=(edge-p[axis])/d[axis]
		var step=minf(distance.x,distance.y)
		p=(p+d*step).clamp(room.position,room.end)
		for axis in 2:
			if distance[axis]<=step+0.01: d[axis]*=-1
		if p.distance_to(result[-1])>0.01: result.append(p)
	return result

func launch(g,skill):
	var f=g.roller
	if f.phase!="stun" or (not skill and not near(g)): return
	# Holding the attack button while the charge ends should not spend the
	# counter on a stray shot. Normal attacks and E still resolve as usual.
	if g.bell_kind==g.ROLLER and not g.bell_roller.preview(g): return
	var path=preview(g)
	if path.size()<2: return
	clear()
	_path=path
	_radius=width(g)
	owner=g.current()
	partner=g.pair[1-g.hand]
	_power=g.power
	# The keeper is only struck through the reflected core. Never tug or chill it.
	if g.bell_kind==g.ROLLER: _seen.append(g.boss)
	f.phase="return"
	f.lured=false
	f.duration=0.0
	for i in range(1,path.size()): f.duration+=path[i-1].distance_to(path[i])/rules.speed
	# Keep the final volley inside the 30 s act, even for a last-frame bank.
	_speed=rules.speed*maxf(1.0,f.duration/rules.max_duration)
	f.duration=minf(f.duration,rules.max_duration)
	f.left=f.duration
	f.progress=0.0
	g.fx("bolt",g.hero,g.HUES[owner],0.19,1,f.p)
	g.fx("ring",f.p,g.MINT,0.26,_radius)
	g.play_fx("parry")

func _sweep(g,start,end):
	if g.bell_kind==g.ROLLER:
		g.bell_roller.sweep(g,start,end,bounces,owner,_power,_radius)
	for e in g.enemies:
		if e.hp<=0 or not g.sling.crosses(e.p,e.r,start,end,_radius) or e in _seen: continue
		_seen.append(e)
		count+=1
		if partner==g.CROW:
			g.chill(e,3,partner,false)
			g.fx("frost_ring",e.p,g.HUES[partner],0.22,33)
		elif partner==g.STAG and jumps<rules.max_jumps:
			var other=g.nearest(e.p,rules.jump,_seen)
			if other!=null:
				g.fx("bolt",e.p,g.HUES[partner],0.22,1,other.p)
				g.damage(other,rules.lightning*_power,false,partner)
				jumps+=1
		g.damage(e,rules.damage*_power,false,owner)
		g.burst(e.p,g.HUES[owner],4)
		if count==1: g.impact_time=maxf(g.impact_time,0.04)

func _rebound(g):
	bounces+=1
	var p=_path[0]
	g.burst(p,g.HUES[partner],8)
	g.fx("ring",p,g.HUES[partner],0.27,rules.pull if partner==g.FOX else _radius)
	g.play_fx("thud")
	if partner!=g.FOX: return
	# Pull towards the outgoing leg, not the wall already behind the beast.
	var focus=p.move_toward(_path[1],rules.pull*0.5)
	for e in g.enemies:
		if e.hp<=0 or e.k==g.BOSS or e.p.distance_to(p)>rules.pull: continue
		e.push=focus-e.p
		g.fx("sever",e.p,g.HUES[partner],0.23,9,focus)

func tick(g,dt):
	var f=g.roller
	var distance=dt*_speed
	f.left=maxf(0.0,f.left-dt)
	f.progress=1.0-f.left/f.duration
	while distance>0.0 and _path.size()>1:
		var old=f.p
		var step=old.distance_to(_path[1])
		f.dir=old.direction_to(_path[1])
		f.p=old.move_toward(_path[1],distance)
		_sweep(g,old,f.p)
		if f.p!=_path[1]: return
		distance-=step
		if partner==g.WOLF and _path[0].distance_to(f.p)>1:
			var z=g.zone("wall",_path[0].lerp(f.p,0.5),rules.fire)
			z.mask=partner
			z.axis=(f.p-_path[0])*0.5
			z.technique=g.Book.technique(partner,g.FUSE)
			z.mult=0.0
			g.fx("fireline",_path[0],g.FLAME,0.25,18,f.p)
		_path.remove_at(0)
		if _path.size()>1: _rebound(g)
	if _path.size()>1: return
	f.phase="idle"
	_seen.clear()
	g.fx("slam",f.p,g.HUES[owner],0.26,_radius)
	g.play_fx("thud")
	notice="反弹 %d 次 · 碾中 %d 名 · "%[bounces,count]+g.MASKS[partner]+rules.verbs[partner]
	notice_left=rules.notice
