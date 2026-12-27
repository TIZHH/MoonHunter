extends RefCounted

const FOX=1
static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/briar.json"))
var opened=false
var center=Vector2.ZERO
var half:float=rules.half
var a=Vector2.ZERO
var b=Vector2.ZERO
var burning=false
var burn_time=0.0
var owner=-1
var partner=-1
var hits=0
var _axis=Vector2.ZERO
var _seen=[]

func reset():
	opened=false
	center=Vector2.ZERO
	half=rules.half
	a=Vector2.ZERO
	b=Vector2.ZERO
	burning=false
	burn_time=0.0
	owner=-1
	partner=-1
	hits=0
	_axis=Vector2.ZERO
	_seen.clear()

func _half(length:float,mask:int) -> float:
	return minf(length*0.5,rules.fox_half if mask==FOX else rules.half)

func preview(h,point:Vector2,mask:int) -> Vector2:
	if h.ends.size()!=2: return point
	var first:Vector2=h.ends[0]
	var span:Vector2=h.ends[1]-first
	var length=span.length()
	var margin=_half(length,mask)
	if length<=margin*2: return first+span*0.5
	var along=span/length
	return first+along*clampf((point-first).dot(along),margin,length-margin)

func open(g,point:Vector2,mask:int,reserve:int,wall=false) -> bool:
	var h=g.hunt
	if not h.active() or h.foe.k!=h.TRAPPER or h.ends.size()!=2: return false
	if h.snare<=0 and h.foe.windup<=0: return false
	if burning or (opened and not wall): return false
	if not opened:
		if mask<0 or mask>=rules.masks.size() or reserve<0 or reserve>=rules.masks.size(): return false
		var length=h.ends[0].distance_to(h.ends[1])
		if length<=0.0001: return false
		owner=mask
		partner=reserve
		center=preview(h,point,mask)
		half=_half(length,mask)
		_axis=h.ends[0].direction_to(h.ends[1])
		a=center-_axis*half
		b=center+_axis*half
		opened=true
	# Upgrading an existing opening preserves its origin, partner and hit budget.
	burning=wall or owner==g.WOLF or partner==g.WOLF
	var color=g.FLAME if burning else g.MINT
	g.fx("ring",center,color,0.26,37)
	g.burst(center,color,8)
	g.play_fx("ember" if burning else "parry")
	g.fx("note",center+Vector2.UP*28,color,0.68,0,Vector2.ZERO,0,0,"火藤通行" if burning else g.MASKS[partner]+"守口")
	return true

# Test the nearest point on the original thorn segment. The two cut edges
# are flat so their collision width matches the drawn gap, even near a wall.
func safe(point:Vector2) -> bool:
	return opened and (burning or absf((point-center).dot(_axis))<=half+0.0001)

func _eligible(g,e) -> bool:
	if e.hp<=0 or e.k>=g.BOSS or e.has("hare") or e.has("knot") or e.has("breed") or g.fixed_caster(e): return false
	for prior in _seen:
		if is_same(e,prior): return false
	return true

func _hit(g,e,mask:int,origin:Vector2,jump=false):
	var r=rules.masks[mask]
	var hue=g.HUES[mask]
	if e.has("thorn_run"):
		e.erase("thorn_run")
		e.bound_until=g.elapsed+rules.stagger
	_seen.append(e)
	hits+=1
	match mask:
		g.CROW:
			g.chill(e,int(r.layers),mask,false)
			g.fx("frost_ring",e.p,hue,0.2,24)
		g.FOX: g.fx("cut",e.p,hue,0.21,29,Vector2.ZERO,_axis.angle())
		g.WOLF: g.ignite(e,0,mask,false)
		g.STAG: g.fx("bolt",origin,hue,0.22,1,e.p)
	g.burst(e.p,hue,5)
	g.damage(e,r.jump_damage if jump else r.damage,false,mask)

func _jump(g,origin:Vector2):
	var reach=rules.masks[g.STAG].jump
	var best=reach*reach
	var victim=null
	for e in g.enemies:
		if not _eligible(g,e): continue
		var distance=origin.distance_squared_to(e.p)
		if distance>best: continue
		best=distance
		victim=e
	if victim!=null: _hit(g,victim,g.STAG,origin,true)

func tick(g,dt):
	var h=g.hunt
	if h.snare<=0 or not h.active() or h.ends.size()!=2: return
	if burning: burn_time+=dt
	var first:Vector2=h.ends[0]
	var last:Vector2=h.ends[1]
	if not burning and g.invul<=0:
		var nearest=Geometry2D.get_closest_point_to_segment(g.hero,first,last)
		if not safe(nearest) and nearest.distance_to(g.hero)<=h.WIDTH+g.PLAYER_RADIUS:
			g.hurt("荆棘封路",nearest-g.hero)
			h.snare=0.0
			reset()
			return
	if not opened or hits>=rules.limit: return
	var mask=g.WOLF if burning else partner
	var before=hits
	for e in g.enemies:
		if not _eligible(g,e): continue
		var point=Geometry2D.get_closest_point_to_segment(e.p,first,last)
		if not safe(point) or point.distance_to(e.p)>h.WIDTH+e.r: continue
		var origin=e.p
		_hit(g,e,mask,center)
		# A fuse or ice burst can interrupt or kill the trapper inside damage().
		if not opened or h.snare<=0 or not h.active(): return
		if mask==g.STAG and hits<rules.limit:
			_jump(g,origin)
			if not opened or h.snare<=0 or not h.active(): return
		if hits>=rules.limit: break
	if hits>before: g.play_fx(rules.masks[mask].cue)
