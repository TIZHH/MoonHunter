extends RefCounted

static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/night_thunder.json"))

var _base
var _profile:Dictionary={}
var _direct:Array=[]
var _centers:Array[Vector2]=[]
var _wire_a=null
var _wire_b=null
var _wire_cd=0.0

func reset():
	_base=null
	_profile={}
	_direct.clear()
	_centers.clear()
	_clear_wire()

func profile(g,w) -> Dictionary:
	var r=rules.attack
	var reach=r.reach*g.free_build.reach()
	if is_same(w,_base) and _profile.reach==reach: return _profile
	_base=w
	_profile=w.duplicate()
	_profile.name=w.get("name",r.name)
	_profile.damage=r.damage
	_profile.interval=r.interval
	_profile.reach=reach
	if not w.has("shape") and not w.get("radial",false) and not w.get("beam",false): _profile.count=1
	return _profile

func _bolt(g,p,radius):
	var color=g.HUES[g.STAG]
	g.fx("bolt",p-Vector2(0,116),color,0.19,1,p)
	g.fx("ring",p,color,0.21,radius)
	g.burst(p,color,3)

func _near_tower(g,p,reach):
	for z in g.zones:
		if z.has("night_tower") and z.t>0 and z.p.distance_squared_to(p)<=reach*reach:
			return z
	return null

# Predict placement without changing aggro or snapping the cast to the hammer.
# The same merge can turn a good throw into a refresh outside the circle.
func hammer_site(g,guard):
	if not g.night.hammer.allows_counters(g,guard) or g.current()!=g.STAG or g.card_cd>0 or guard.windup<=0: return null
	var card=g.next_card()
	var point=g.hero
	if card==g.THROW:
		point=g.aimed_point(card,null if g.manual else g.auto_target(g.hero,g.STAG))
	elif card<0:
		var cut=g.tower_cut_site()
		if cut!=null: point=cut
	var tower=_near_tower(g,point,rules.tower.merge)
	if tower!=null: point=tower.p
	return point if point.distance_squared_to(guard.slam)<=g.SLAM_RADIUS**2 else null

# An off-line post within merge distance would refresh in place. Never
# advertise a remote interception there, even if the cursor is on the beam.
func _cut_position(g,cut,point,reach):
	if point.distance_squared_to(g.hero)>reach*reach: return null
	var post=_near_tower(g,point,rules.tower.merge)
	var site=post.p if post!=null else g.bound(point)
	return site if cut.on_link(g,site) else null

func cut_site(g):
	var cut=g.night.creatures.heal_cut
	if not cut.open(g,cut.lamp) or cut.on_link(g,g.hero): return null
	var card=g.next_card()
	if card==g.THROW:
		# Only preview the real throw. Its destination is never redirected.
		var point=g.aimed_point(card,null if g.manual else g.auto_target(g.hero,g.STAG))
		return _cut_position(g,cut,point,INF)
	if card>=0 or g.night.creatures.chime.caster!=null or g.grass_conduit(g.hero)>=0: return null
	var r=g.night.creatures.by_id.lantern
	if g.manual: return _cut_position(g,cut,g.cursor,r.tower_reach) if cut.on_link(g,g.cursor) else null
	var lamp=cut.lamp
	var a=lamp.p
	var b=lamp.patient.p
	var center=a.lerp(b,0.5)
	var site=_cut_position(g,cut,center,r.tower_reach)
	if site!=null: return site
	# Try the near end when the middle is beyond reach or a live post would
	# absorb the placement. A tiny inset avoids precision loss at the corners.
	var edge=a.direction_to(b)*minf(r.margin+0.1,a.distance_to(center))
	var first=a+edge
	var last=b-edge
	var near=Geometry2D.get_closest_point_to_segment(g.hero,first,last)
	site=_cut_position(g,cut,near,r.tower_reach)
	if site!=null: return site
	site=_cut_position(g,cut,first,r.tower_reach)
	return site if site!=null else _cut_position(g,cut,last,r.tower_reach)

# Roll direct damage only through staff_hit. All centers share the same
# secondary budget, and no direct target can take its own splash.
func strike(g,origin,target,w,mult,element,plus,feed):
	_direct.clear()
	_centers.clear()
	if w.get("beam",false):
		var path=g.Armory.beam_path(g.enemies,origin,target,w.reach,w)
		_direct.append_array(path.hits)
		g.fx("beam",origin,g.HUES[g.STAG],0.19,w.width,path.end)
	else:
		_direct.append(target)
		if w.get("radial",false):
			for i in range(1,int(w.count)):
				var other=g.nearest(origin,w.reach,_direct)
				if other==null: break
				_direct.append(other)
	var shape=w.get("shape",0)
	if shape==12:
		var jump=g.growth.card(g.STAG,12).jump*g.free_build.projectile_size()
		for i in range(1,int(w.count)):
			var other=g.nearest(_direct.back().p,jump,_direct)
			if other==null: break
			_direct.append(other)
	var learned=g.growth.owned[g.STAG]
	var r=rules.attack
	var radius=r.radius
	if 1 in learned: radius+=g.growth.card(g.STAG,1).radius_bonus
	radius*=g.free_build.projectile_size()
	var point:Vector2=target.p
	var previous=null
	for e in _direct:
		if e.hp<=0: continue
		_centers.append(e.p)
		if shape==12 and previous!=null:
			g.fx("bolt",previous.p,g.HUES[g.STAG],0.24,1,e.p)
			g.night.reactions.conduct(g,previous.p,e,previous.burn>0)
		else: _bolt(g,e.p,19 if shape==12 else radius)
		previous=e
		var amount=w.damage*mult
		if g.weapon_swing and 8 in learned:
			var solo=g.growth.card(g.STAG,8)
			if g.nearest(e.p,solo.radius,[e])==null:
				amount*=1.0+solo.bonus
				g.fx("bolt",e.p-Vector2(28,94),g.GOLD,0.18,1,e.p)
		g.staff_hit(e,amount,element,plus,feed,origin)
	if shape!=12: _splash(g,r.splash*g.power*mult,radius)
	if shape==13 and g.weapon_swing: g.night.forms.pool_at(g,point,radius,mult)
	_centers.clear()
	_direct.clear()
	if not g.weapon_swing: return
	if 2 in learned:
		var second=g.growth.card(g.STAG,2)
		# Zone expiry is processed before cooldown. Leave a margin for the last step.
		var z=g.zone("afterbolt",point,second.delay+1.0)
		z.mask=g.STAG
		z.cd=second.delay
		z.radius=radius
		z.damage=second.damage*g.power*mult
		g.fx("ring",point,g.HUES[g.STAG],second.delay,radius*0.55)
	if 3 in learned and target.hp>0:
		var boost=g.growth.card(g.STAG,3)
		var tower=_near_tower(g,point,range_of(g))
		if tower!=null:
			g.fx("bolt",tower.p-Vector2(0,44),g.HUES[g.STAG],0.21,1,point)
			g.damage(target,boost.extra*g.power*mult,false,g.STAG)

func _splash(g,amount,radius):
	var count=0
	for e in g.enemies:
		if e.hp<=0 or e in _direct: continue
		for point in _centers:
			if point.distance_squared_to(e.p)>(radius+e.r)**2: continue
			g.damage(e,amount,false,g.STAG)
			count+=1
			if count>=rules.attack.limit: return
			break

func echo(g,z):
	if z.get("spent",false): return
	z.spent=true
	z.t=0.0
	_bolt(g,z.p,z.radius)
	_centers.append(z.p)
	_splash(g,z.damage,z.radius)
	_centers.clear()

# A second placement at the same post refreshes the lifespan and grants an
# immediate shot. Recasting with a weaker echo never replaces a stronger tower.
func cast(g,origin,mult):
	var r=rules.tower
	var p=g.bound(origin)
	var z=_near_tower(g,p,r.merge)
	if z==null:
		var oldest=null
		var count=0
		for other in g.zones:
			if not other.has("night_tower") or other.t<=0: continue
			count+=1
			if oldest==null or other.t<oldest.t: oldest=other
		if count>=r.limit:
			oldest.t=0.0
			g.zones.erase(oldest)
		z=g.zone("post",p,r.life)
		z.night_tower=true
		z.mask=g.STAG
		z.mult=mult
	else:
		z.mult=maxf(mult,z.mult)
		z.t=r.life
		z.cd=0.0
	z.charged=true
	g.fx("ring",z.p,g.HUES[g.STAG],0.28,46)
	g.burst(z.p,g.HUES[g.STAG],6)
	g.play_fx("pluck")
	return z

func range_of(g) -> float:
	return rules.tower.radius*g.free_build.reach()

func _interval(g) -> float:
	if 5 in g.growth.owned[g.STAG]:
		return rules.tower.interval/g.growth.card(g.STAG,5).haste
	return rules.tower.interval

func _shoot(g,z) -> bool:
	var target=g.nearest(z.p,range_of(g))
	if target==null: return false
	g.fx("bolt",z.p-Vector2(0,44),g.HUES[g.STAG],0.17,1,target.p)
	g.damage(target,rules.tower.damage*z.mult*g.power,false,g.STAG)
	return true

func fire(g,z):
	if z.t<=0 or z.cd>0: return
	z.cd=_interval(g) if _shoot(g,z) else rules.tower.retry

# Reserve assistance adds an independent volley. It neither spends nor
# resets a pending automatic shot, including a post waiting to retry.
func salvo(g) -> int:
	if 6 not in g.growth.owned[g.STAG]: return 0
	var fired=0
	for z in g.zones:
		if z.t<=0 or not z.get("night_tower",false): continue
		if _shoot(g,z):
			fired+=1
			g.fx("ring",z.p-Vector2(0,44),g.GOLD,0.21,21)
	if fired>0: g.play_fx("zap")
	return fired

func _clear_wire():
	_wire_a=null
	_wire_b=null
	_wire_cd=0.0

func tick_wire(g,dt):
	var first=null
	var second=null
	if 7 in g.growth.owned[g.STAG]:
		for z in g.zones:
			if z.t<=0 or not z.get("night_tower",false): continue
			if first==null: first=z
			else:
				second=z
				break
	if second==null or first.p==second.p:
		_clear_wire()
		return
	# A replacement tower creates a new line. Refreshing the same post
	# keeps the old cadence, so an echo cannot force an extra wire hit.
	if not is_same(_wire_a,first) or not is_same(_wire_b,second):
		_wire_a=first
		_wire_b=second
		_wire_cd=0.0
	else:
		_wire_cd-=dt
		if _wire_cd>0.000001: return
	var r=g.growth.card(g.STAG,7)
	_wire_cd+=r.interval
	var hits=0
	for e in g.enemies:
		if e.hp<=0: continue
		var foot=Geometry2D.get_closest_point_to_segment(e.p,first.p,second.p)
		if foot.distance_squared_to(e.p)>(r.width+e.r)**2: continue
		g.damage(e,r.damage*g.power,false,g.STAG)
		g.burst(e.p,g.HUES[g.STAG],3)
		hits+=1
		if hits>=r.limit: break

func draw_wire(g):
	if _wire_a==null or _wire_b==null or _wire_a.t<=0 or _wire_b.t<=0: return
	var a:Vector2=_wire_a.p
	var b:Vector2=_wire_b.p
	var r=g.growth.card(g.STAG,7)
	var tint=g.HUES[g.STAG]
	var progress=clampf(1.0-_wire_cd/r.interval,0.0,1.0)
	var pulse=maxf(0.0,1.0-4.0*progress)
	g.draw_line(a,b,Color(tint,0.08+pulse*0.1),2*r.width)
	g.draw_line(a,b,Color(tint,0.78),3)
	if g.subtle:
		g.draw_dashed_line(a,b,g.WHITE,1,8)
		return
	var side=a.direction_to(b).orthogonal()
	var steps=maxi(2,ceili(a.distance_to(b)/20))
	var last=a
	for i in range(1,steps+1):
		var vertex=a.lerp(b,float(i)/steps)
		if i<steps:
			vertex+=side*(2+3*pulse)*(1 if i%2 else -1)
		g.draw_line(last,vertex,Color(g.WHITE,0.55+0.45*pulse),1.5)
		last=vertex
	g.diamond(a.lerp(b,0.5*progress),4,g.WHITE)
	g.diamond(b.lerp(a,0.5*progress),4,g.WHITE)

# Cast once per texture, even when an echo replaces a post on the same tile.
const PLINTH=[
	"......bbbbbbb......",
	"....bbddaaaddbb....",
	"....bcyywwwyycb....",
	".....bcbpppbcb.....",
	".....bdbpppbdb.....",
	"....bdcbpppbcdb....",
	"....bcybpppbycb....",
	"....bcybpppbycb....",
	"...bbdcbpppbcdbb...",
	"..bddccbbbbbccddb..",
	".bdccdddaaadddccdb.",
	".bcyyccdddddccyycb.",
	"bdcccbbcccccbbcccdb",
	"bccbbccbbbbbccbbccb",
	".bbbbbbbbbbbbbbbbb."
]
const HORN=[
	"...b..........",
	"..bwb.........",
	"..byb.........",
	"..byb..b......",
	"b.bybb.wb.....",
	"wbbyyb.yb.....",
	"byyyybbyb.....",
	".bbymyyb......",
	"...byyb.......",
	".b.byyb.......",
	".bybbyyb......",
	"..byybyyb.....",
	"...bbymyybb...",
	".....bbyyyyb..",
	".......bbymyyb",
	".........bbbyb"
]
const GEM=[
	".....b.....",
	"....bwb....",
	"...bwaab...",
	"..bwaaadb..",
	".bwaawadcb.",
	"bwaawwadccb",
	"bwaawaaaccb",
	"baawwwwwacb",
	"bdawwwwaacb",
	".bdaawaacb.",
	"..bdawacb..",
	"...bdwab...",
	"....bab....",
	".....b....."
]
var _plinth:Texture2D
var _antler:Texture2D
var _crystal:Texture2D

func draw(g,z):
	if z.t<=0: return
	if _plinth==null:
		_plinth=g.Pixels.texture(PLINTH,Color("95baff"))
		_antler=g.Pixels.texture(HORN,g.GOLD)
		_crystal=g.Pixels.texture(GEM,Color("af73ff"))
	var p:Vector2=z.p.round()
	var hue=g.HUES[g.STAG]
	var life=clampf(z.t/rules.tower.life,0.0,1.0)
	var charge=clampf(1.0-z.cd/_interval(g),0.0,1.0)
	var armed=z.get("charged",false)
	var tip=p-Vector2(0,45)
	if not g.subtle:
		tip.y+=roundf(sin(g.elapsed*4.5+p.x)*2.0)
		g.draw_arc(p,range_of(g),0,TAU,48,Color(hue,0.16),1.5)
		g.draw_circle(tip,18+5*charge,Color(hue,0.10))
		g.draw_circle(tip,13+3*charge,Color(hue,0.19))
	g.draw_arc(p,31,0,TAU,40,Color(g.INK,0.72),4)
	g.draw_arc(p,31,PI/2,PI/2+life*TAU,40,hue if z.t>1.5 else g.FLAME,2.5)
	for side in [-1,1]:
		var horn=p+Vector2(side*18,-39)
		g.sprite(_antler,horn,2,Color.WHITE if armed else Color("677396"),side>0)
		if armed:
			g.diamond(horn+Vector2(side*8,-12),3,g.WHITE)
		if not g.subtle and charge<0.23:
			var fork=horn+Vector2(side*4,0)
			g.draw_line(fork,fork+Vector2(-side*6,-5),g.WHITE,2)
			g.draw_line(fork+Vector2(-side*6,-5),tip,g.WHITE,2)
	g.sprite(_crystal,tip,2.5,Color("b3a7ee").lerp(Color.WHITE,charge))
	g.sprite(_plinth,p-Vector2(0,8),2.5)
	for i in 3:
		var socket=p-Vector2(3,8+4*i)
		g.draw_rect(Rect2(socket,Vector2(6,2)),g.WHITE if charge>(i+0.5)/3.0 else Color("69419e"))
