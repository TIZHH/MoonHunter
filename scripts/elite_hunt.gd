extends RefCounted

# Persistent route data uses physical card indices. All combat state is wave-local.
const PRIEST=5
const TRAPPER=6
const NAMES=["林间小径","提灯祭司","缚地猎手"]
const WARD_RADIUS=252.0
const SHIELD=180.0
const CAST=1.3
const THORNS=3.2
const WIDTH=15.0
const GOLD=Color("ffc653")
const ROSE=Color("ff6b91")
var route=0
var source=-1
var copy_id=-1
var foe=null
var links=[]
var ward=0.0
var silence=0.0
var snare=0.0
var ends=[]
var reserved=0
var lantern=preload("res://scripts/ward_lantern.gd").new()
var swing={}
var relights=0
var last_ward=0.0
var briar=preload("res://scripts/briar.gd").new()
var victory_time=0.0

func save():
	return [route,source,copy_id]

static func valid(s):
	var a=s.get("hunt",[0,-1,-1])
	if not a is Array or a.size()!=3: return false
	for v in a:
		if not v is int: return false
	if a[0]==0: return a[1]==-1 and a[2]==-1
	if a[0] not in [1,2] or s.wave<2 or (s.wave==2 and s.mode!="fight"): return false
	var start=0 if s.starting_variant==preload("res://scripts/card_book.gd").BARE else 2
	if a[1]<0 or a[1]>=mini(start+2,s.collection.size()): return false
	if a[2]==-1: return true
	if s.wave<3 or a[2]<maxi(1,start) or a[2]>start+2 or a[2]>=s.collection.size(): return false
	return a[1]<a[2] and s.collection[a[2]]==s.collection[a[1]] and s.awake<a[2]

func reset(g):
	foe=null
	unlink()
	lantern.reset()
	swing.clear()
	relights=0
	last_ward=0.0
	ward=0.0
	silence=0.0
	snare=0.0
	reserved=0
	ends.clear()
	briar.reset()
	victory_time=0.0
	if not route or g.wave!=2: return
	var side=1 if g.hunt_seed & 4 else -1
	var origin=g.CENTER+Vector2(436*side,-112)
	# Keep the ordinary spawn and draft streams unchanged.
	var state=g.encounter_rng.state
	foe=g.spawn(PRIEST if route==1 else TRAPPER,origin)
	foe.cd=1.6
	if route==1 and g.free_build.active:
		# The pair facing the hunter lines up for a piercing attack. The
		# third guard sits on a side lane for fans and chain lightning.
		var axis=origin.direction_to(g.hero)
		var unit=lantern.rules.escort_offset
		var first=origin+axis*lantern.rules.escort_distance
		for at in [first,first+axis*unit*2,first+axis*unit+axis.orthogonal()*side*unit*2]:
			var guard=g.spawn(0,g.bound(at))
			guard.warded=true
			links.append(guard)
	else:
		for dy in [-76,0,76]:
			g.spawn(0,origin+Vector2(-97*side,dy))
	g.encounter_rng.state=state
	if route==1:
		ward=SHIELD
		lantern.new_ward()
		link(g)

func active():
	return foe!=null and foe.hp>0

func link(g):
	if not active() or route!=1 or silence>0 or ward<=0: return
	for ally in links.duplicate():
		if ally.hp<=0 or foe.p.distance_to(ally.p)>WARD_RADIUS:
			ally.erase("warded")
			links.erase(ally)
	for e in g.enemies:
		if links.size()==3: break
		if e.k<4 and e.hp>0 and not e.has("warded") and foe.p.distance_to(e.p)<=WARD_RADIUS:
			links.append(e)
			e.warded=true

func unlink():
	for e in links: e.erase("warded")
	links.clear()

func intercept(g,e,amount):
	if not active() or ward<=0 or foe.p.distance_to(e.p)>WARD_RADIUS: return amount
	var blocked=minf(ward,amount*0.7)
	ward-=blocked
	if ward<=0:
		unlink()
		g.fx("note",foe.p,GOLD,0.8,0,Vector2.ZERO,0,0,"破盾")
		g.play_fx("crack")
	return amount-blocked

func relight(g) -> bool:
	if not g.free_build.active or route!=1 or not active() or ward>0 or silence>0 or lantern.count>0: return false
	var r=lantern.rules
	if relights>=r.relight_limit or g.elapsed<last_ward+r.relight_delay: return false
	var available=0
	for e in g.enemies:
		if e.k<g.BOSS and e.hp>0 and e.p.distance_to(foe.p)<=WARD_RADIUS: available+=1
		if available>=2: break
	if available<2:
		var away=g.hero.direction_to(foe.p)
		var rear=foe.p+away*r.escort_distance
		var sites=[]
		for side in [-1,1]:
			var at=g.bound(rear+away.orthogonal()*side*r.escort_offset)
			if at.distance_to(g.hero)<r.safe_spawn or at.distance_to(foe.p)<foe.r: continue
			if not sites.is_empty() and at.distance_to(sites[0])<r.escort_offset: continue
			sites.append(at)
			if sites.size()+available>=2: break
		# Never summon a single stranded escort or replace a full pack.
		if sites.size()+available<2 or g.enemies.size()+sites.size()>g.MOB_LIMIT: return false
		for at in sites:
			g.spawn(0,at)
			reserved+=1
			g.fx("ring",at,GOLD,0.24,26)
	relights+=1
	last_ward=g.elapsed
	ward=SHIELD
	lantern.new_ward()
	link(g)
	g.fx("note",foe.p+Vector2.UP*38,GOLD,0.72,0,Vector2.ZERO,0,0,"金灯重燃")
	g.play_fx("raise")
	return true

func disrupt():
	unlink()
	lantern.new_ward()
	briar.reset()
	snare=0.0
	silence=2.6

func defeat(g):
	disrupt()
	lantern.clear_lights()
	victory_time=1.8
	if g.hp>0 and g.hp<8:
		g.hp+=1
		g.fx("note",g.hero,g.MINT,0.9,0,Vector2.ZERO,0,0,"生命 +1")
	g.fx("ring",foe.p,GOLD,0.48,140)
	g.play_fx("lantern")

func claim(g):
	if g.wave!=2 or foe==null or foe.hp>0 or copy_id>=0: return
	copy_id=g.collection.size()
	g.collection.append(g.collection[source])

func can_cut():
	return route==2 and active() and ends.size()==2 and (foe.windup>0 or snare>0)

# Both the bow and the preview use a swept segment. The gun can touch
# the vine with an outer pellet before the center of the volley arrives.
func crossing(start,finish,padding=0.0):
	var points=Geometry2D.get_closest_points_between_segments(start,finish,ends[0],ends[1])
	return points[1] if points[0].distance_to(points[1])<=WIDTH+padding else null

func catch_wall(g):
	if briar.burning: return
	for z in g.zones:
		if z.t<=0 or not z.get("briar_wall",false): continue
		var at=crossing(z.p-z.axis,z.p+z.axis,g.crossing.wall_half_width)
		if at!=null:
			briar.open(g,at,g.WOLF,z.briar_partner,true)
			return

func lock_trap(g,target):
	briar.reset()
	var axis=foe.dir.orthogonal()*198.0
	# Clip each half separately so a target near a wall stays on the telegraph.
	var p=g.bound(target)
	var dir=axis.normalized()
	ends=[p-dir*minf(axis.length(),g.charge_length(p,-dir)),p+dir*minf(axis.length(),g.charge_length(p,dir))]
	if ends[0].distance_to(ends[1])<50:
		ends=[g.bound(p-Vector2(198,0)),g.bound(p+Vector2(198,0))]
	foe.windup=CAST
	if g.free_build.active: catch_wall(g)
	g.play_fx("raise")

func raise_thorns(g):
	snare=THORNS
	if not g.free_build.active or not is_finite(g.next_spawn): return
	# Advance two regular reinforcements to the telegraphed tips.
	# Skip occupied tips rather than moving the ambushers onto the player.
	for tip in ends:
		if g.enemies.size()>=g.MOB_LIMIT: break
		if tip.distance_to(g.hero)<briar.rules.safe_spawn: continue
		var runner=g.spawn(0,tip)
		runner.thorn_run=ends[0].lerp(ends[1],0.5)
		reserved+=1
		g.fx("ring",tip,g.GOLD,0.23,25)

func run_vine(g,e,dt):
	if snare<=0 or e.p.distance_to(e.thorn_run)<1:
		e.erase("thorn_run")
		return false
	var step=dt*briar.rules.runner_speed*(0.72 if e.frost>0 else 1.0)
	e.p=e.p.move_toward(e.thorn_run,step)
	if e.p.distance_to(g.hero)<e.r+g.PLAYER_RADIUS: g.hurt("沿藤突袭",e.p-g.hero)
	return true

func tick(g,dt):
	victory_time-=dt
	if not active(): return
	silence-=dt
	if route==1:
		lantern.tick(g,dt)
		link(g)
	elif snare>0:
		briar.tick(g,dt)
		if snare>0:
			snare=maxf(0.0,snare-dt)
			if snare<=0: briar.reset()
