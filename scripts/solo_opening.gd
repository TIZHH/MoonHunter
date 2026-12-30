extends RefCounted

# A fixed clock keeps threats legible. Only approach angles and lanes vary
# by seed. Skipped filler never consumes the next encounter's random stream.
const END=300.0
const EPS=0.000001
const KINDS={"charger":1,"archer":2,"armor":3,"guard":3,"captain":3}
var rules
var captain_at=INF
var active=false
var index=0
var boss=null
var trials=preload("res://scripts/solo_trials.gd").new()
var rng=RandomNumberGenerator.new()

func _init(table):
	rules=table
	for row in rules.events:
		if row.units.has("captain"): captain_at=row.at

func reset(g):
	active=g.elapsed<END
	boss=null
	index=0
	trials.clear()
	if not active: return
	while index<rules.events.size() and rules.events[index].at<g.elapsed-EPS:
		index+=1
	_schedule(g)

func _schedule(g):
	var d=g.night.director
	g.next_spawn=rules.events[index].at if index<rules.events.size() else END
	d.next_elite=INF
	d.next_panther=INF
	for i in range(index,rules.events.size()):
		if rules.events[i].units.has("panther"):
			d.next_panther=rules.events[i].at
			break

func busy(g):
	if not active: return false
	for e in g.enemies:
		if e.hp>0 and (e.windup>0 or e.charge>0): return true
	return false

func tick(g):
	if boss!=null:
		if g.elapsed>=g.captain.rules.leave_at: g.captain.tick(g,boss,0)
		if boss.hp<=0: boss=null
	trials.tick(g)
	if g.elapsed>=END:
		active=false
		trials.clear()
		boss=null

func draw(g):
	if not active: return false
	if boss!=null and boss.hp>0:
		return trials.draw_boss(g,boss)
	if g.feedback.notice>0: return false
	return trials.draw(g)

func ram(g,e,before):
	for target in g.enemies:
		if target.hp<=0 or target.k!=3 or target.has("open_role"): continue
		var foot=Geometry2D.get_closest_point_to_segment(target.p,before,e.p)
		if foot.distance_squared_to(target.p)>(target.r+e.r)**2: continue
		e.charge=0.0
		e.bound_until=g.elapsed+rules.ram_stun
		target.weak=maxf(target.weak,rules.ram_weak)
		g.fx("ring",target.p,g.MINT,0.28,target.r+18)
		g.play_fx("crack")
		return

func _make(g,role,p,row):
	var e=g.spawn(KINDS.get(role,0),p)
	e.contact_after=g.elapsed+rules.contact_grace
	match role:
		"captain":
			g.captain.setup(g,e)
			boss=e
			g.play_fx("raise")
		"pup","rage","ward":
			g.swarm.setup(g,e,role,row.at)
		"guard":
			e.night_elite=true
			e.opening_guard=true
			e.r=roundi(e.r*g.night.director.rules.elite_size)
			e.hp=row.hp
			e.maxhp=e.hp
			e.slam=Vector2.ZERO
			e.cd=0.6
		_:
			if role!="runner" and not KINDS.has(role):
				g.night.creatures.assign(g,e,role,1.0,1.0)
			else:
				e.speed*=g.night.director._speed(g)*(1.0+rules.speed_gain*row.at/END)
			var pair=rules.opening_hp[role]
			e.maxhp=lerpf(pair[0],pair[1],row.at/END)
			e.hp=e.maxhp
			if role=="archer": e.cd=0.75
			if role=="charger": e.cd=0.8
			if role=="armor" and row.units.has("lantern"): e.hp*=0.65
	return e

func _site(g,axis,lane,slot,role,row):
	var room=g.FIELD.grow(-33)
	var spacing=rules.spacing
	var step=slot
	var side=axis
	# Split later swarms and shell groups into near and far ranks.
	# Leave a vertical escape, folding both ranks to one side near a wall.
	var depth=lerpf(rules.distance,rules.press,row.at/END)
	if row.get("flanks",false) or role=="ward":
		if slot%2==1:
			side=-axis
			depth=rules.far
			lane=-lane
		step=floori(slot/2.0)
	elif slot%3==2 and role=="runner": side=-axis
	depth+=floorf(step/5.0)*spacing
	var line=[0,-1,1,-2,2][step%5]
	if row.units.has("lantern") and role=="armor": line=-3 if g.hero.y+lane>g.CENTER.y else 3
	if row.units.has("charger") and row.units.has("armor"):
		depth=rules.press if role=="armor" else rules.distance+spacing
		line=0
	var center=clampf(g.hero.y+lane,room.position.y+2*spacing,room.end.y-2*spacing)
	for attempt in 24:
		var y=center+line*spacing
		var x=g.hero.x+side*depth
		if not room.has_point(Vector2(x,center)):
			side=-side
			x=g.hero.x+side*depth
		var p=Vector2(x,y)
		var free=room.has_point(p)
		if free:
			for other in g.enemies:
				if other.hp>0 and other.p.distance_squared_to(p)<(other.r+20)**2:
					free=false
					break
		if free: return p
		if attempt%5==4: depth+=spacing
		line=(line+3)%5-2
	return null

func pack(g):
	if index>=rules.events.size() or g.elapsed+EPS<rules.events[index].at: return
	var row=rules.events[index]
	var state=g.encounter_rng.state
	rng.seed=g.hunt_seed*1000003+50000+index
	g.encounter_rng.state=rng.state
	var axis=-1 if rng.randi_range(0,1)==0 else 1
	var lane=rng.randf_range(-108,108)
	if row.units.has("charger") and row.units.has("armor"): lane=0.0
	var targets=[]
	var slot=0
	var cap=int(rules.caps[floori(row.at/60)])
	for role in row.units:
		if role=="panther":
			g.night.director._panther(g)
			continue
		for i in int(row.units[role]):
			# Reserve room for timed enemies. A slow clear loses filler
			# instead of generating a backlog or skipping an entire test.
			if g.enemies.size()>=g.MOB_LIMIT: break
			if g.enemies.size()>=cap and role in ["runner","pup"] and not row.has("check") and not row.has("follow"): break
			var p=_site(g,axis,lane,slot,role,row)
			if p==null: break
			var e=_make(g,role,p,row)
			if row.has("follow") and row.follow==trials.mode: trials.targets.append(e)
			elif row.has("check") and role in ["pup","ward","guard"]: targets.append(e)
			slot+=1
	g.encounter_rng.state=state
	if not targets.is_empty(): trials.begin(row,index,targets)
	# If a crowded wall blocked any last ranks, keep the target reachable.
	if trials.mode=="group" and (row.has("follow") or row.get("check")=="group"):
		if index+1>=rules.events.size() or not rules.events[index+1].has("follow"):
			trials.goal=mini(trials.goal,trials.targets.size())
	elif row.has("tip"): trials.notice(g,row.tip,rules.tip_time)
	index+=1
	_schedule(g)

func snapshot(g):
	return {"captain":g.captain.snapshot(g,boss),"trial":trials.snapshot(g)}

func valid(g,elapsed,d):
	if not d is Dictionary or not g.captain.valid(g,d.get("captain")): return false
	if not d.captain.is_empty():
		if elapsed<captain_at or elapsed>=g.captain.rules.leave_at: return false
	return trials.valid(g,elapsed,d.get("trial"),rules)

func restore(g,d):
	# A checkpoint at the exact instant of a spawn is written after pack().
	if index<rules.events.size() and rules.events[index].at<=g.elapsed:
		index+=1
		_schedule(g)
	if d.is_empty(): return
	boss=g.captain.restore(g,d.captain)
	trials.restore(g,d.trial,self)
