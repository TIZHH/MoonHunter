extends RefCounted

static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/grass_fire.json"))
# Fixed slots for the two light patches. A continuous fire cannot relight
# the same patch after a pounce until the source has left it.
var left=[0.0,0.0]
var frost=[0.0,0.0]
var rest=[0.0,0.0]
var blooms=0
var owners=[-1,-1]
var touching=[false,false]
var blasts=0
var hits=0

func clear():
	left.fill(0.0)
	frost.fill(0.0)
	rest.fill(0.0)
	blooms=0
	owners.fill(-1)
	touching.fill(false)
	blasts=0
	hits=0

func overlaps(g,point,center,axis):
	var foot=Geometry2D.get_closest_point_to_segment(point,center-axis,center+axis)
	return point.distance_squared_to(foot)<=pow(g.glade.rules.radius+g.crossing.wall_half_width,2)

func _source(g,point):
	var radius=g.glade.rules.radius
	for z in g.zones:
		if z.k!="wall" or z.t<=0: continue
		if overlaps(g,point,z.p,z.axis): return g.WOLF
	var trail=g.elements_tool
	for i in trail.trail_count:
		var p=trail.points[(trail.head+i)%trail.points.size()]
		if point.distance_squared_to(p)<=pow(radius+trail.rules.fire.radius,2):
			return trail.fire_owner
	return -1

# Test the original plant, not the extended rim of the frozen trap.
func _cross(g,i,a,b):
	var p=g.glade.patches[i]
	var foot=a if a==b else Geometry2D.get_closest_point_to_segment(p,a,b)
	return p.distance_squared_to(foot)<=g.glade.rules.radius**2

func _arc(g,i,p,dir,reach,arc):
	var delta=g.glade.patches[i]-p
	var angle=clampf(dir.angle_to(delta),-arc*0.5,arc*0.5)
	var ray=dir.rotated(angle)
	return _cross(g,i,p,p+ray*reach)

func lure_reminder(g) -> bool:
	var f=g.glade
	if f.index>=f.rules.events.size() or f.rules.events[f.index][0]-g.elapsed>=2.0: return false
	if g.CROW not in g.pair or g.WOLF not in g.pair: return false
	for i in f.patches.size():
		if frost[i]>0 and left[i]>0: return true
	return false

func can_prime(g,i):
	if rest[i]>0: return false
	var mask=g.current()
	var w=g.next_weapon()
	if mask==g.FOX:
		var sub=g.pair[1-g.hand]
		return sub in [g.CROW,g.WOLF] and _arc(g,i,g.hero,g.aim,w.reach,g.blade_arc(w,g.combo))
	if mask not in [g.CROW,g.WOLF]: return false
	var half=int(w.count/2)
	for lane in range(-half,half+1):
		if _cross(g,i,g.hero,g.hero+g.aim.rotated(lane*w.spread)*w.reach): return true
	return false

func _charge(g,i,mask,borrowed_arrow=false):
	if rest[i]>0: return
	# A borrowed arrow always adds fire, even when the crow aimed it.
	var cold=mask==g.CROW and not borrowed_arrow
	var times=frost if cold else left
	var fresh=times[i]<=0
	times[i]=rules.frost_duration if cold else rules.duration
	if not cold: owners[i]=mask
	if not fresh: return
	var p=g.glade.patches[i]
	var both=left[i]>0 and frost[i]>0
	var hue=g.HUES[g.CROW] if cold else g.FLAME
	var label="冰火萤草" if both else ("冰草 · 扩大拦截" if cold else "火草 · 近身诱扑")
	if borrowed_arrow: label="借箭点草 · 冰火萤草" if both else "借箭点草"
	g.fx("ring",p,hue,0.25,g.glade.rules.radius)
	var at=p+Vector2.UP*50
	if both:
		# Refresh the existing caption instead of printing two names on the same grass.
		for fx in g.effects:
			if fx.k=="note" and fx.p==at and fx.text in ["冰草 · 扩大拦截","火草 · 近身诱扑","借箭点草"]:
				fx.text=label
				fx.t=fx.life
				fx.c=g.WHITE
				g.play_fx("split")
				return
	g.fx("note",at,g.WHITE if both else hue,0.74,0,Vector2.ZERO,0,0,label)
	g.play_fx("frost" if cold else "ember")

func bolt(g,mask,a,b):
	if mask not in [g.CROW,g.WOLF]: return
	for i in g.glade.patches.size():
		if _cross(g,i,a,b): _charge(g,i,mask)

func slash(g,p,dir,reach,arc,sub):
	if sub==g.STAG and g.grass_wire.active:
		for i in g.glade.patches.size():
			if _arc(g,i,p,dir,reach,arc):
				g.grass_wire.charge(g,i)
				return
	if sub not in [g.CROW,g.WOLF]: return
	for i in g.glade.patches.size():
		if _arc(g,i,p,dir,reach,arc): _charge(g,i,sub)

func ring(g,origin,radius):
	for i in g.glade.patches.size():
		if g.glade.patches[i].distance_to(origin)<=radius+g.glade.rules.radius: _charge(g,i,g.CROW)

func tick(g,dt):
	for i in g.glade.patches.size():
		rest[i]=maxf(0.0,rest[i]-dt)
		var committed=g.glade.phase in ["lock","rush"] and i==g.glade.patch_index
		if not committed and not g.night.snare.holds_patch(g,i):
			left[i]=maxf(0,left[i]-dt)
			frost[i]=maxf(0,frost[i]-dt)
		var p=g.glade.patches[i]
		var source=_source(g,p)
		if source>=0 and not touching[i] and left[i]<=0 and rest[i]<=0:
			_charge(g,i,g.WOLF)
			owners[i]=source
		touching[i]=source>=0

func _scorch(g,e,owner):
	hits+=1
	g.damage(e,rules.damage,false,owner)
	if e.hp>0: g.ignite(e,0,owner,false)

func _freeze(g,source,i):
	frost[i]=0.0
	blooms+=1
	var p=g.glade.patches[i]
	var count=0
	if source.hp>0:
		g.chill(source,int(rules.frost_layers),g.CROW,false)
		count+=1
	for e in g.enemies:
		if count>=rules.frost_limit: break
		if is_same(source,e) or e.hp<=0 or e.k>=g.BOSS or e.has("hare"): continue
		if e.p.distance_squared_to(p)>(rules.frost_radius+e.r)**2: continue
		g.chill(e,int(rules.frost_layers),g.CROW,false)
		count+=1
	g.fx("frost_ring",p,g.HUES[g.CROW],0.32,rules.frost_radius)
	g.fx("note",p+Vector2.UP*60,g.HUES[g.CROW],0.82,0,Vector2.ZERO,0,0,"冰火齐发" if left[i]>0 else ("冰草减速" if not g.free_build.ranks.is_empty() else "冰草群冻"))
	g.play_fx("frost")

func trigger(g,source,index):
	# A red telegraph has committed to its interception radius. A later
	# ice arrow prepares the next trap instead of changing this strike.
	var cold=frost[index]>0 and (not (source.has("panther") or source.has("king")) or g.glade.frozen_trip)
	if not cold and left[index]<=0: return
	rest[index]=rules.after_trip
	if cold: _freeze(g,source,index)
	if left[index]<=0: return
	left[index]=0.0
	var owner=owners[index]
	owners[index]=-1
	var p=g.glade.patches[index]
	blasts+=1
	hits=0
	if source.hp>0: _scorch(g,source,owner)
	for e in g.enemies:
		if hits>=rules.limit: break
		if is_same(e,source) or e.hp<=0 or e.k>=g.BOSS or e.has("hare"): continue
		if p.distance_squared_to(e.p)<=pow(rules.radius+e.r,2): _scorch(g,e,owner)
	g.fx("pulse",p,g.FLAME,0.30,rules.radius)
	g.fx("ring",p,g.GOLD,0.25,rules.radius*0.66)
	g.burst(p,g.FLAME,12)
	var text="萤草爆燃 × %d"%hits if hits else "萤草爆燃"
	g.fx("note",p+Vector2.DOWN*85 if source.has("wisp") else p,g.GOLD,0.8,0,Vector2.ZERO,0,0,text)
	g.impact_time=maxf(g.impact_time,0.055)
	g.shaken=maxf(g.shaken,0.1)
	g.play_fx("boom")
