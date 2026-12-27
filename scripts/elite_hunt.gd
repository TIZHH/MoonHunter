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
	links.clear()
	ward=0.0
	silence=0.0
	snare=0.0
	ends.clear()
	victory_time=0.0
	if not route or g.wave!=2: return
	var side=1 if g.hunt_seed & 4 else -1
	var origin=g.CENTER+Vector2(436*side,-112)
	# Keep the ordinary spawn and draft streams unchanged.
	var state=g.encounter_rng.state
	foe=g.spawn(PRIEST if route==1 else TRAPPER,origin)
	foe.cd=1.6
	for dy in [-76,0,76]:
		g.spawn(0,origin+Vector2(-97*side,dy))
	g.encounter_rng.state=state
	if route==1:
		ward=SHIELD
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

func disrupt():
	unlink()
	snare=0.0
	silence=2.6

func defeat(g):
	disrupt()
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

func lock_trap(g,target):
	var axis=foe.dir.orthogonal()*198.0
	# Clip each half separately so a target near a wall stays on the telegraph.
	var p=g.bound(target)
	var dir=axis.normalized()
	ends=[p-dir*minf(axis.length(),g.charge_length(p,-dir)),p+dir*minf(axis.length(),g.charge_length(p,dir))]
	if ends[0].distance_to(ends[1])<50:
		ends=[g.bound(p-Vector2(198,0)),g.bound(p+Vector2(198,0))]
	foe.windup=CAST
	g.play_fx("raise")

func tick(g,dt):
	victory_time-=dt
	if not active(): return
	silence-=dt
	if route==1:
		link(g)
	elif snare>0:
		snare-=dt
		var nearest=Geometry2D.get_closest_point_to_segment(g.hero,ends[0],ends[1])
		if g.invul<=0 and nearest.distance_to(g.hero)<=WIDTH+g.PLAYER_RADIUS:
			g.hurt("荆棘封路",nearest-g.hero)
			snare=0.0
