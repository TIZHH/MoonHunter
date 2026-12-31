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

func reset(g):
	index=0
	row=null
	age=0.0
	sent=0
	kills=0
	pools.clear()
	while index<rules.events.size() and _past(g.elapsed,rules.events[index]): index+=1

func _past(elapsed,event):
	return elapsed+EPS>=event.at+event.span+rules.breath

func busy():
	return row!=null and age<row.span

func sides(g,source):
	# Fold the two wings into a single approach near a wall. Both the
	# preview and the actual wave resolve against the current player.
	var margin=rules.inset+rules.distance+rules.bend*floori(rules.rows/2)
	if source!="both": margin+=3*rules.pitch
	if g.hero.x-g.FIELD.position.x<margin: return [1]
	if g.FIELD.end.x-g.hero.x<margin: return [-1]
	if source=="both": return [-1,1]
	return [-1] if source=="left" else [1]

func _make(g,pos,wave):
	var e=g.spawn(0,pos)
	g.swarm.setup(g,e,"pup")
	e.hp=row.hp
	e.maxhp=e.hp
	e.speed=row.speed
	e.contact_after=g.elapsed+rules.grace
	e.surge=index
	e.wave=wave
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
	var wings=sides(g,order[1])
	var room=g.FIELD.grow(-rules.inset)
	var mid=g.FIELD.get_center().y
	var state=g.encounter_rng.state
	g.encounter_rng.seed=g.hunt_seed*1000003+int(row.at)*100+wave
	# Each column forms a wedge. Interleaving left and right keeps the two
	# fronts balanced even when only a few slots remain under the cap.
	for depth in int(rules.depth):
		for i in int(rules.rows):
			var lane=ceili(i*0.5)*(1 if i%2==0 else -1)
			var distance=rules.distance+depth*rules.pitch+absi(lane)*rules.bend
			for side in wings:
				var pos=Vector2(g.hero.x+side*distance,mid+lane*rules.pitch)
				if not room.has_point(pos) or not _clear(g,pos): continue
				_make(g,pos,wave)
				left-=1
				if left==0: break
			if left==0: break
		if left==0: break
	g.encounter_rng.state=state
	if g.enemies.size()>first: g.play_fx("thud")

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
	if entering and age<0: g.play_fx("bell")
	while sent<row.waves.size() and age+EPS>=row.waves[sent][0]:
		var on_time=age-row.waves[sent][0]<=dt+EPS
		pools.append({"left":int(row.drops) if on_time else 0})
		if on_time: _send(g,sent)
		sent+=1
	if not entering and before<row.span and age>=row.span:
		g.night.loot.magnet()
		g.play_fx("ready")

func snapshot(g):
	var bodies=[]
	for e in g.enemies:
		if e.hp>0 and e.get("surge",-1)==index:
			bodies.append([e.wave,g.bound(e.p),e.hp,maxf(0,e.contact_after-g.elapsed)])
	return {"event":index,"kills":kills,"pools":pools.map(func(p): return p.left),"bodies":bodies}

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
	for body in data.bodies:
		if not body is Array or body.size()!=4: return false
		if not body[0] is int or body[0]<0 or body[0]>=counts.size(): return false
		counts[body[0]]-=1
		if counts[body[0]]<0: return false
		if not body[1] is Vector2 or not body[1].is_finite() or body[1]!=g.bound(body[1]): return false
		if not body[2] is float or not is_finite(body[2]) or body[2]<=0 or body[2]>event.hp: return false
		if not body[3] is float or not is_finite(body[3]) or body[3]<0 or body[3]>rules.grace+EPS: return false
	return true

func restore(g,data):
	index=data.event
	row=rules.events[index]
	age=g.elapsed-row.at
	sent=data.pools.size()
	kills=data.kills
	pools.clear()
	for n in data.pools: pools.append({"left":n})
	var state=g.encounter_rng.state
	for body in data.bodies:
		var e=_make(g,body[1],body[0])
		e.hp=body[2]
		e.contact_after=g.elapsed+body[3]
	g.encounter_rng.state=state
