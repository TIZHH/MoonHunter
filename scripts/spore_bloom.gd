extends RefCounted

static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/spore_bloom.json"))
var index=-1
var count=0
var hits=0
var notice=""
var notice_left=0.0

func clear():
	index=-1
	count=0
	hits=0
	notice=""
	notice_left=0.0

func fade(dt):
	notice_left=maxf(0.0,notice_left-dt)

func _ready(g):
	return g.mist.phase in ["grow","lock"]

func _aimed(g,node,mask,p,dir,w,combo):
	var radius=g.mist.rules.radius
	if mask==g.STAG and w.beam: radius+=w.width
	return g.sling.aim_at(g,node.p,radius,mask,p,dir,w,combo)

func _first_along(g,p,end):
	var best=INF
	var first=null
	for cap in g.mist.caps:
		if cap.state!="wild" or not g.sling.crosses(cap.p,g.mist.rules.radius,p,end,g.SHOT_RADIUS): continue
		var distance=p.distance_squared_to(cap.p)
		if distance<best:
			first=cap
			best=distance
	return first

func preview(g,node):
	if not g.manual or not _ready(g) or node.state!="wild": return false
	var mask=g.current()
	var w=g.next_weapon()
	if mask in [g.CROW,g.WOLF] and not w.get("focused",false):
		var lanes=int(w.count/2)
		for i in range(-lanes,lanes+1):
			var end=g.hero+g.aim.rotated(i*w.spread)*w.reach
			if is_same(_first_along(g,g.hero,end),node): return true
		return false
	if mask==g.STAG and w.get("radial",false):
		if node.p.distance_to(g.hero)>w.get("reach",g.ARC_REACH): return false
		for cap in g.mist.caps:
			if cap.state=="wild" and _aimed(g,cap,mask,g.hero,g.aim,w,g.combo): return true
		return false
	return _aimed(g,node,mask,g.hero,g.aim,w,g.combo)

func melee(g,mask,p,dir,w,combo):
	if not _ready(g): return
	var sub=g.pair[1-g.hand]
	var radial=mask==g.STAG and w.get("radial",false)
	if radial and not g.mist.caps.any(func(c):return c.state=="wild" and _aimed(g,c,mask,p,dir,w,combo)): return
	var touched=0
	for node in g.mist.caps:
		if node.state!="wild": continue
		if radial:
			if node.p.distance_to(p)>w.get("reach",g.ARC_REACH): continue
		elif not _aimed(g,node,mask,p,dir,w,combo): continue
		if g.mist.prime(g,node,mask,sub) and mask==g.STAG:
			g.fx("bolt",p,g.HUES[mask],0.21,1,node.p)
			touched+=1
			if not w.beam and (not radial or touched>=w.count): break

func projectile(g,b,old):
	if not _ready(g) or b.get("ignited_cap",false): return
	for node in g.mist.caps:
		if node.state!="wild" or not g.sling.crosses(node.p,g.mist.rules.radius,old,b.p,g.SHOT_RADIUS): continue
		if not g.mist.prime(g,node,b.mask,b.volley.mist_partner): continue
		# Ordinary pellets light one fuse, focused shots keep travelling.
		if not b.weapon.get("focused",false): b.ignited_cap=true
		return

func _inside(g,node,mask,p,axis):
	if node.state!="wild": return false
	if mask==g.WOLF:
		return g.sling.crosses(node.p,g.mist.rules.radius,p-axis,p+axis,g.crossing.wall_half_width)
	return node.p.distance_to(p)<=g.Book.technique(mask,-1).radius+g.mist.rules.radius

func skill_count(g):
	if not _ready(g) or g.next_card()>=0 or g.card_cd>0: return 0
	var mask=g.current()
	var center=g.hero
	var axis=Vector2.ZERO
	if mask==g.STAG:
		center=g.aimed_point(-1,null if g.manual else g.auto_target(g.hero,mask))
	elif mask==g.WOLF:
		var wall=g.fire_wall(g.hero,g.aim,-1)
		center=wall[0]
		axis=wall[1]
	var total=0
	for node in g.mist.caps:
		if _inside(g,node,mask,center,axis): total+=1
	return total

func cast(g):
	if not _ready(g): return
	var mask=g.current()
	if mask in [g.WOLF,g.STAG]: return # Use the actual wall and post in field().
	var center=g.hero
	for node in g.mist.caps:
		if _inside(g,node,mask,center,Vector2.ZERO): g.mist.prime(g,node,mask,g.pair[1-g.hand])

func field(g,z):
	if not _ready(g): return
	for node in g.mist.caps:
		if _inside(g,node,z.mask,z.p,z.axis): g.mist.prime(g,node,z.mask,z.mist_partner)

func _pull(g,node):
	var target=node.p
	for other in g.mist.caps:
		if other.state=="lit" and other.from==node.p:
			target=other.p
			break
	g.fx("ring",node.p,g.HUES[g.FOX],0.26,rules.pull)
	for e in g.enemies:
		if e.hp<=0 or e.p.distance_to(node.p)>rules.pull: continue
		e.push=(target-e.p).limit_length(rules.pull_max)
		g.fx("sever",e.p,g.HUES[g.FOX],0.25,8,e.p+e.push)

func _fire(g,node):
	var z=g.zone("wall",node.p,rules.fire_life)
	z.axis=node.from.direction_to(node.p)*rules.fire_length
	if z.axis==Vector2.ZERO: z.axis=Vector2.RIGHT*rules.fire_length
	z.mask=g.WOLF
	z.technique=g.Book.technique(g.WOLF,-1)
	z.mult=0.0
	g.fx("fireline",node.p-z.axis,g.FLAME,0.3,18,node.p+z.axis)

func burst(g,node):
	if index!=g.mist.index:
		clear()
		index=g.mist.index
	count+=1
	var sub=node.partner
	var p=node.p
	var power=g.power if g.current()==node.owner else g.other_power
	var radius=g.mist.rules.blast
	if sub==g.FOX: _pull(g,node)
	if sub==g.WOLF: _fire(g,node)
	var remote=null
	var nearest=rules.arc_reach
	for e in g.enemies:
		if e.hp<=0: continue
		var dist=e.p.distance_to(p)
		if dist>radius+e.r:
			if sub==g.STAG and dist<nearest:
				remote=e
				nearest=dist
			continue
		if e.get("mist_wave",-1)!=index:
			e.mist_wave=index
			e.mist_hits=0
		if e.mist_hits>=rules.hits_per_target: continue
		e.mist_hits+=1
		if e.mist_hits==1: hits+=1
		if sub==g.CROW: g.chill(e,3,sub,false)
		if sub==g.WOLF: g.ignite(e,0,sub,false)
		g.damage(e,rules.damage*power,false,node.owner)
	if remote!=null and remote.hp>0:
		g.fx("bolt",p,g.HUES[sub],0.21,1,remote.p)
		g.damage(remote,rules.arc_damage*power,false,sub)
	g.fx("frost_ring" if sub==g.CROW else "slam",p,g.MINT,0.28,radius)
	g.burst(p,g.HUES[sub],7)
	g.play_fx("boom" if count==1 else "crack")
	if count==1: g.impact_time=maxf(g.impact_time,0.045)
	notice="引爆 %d 株 · "%count
	if hits>0: notice+="命中 %d 名 · "%hits
	notice+=g.MASKS[sub]+rules.verbs[sub]
	notice_left=rules.notice
