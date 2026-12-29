extends RefCounted

const Contact=preload("res://scripts/night_wall_contact.gd")

# Check the original plant, never the wider rim of an ice trap. Preserve
# committed pounces and live wires, and do not refresh another mask's fire.
static func _plant(g,a,b,stop:float):
	if not g.night.active or not g.glade.active or g.grass_wire.left>0: return -1
	var field=g.glade
	var site=-1
	for i in field.patches.size():
		if g.grass.left[i]>0 or g.grass.rest[i]>0: continue
		if field.phase in ["lock","rush"] and field.patch_index==i: continue
		var t=Contact.circle(a,b,field.patches[i],field.rules.radius)
		if t>=0 and t<stop:
			stop=t
			site=i
	return site

static func _decoy(g,bait,a,b):
	if bait!=null and bait.caught<g.decoy.capacity:
		var t=Contact.circle(a,b,bait.p,g.decoy.catch_radius)
		if t>=0: return t
	return INF

# Preview the path if the hunter steps aside. Actual contact is authoritative
# because another arrow can be blocked, or a wire can light up mid-flight.
static func preview(g,source):
	if not source.has("ember_owner"): return -1
	var a=source.p
	var b
	if source.has("v"):
		if source.t<=0: return -1
		b=a+source.v*source.t
	else:
		if source.windup<=0 or source.rays.size()!=1 or source.has("volley_guard") or source.has("salvo"): return -1
		b=a+source.dir*g.night.crossfire.rules.line
	return _plant(g,a,b,_decoy(g,g.live_decoy(),a,b))

static func contact(g,shot,a,bait):
	var b=shot.p
	var hunter=Contact.circle(a,b,g.hero,g.SHOT_HIT_RADIUS)
	var decoy=_decoy(g,bait,a,b)
	var site=_plant(g,a,b,minf(decoy,hunter if hunter>=0 else INF))
	if site>=0:
		g.grass._charge(g,site,shot.ember_owner,true)
		return true
	if decoy<INF and (hunter<0 or decoy<=hunter):
		g.catch_decoy(bait,a.lerp(b,decoy))
		return true
	if hunter>=0:
		g.hurt("敌方弹幕",-shot.v)
		return true
	return false
