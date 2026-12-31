extends RefCounted

# Bursts replace regular packs on the absolute solo clock. Only the current
# surge owns a checkpoint, and a blocked wave never spills into the next one.
static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/solo_surge.json"))
const EPS=0.000001
var index=0
var row=null
var age=0.0
var sent=0
var kills=0
var pools=[]
var announced=[]
var gap_side=0
var gap_until=0.0
var gap_y=0.0

func reset(g):
	# Survivors turn into ordinary pursuers once the result banner clears.
	for e in g.enemies:
		if e.get("leader",false) and e.has("surge"): e.erase("leader")
	index=0
	row=null
	age=0.0
	sent=0
	kills=0
	pools.clear()
	announced=[]
	gap_side=0
	gap_until=0.0
	gap_y=0.0
	while index<rules.events.size() and _past(g.elapsed,rules.events[index]): index+=1

func _past(elapsed,event):
	return elapsed+EPS>=event.at+event.span+rules.breath

func busy():
	return row!=null and age<row.span

func sides(g,source):
	# Reserve a full sprint towards the announced edge during the lock.
	# When two wings are shown, the wider flank can take the back rows.
	var margin=rules.inset+rules.distance+g.hunter.walk_speed*g.free_build.speed()*rules.lock
	margin+=2*rules.pitch if source!="both" else rules.bend*floori(rules.rows/2)
	margin=minf(margin,g.FIELD.size.x*0.5)
	if g.hero.x-g.FIELD.position.x<margin: return [1]
	if g.FIELD.end.x-g.hero.x<margin: return [-1]
	if source=="both": return [-1,1]
	return [-1] if source=="left" else [1]

func _announce(g):
	if sent>=row.waves.size(): return
	var order=row.waves[sent]
	if announced.is_empty() or order[0]-age>rules.lock+EPS:
		announced=sides(g,order[1])

func preview(_g):
	return announced

func lane() -> int:
	if row==null or sent>=row.waves.size(): return 0
	var order=row.waves[sent]
	return int(order[3]) if order.size()>3 else 0

func leader_side(g):
	if row==null or not row.has("leader") or sent!=row.leader[0]: return 0
	var wings=preview(g)
	if wings.is_empty(): return 0
	return wings[0] if wings.size()==1 else int(row.leader[1])

func _make(g,pos,wave,wing):
	var e=g.spawn(0,pos)
	g.swarm.setup(g,e,"pup")
	e.hp=row.hp
	e.maxhp=e.hp
	e.speed=row.speed
	e.contact_after=g.elapsed+rules.grace
	e.surge=index
	e.wave=wave
	e.wing=wing
	e.rank_drops=pools[wave]
	return e

func _clear(g,pos):
	for other in g.enemies:
		if other.hp>0 and other.p.distance_squared_to(pos)<(other.r+g.swarm.rules.pup.radius+2)**2: return false
	return true

func _send(g,wave):
	var order=row.waves[wave]
	var limit=mini(int(row.cap),g.MOB_LIMIT-int(rules.reserve))
	var first=g.enemies.size()
	var left=mini(int(order[2]),limit-first)
	if left<=0: return
	var wings=preview(g)
	var mark=leader_side(g)
	var front=null
	# Reserve the first free place for the marked flank even near the cap.
	if mark==1 and wings.size()==2: wings=[1,-1]
	var room=g.FIELD.grow(-rules.inset)
	# Narrower ranks alternate between top and bottom. Both flanks share
	# the same clear half, including when the hunter hugs the side wall.
	var half=lane()
	var layout=rules.flank if half!=0 else rules
	var mid=g.FIELD.get_center().y+half*rules.flank.offset
	var state=g.encounter_rng.state
	g.encounter_rng.seed=g.hunt_seed*1000003+int(row.at)*100+wave
	# Each column forms a wedge. Interleaving left and right keeps the two
	# fronts balanced even when only a few slots remain under the cap.
	for depth in int(rules.depth):
		for i in int(layout.rows):
			var line=ceili(i*0.5)*(1 if i%2==0 else -1)
			var distance=rules.distance+depth*rules.pitch+absi(line)*rules.bend
			for side in wings:
				var pos=Vector2(g.hero.x+side*distance,mid+line*layout.pitch)
				if not room.has_point(pos) or not _clear(g,pos): continue
				var e=_make(g,pos,wave,side)
				if side==mark and (front==null or pos.distance_squared_to(g.hero)<front.p.distance_squared_to(g.hero)):
					front=e
				left-=1
				if left==0: break
			if left==0: break
		if left==0: break
	g.encounter_rng.state=state
	if front!=null:
		front.leader=true
		front.hp*=rules.leader_health
		front.maxhp=front.hp
	if g.enemies.size()>first: g.play_fx("thud")

func on_kill(g,e):
	kills+=1
	if not e.get("leader",false): return
	e.erase("leader")
	gap_side=e.wing
	gap_until=g.elapsed+rules.scatter.time
	gap_y=g.hero.y
	# Split about the hunter's current path, not the centre of the field.
	# At a wall retreat into the room, never pin a file across the exit.
	for other in g.enemies:
		if other.hp<=0 or other.get("surge",-1)!=index or other.wing!=gap_side: continue
		if other.get("leader",false): continue
		var sign_y=-1 if other.p.y<gap_y else 1
		if gap_y-g.FIELD.position.y<rules.scatter.clearance: sign_y=1
		elif g.FIELD.end.y-gap_y<rules.scatter.clearance: sign_y=-1
		other.scatter_dir=sign_y
		other.scatter_until=gap_until
	g.fx("ring",e.p,g.MINT,0.25,e.r+26)
	g.play_fx("crack")

func scatter_step(g,e,dt) -> bool:
	var left=e.get("scatter_until",0.0)-g.elapsed
	if left<=0: return false
	var r=rules.scatter
	var move_left=left-r.time+r.move_time
	if move_left>0:
		e.p=g.bound(e.p+Vector2(0,e.scatter_dir*r.spread*minf(move_left,dt)/r.move_time))
	return true

func tick(g,dt):
	if index>=rules.events.size(): return
	var event=rules.events[index]
	if g.elapsed+EPS<event.at-rules.preview: return
	if _past(g.elapsed,event):
		reset(g)
		return
	var d=g.night.director
	if not d.pressure._scheduled(g) or d.raids.reserves(g) or g.night.king.active: return
	var entering=row==null
	var before=age
	row=event
	age=g.elapsed-row.at
	_announce(g)
	if entering and age<0: g.play_fx("bell")
	while sent<row.waves.size() and age+EPS>=row.waves[sent][0]:
		var on_time=age-row.waves[sent][0]<=dt+EPS
		pools.append({"left":int(row.drops) if on_time else 0})
		if on_time: _send(g,sent)
		sent+=1
		announced=[]
		_announce(g)
	if not entering and before<row.span and age>=row.span:
		g.night.loot.magnet()
		g.play_fx("ready")

func snapshot(g):
	var bodies=[]
	for e in g.enemies:
		if e.hp>0 and e.get("surge",-1)==index:
			var split=e.get("scatter_until",0.0)>g.elapsed
			bodies.append([e.wave,g.bound(e.p),e.hp,maxf(0,e.contact_after-g.elapsed),
				e.wing,e.get("leader",false),e.scatter_until if split else 0.0,e.scatter_dir if split else 0])
	var data={"event":index,"kills":kills,"pools":pools.map(func(p): return p.left),
		"bodies":bodies,"sides":announced.duplicate()}
	if gap_until>g.elapsed: data.gap=[gap_side,gap_until,gap_y]
	return data

func _valid_gap(g,elapsed,data,event):
	if not event.has("leader") or data.kills==0: return false
	var gap=data.gap
	if not gap is Array or gap.size()!=3: return false
	if not gap[0] is int or gap[0] not in [-1,1]: return false
	if not gap[1] is float or not is_finite(gap[1]) or gap[1]<=elapsed or gap[1]>elapsed+rules.scatter.time+EPS: return false
	if not gap[2] is float or not is_finite(gap[2]) or gap[2]<g.FIELD.position.y or gap[2]>g.FIELD.end.y: return false
	return gap[1]-rules.scatter.time+EPS>=event.at+event.waves[int(event.leader[0])][0]

func valid(g,elapsed,data):
	if not data is Dictionary or not data.get("event") is int: return false
	if data.event<0 or data.event>=rules.events.size(): return false
	var event=rules.events[data.event]
	if elapsed+EPS<event.at-rules.preview or _past(elapsed,event): return false
	if not data.get("pools") is Array or not data.get("bodies") is Array: return false
	if data.bodies.size()>event.cap: return false
	if not data.get("kills") is int or data.kills<0: return false
	var counts=[]
	var planned=0
	for wave in event.waves:
		if elapsed-event.at+EPS>=wave[0]:
			counts.append(int(wave[2]))
			planned+=int(wave[2])
	if data.kills+data.bodies.size()>planned: return false
	if data.pools.size()!=counts.size(): return false
	for n in data.pools:
		if not n is int or n<0 or n>event.drops: return false
	# 0.178 used four fields per body and did not lock the next approach.
	var legacy=not data.has("sides")
	if not legacy:
		if not data.sides is Array: return false
		if counts.size()==event.waves.size():
			if not data.sides.is_empty(): return false
		elif data.sides not in [[-1],[1],[-1,1]]: return false
		elif data.sides.size()==2 and event.waves[counts.size()][1]!="both": return false
	if data.has("gap") and (legacy or not _valid_gap(g,elapsed,data,event)): return false
	var marked=false
	for body in data.bodies:
		if not body is Array or body.size()!=(4 if legacy else 8): return false
		if not body[0] is int or body[0]<0 or body[0]>=counts.size(): return false
		counts[body[0]]-=1
		if counts[body[0]]<0: return false
		if not body[1] is Vector2 or not body[1].is_finite() or body[1]!=g.bound(body[1]): return false
		var health=event.hp
		if not legacy:
			if not body[4] is int or body[4] not in [-1,1] or not body[5] is bool: return false
			if body[5]:
				if marked or data.has("gap") or not event.has("leader") or event.leader[0]!=body[0]: return false
				marked=true
				health*=rules.leader_health
			if not body[6] is float or not body[7] is int: return false
			if body[6]!=0.0:
				if not data.has("gap") or body[4]!=data.gap[0] or body[6]!=data.gap[1] or body[7] not in [-1,1]: return false
			elif body[7]!=0: return false
		if not body[2] is float or not is_finite(body[2]) or body[2]<=0 or body[2]>health: return false
		if not body[3] is float or not is_finite(body[3]) or body[3]<0 or body[3]>rules.grace+EPS: return false
	return true

func restore(g,data):
	index=data.event
	row=rules.events[index]
	age=g.elapsed-row.at
	sent=data.pools.size()
	kills=data.kills
	announced=data.get("sides",[]).duplicate()
	if not data.has("sides"): _announce(g)
	gap_side=0
	gap_until=0.0
	gap_y=0.0
	if data.has("gap"):
		gap_side=data.gap[0]
		gap_until=data.gap[1]
		gap_y=data.gap[2]
	pools.clear()
	for n in data.pools: pools.append({"left":n})
	var state=g.encounter_rng.state
	for body in data.bodies:
		var side=body[4] if body.size()>4 else (-1 if body[1].x<g.hero.x else 1)
		var e=_make(g,body[1],body[0],side)
		e.hp=body[2]
		e.contact_after=g.elapsed+body[3]
		if body.size()>4:
			if body[5]:
				e.leader=true
				e.maxhp*=rules.leader_health
			if body[6]>0:
				e.scatter_until=body[6]
				e.scatter_dir=body[7]
	g.encounter_rng.state=state
