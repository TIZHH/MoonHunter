extends RefCounted

static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/night_thunder.json"))

var _base
var _profile:Dictionary={}
var _direct:Array=[]
var _centers:Array[Vector2]=[]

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
	if not w.get("radial",false) and not w.get("beam",false): _profile.count=1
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
	var learned=g.growth.owned[g.STAG]
	var r=rules.attack
	var radius=r.radius
	if 1 in learned: radius+=g.growth.card(g.STAG,1).radius_bonus
	var point:Vector2=target.p
	for e in _direct:
		if e.hp<=0: continue
		_centers.append(e.p)
		_bolt(g,e.p,radius)
		g.staff_hit(e,w.damage*mult,element,plus,feed,origin)
	_splash(g,r.splash*g.power*mult,radius)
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

func fire(g,z):
	if z.t<=0 or z.cd>0: return
	var r=rules.tower
	var target=g.nearest(z.p,range_of(g))
	if target==null:
		z.cd=r.retry
		return
	z.cd=r.interval
	g.fx("bolt",z.p-Vector2(0,44),g.HUES[g.STAG],0.17,1,target.p)
	g.damage(target,r.damage*z.mult*g.power,false,g.STAG)

func draw(g,z):
	var r=rules.tower
	var p:Vector2=z.p.round()
	var color=g.HUES[g.STAG]
	var tip=p-Vector2(0,44)
	if not g.subtle:
		g.draw_arc(p,range_of(g),0,TAU,48,Color(color,0.18),1.5)
	g.draw_arc(p,31,0,TAU*z.t/r.life,32,color,3)
	g.draw_rect(Rect2(p-Vector2(15,6),Vector2(30,10)),g.INK)
	g.draw_rect(Rect2(p-Vector2(11,7),Vector2(22,4)),color)
	g.draw_rect(Rect2(tip-Vector2(5,0),Vector2(10,37)),g.INK)
	g.draw_rect(Rect2(tip-Vector2(2,0),Vector2(4,37)),color)
	for i in 3:
		var charged=z.cd<=r.interval*(2-i)/3.0
		g.draw_rect(Rect2(p-Vector2(7,14+i*7),Vector2(14,3)),g.WHITE if charged else color)
	g.diamond(tip,17,g.GOLD if z.get("charged",false) else g.INK)
	g.diamond(tip,12,color)
	g.diamond(tip,6,g.WHITE)
