extends RefCounted

# Enemy shots remain ordinary projectiles for husks, ice crystals and guards.
# The special response is reserved for an actual parry, fire or a Wind cast.
func travel(g,b,old):
	var wall=g.fire_crossing(old,b.p,false)
	var trail=g.elements_tool.fire_crossing(old,b.p)
	if trail!=null and (wall==null or old.distance_squared_to(trail)<old.distance_squared_to(wall)):
		explode(g,b,trail,g.elements_tool.fire_owner,"火路截爆")
	elif wall!=null:
		explode(g,b,wall,g.WOLF,"火墙截爆")
	elif b.p.distance_to(b.coil_origin)>=g.coil.rules.burst.arm_distance and b.p.distance_to(g.hero)<g.SHOT_HIT_RADIUS:
		b.t=0
		g.hurt(g.coil.rules.burst.source,-b.v)

func reflect(g,b):
	var guard=g.coil.foe
	var landing=guard.p if guard!=null and guard.hp>0 else b.coil_origin
	explode(g,b,landing,g.FOX,"重弹反击",guard,"赤狐弹回")

func explode(g,b,landing,owner,caption,priority=null,method=""):
	# A borrowed slash may have removed this shot during update_shots.
	if b.get("detonated",false): return
	b.detonated=true
	b.counter_kind=caption if method.is_empty() else method
	b.t=0
	var rules=g.coil.rules.burst
	var hits=0
	if priority!=null and priority.hp>0:
		g.damage(priority,rules.damage,false,owner)
		hits+=1
	for e in g.enemies:
		if hits>=rules.limit: break
		if e.hp<=0 or e.k>=g.BOSS or is_same(e,priority): continue
		if landing.distance_squared_to(e.p)>pow(rules.radius+e.r,2): continue
		g.damage(e,rules.damage,false,owner)
		hits+=1
	var color=g.HUES[owner]
	if b.p.distance_to(landing)>2:
		g.fx("bolt",b.p,color,0.26,1,landing)
		g.fx("beam",b.p,g.GOLD,0.13,7,landing)
	g.fx("pulse",landing,color,0.28,rules.radius)
	g.fx("ring",landing,g.GOLD,0.22,54)
	g.fx("note",landing+Vector2.UP*25,g.GOLD,0.7,0,Vector2.ZERO,0,0,caption+" × "+str(hits) if hits else caption)
	g.burst(landing,g.FLAME,12)
	g.impact_time=maxf(g.impact_time,0.055)
	g.shaken=maxf(g.shaken,0.1)
	g.play_fx("boom")
