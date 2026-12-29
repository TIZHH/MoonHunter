extends RefCounted

const Contact=preload("res://scripts/night_wall_contact.gd")
const MISS=Vector2(INF,-1)
const WIRE=-2

# Expanding frost can surround a runner before the swing. In that rim
# count the first approach to the plant, or the closest point on a glancing
# pass. A stationary runner or an outward push never spends the trap.
func _patch(a:Vector2,b:Vector2,p:Vector2,radius:float,base:float) -> float:
	var t=Contact.circle(a,b,p,radius)
	if t!=0.0 or radius<=base or a.distance_squared_to(p)<=base*base: return t
	t=Contact.circle(a,b,p,base)
	if t>0: return t
	var step=b-a
	var nearest=(p-a).dot(step)/step.length_squared()
	return nearest if nearest<=1.0 else -1.0

func contact(g,a:Vector2,b:Vector2) -> Vector2:
	var field=g.glade
	if not field.active or a==b: return MISS
	var locked=field.phase=="lock" or field.phase=="rush"
	var snare=g.night.snare
	var best=MISS
	for i in field.patches.size():
		if (locked and field.patch_index==i) or snare.holds_patch(g,i): continue
		var t=_patch(a,b,field.patches[i],field.patch_radius(g,i),field.rules.radius)
		if t>0 and t<best.x: best=Vector2(t,i)

	var wire=g.grass_wire
	if not wire.active or wire.left<=0 or (locked and field.wire_trip) or snare.holds_wire(g): return best
	# Only the physical link counts, never the longer lightning discharge.
	var start=field.patches[0]
	var end=field.patches[1]
	var entry=Contact.capsule(a,b,(start+end)*0.5,(end-start)*0.5,wire.rules.width)
	if entry<=0 or entry>=best.x or is_equal_approx(entry,best.x): return best
	# A wire endpoint hidden in a reserved plant must not spend the wire
	# when the runner crosses that plant. An exposed mid-span still works.
	var point=a.lerp(b,entry)
	for i in field.patches.size():
		if (locked and field.patch_index==i) or snare.holds_patch(g,i):
			if point.distance_squared_to(field.patches[i])<=field.patch_radius(g,i)**2: return best
	return Vector2(entry,WIRE)
