extends RefCounted

static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/post_shot.json"))
var selected=[]

# The post remembers the claiming mask. Its bolts never go through the
# weapon hit path, so they cannot spend borrowed attacks or charge a fuse.
func fire(g,origin:Vector2,owner:int,priority=null) -> Vector2:
	var rule=rules[owner]
	if priority!=null and priority.hp<=0: priority=null
	# Only the hunter can intercept the fleeing thief.
	if g.thief.foe!=null: selected.append(g.thief.foe)
	var target=priority if priority!=null else g.nearest(origin,1800,selected)
	selected.clear()
	if target==null and owner==g.FOX:
		for b in g.shots:
			if b.mask!=-1 or b.t<=0: continue
			if target==null or origin.distance_squared_to(b.p)<origin.distance_squared_to(target.p): target=b
	var dir=origin.direction_to(target.p) if target!=null else Vector2.RIGHT
	if dir==Vector2.ZERO: dir=Vector2.RIGHT
	g.fx("ring",origin,g.HUES[owner],0.19,31)
	g.play_fx(rule.cue)
	if target==null:
		g.fx("ember",origin,g.HUES[owner],0.17,0,g.bound(origin+dir*96))
		return dir
	var power=g.power if owner==g.current() else g.other_power
	match owner:
		g.CROW,g.FOX: _line(g,origin,dir,owner,rule,power,priority)
		g.WOLF: _blast(g,origin,target.p,owner,rule,power,priority)
		g.STAG: _chain(g,origin,target,owner,rule,power)
	selected.clear()
	return dir

# Keep the closest eligible objects in stable distance order. At most four
# references survive the scan, even in a dense projectile volley.
func _keep(item,center,limit):
	var dist=center.distance_squared_to(item.p)
	var i=selected.size()
	while i>0 and center.distance_squared_to(selected[i-1].p)>dist: i-=1
	if i>=limit: return
	if selected.size()==limit: selected.pop_back()
	selected.insert(i,item)

func _line(g,origin,dir,owner,rule,power,priority):
	var length=INF
	for i in 2:
		if dir[i]>0: length=minf(length,(g.FIELD.end[i]-origin[i])/dir[i])
		elif dir[i]<0: length=minf(length,(g.FIELD.position[i]-origin[i])/dir[i])
	var end=origin+dir*length
	var color=g.HUES[owner]
	g.fx("beam",origin,color,0.24,rule.width,end)
	if owner==g.FOX:
		g.fx("sever",origin,color,0.2,rule.width,end)
		_cut_shots(g,origin,dir,rule)
	else: g.fx("ember",origin,color,0.19,0,end)
	# Reserve a hit for the Keeper even when the approach is packed with mobs.
	var limit=int(rule.limit)-int(priority!=null)
	for e in g.enemies:
		var delta=e.p-origin
		if e.hp<=0 or e.has("thief") or is_same(e,priority) or delta.dot(dir)<0 or absf(delta.cross(dir))>rule.width+e.r: continue
		_keep(e,origin,limit)
	if priority!=null: selected.push_front(priority)
	for e in selected:
		if e.hp<=0: continue
		var amount=rule.damage
		if owner==g.CROW:
			g.chill(e,int(rule.layers),owner,is_same(e,selected[0]))
			g.fx("ring",e.p,color,0.19,26)
		else:
			g.fx("cut",e.p,color,0.19,34,Vector2.ZERO,dir.angle())
			if e.ice>0:
				e.ice=0
				amount+=rule.shatter
				g.combo_hits[owner]+=1
				g.burst(e.p,g.WHITE,6)
				g.fx("frost_ring",e.p,g.HUES[g.CROW],0.23,43)
		g.damage(e,amount*power,false,owner)

func _cut_shots(g,origin,dir,rule):
	for b in g.shots:
		if b.mask!=-1 or b.t<=0: continue
		var delta=b.p-origin
		if delta.dot(dir)>=0 and absf(delta.cross(dir))<=rule.width:
			_keep(b,origin,int(rule.intercepts))
	if not selected.is_empty(): g.play_fx("parry")
	for b in selected:
		b.t=0
		g.shots.erase(b)
		g.parries+=1
		if b.get("gold_tail",false): g.reward_banner("截月破旗")
		g.fx("cut",b.p,g.GOLD,0.19,25,Vector2.ZERO,dir.angle())
	selected.clear()

func _blast(g,origin,center,owner,rule,power,priority):
	g.fx("ember",origin,g.FLAME,0.19,0,center)
	g.fx("pulse",center,g.FLAME,0.32,rule.radius)
	g.burst(center,g.GOLD,9)
	var limit=int(rule.limit)-int(priority!=null)
	for e in g.enemies:
		if e.hp>0 and not e.has("thief") and not is_same(e,priority) and center.distance_to(e.p)<=rule.radius+e.r: _keep(e,center,limit)
	if priority!=null: selected.push_front(priority)
	for e in selected:
		if e.hp<=0: continue
		# Only the primary impact can start the normal ice/fire reaction.
		g.ignite(e,0,owner,is_same(e,selected[0]))
		g.damage(e,rule.damage*power,false,owner)

func _chain(g,origin,target,owner,rule,power):
	if g.thief.foe!=null: selected.append(g.thief.foe)
	var burning=target.burn>0
	var cold=target.ice>0 or target.frost>0
	var source=origin
	for i in int(rule.limit):
		if target==null: break
		selected.append(target)
		g.fx("bolt",source,g.HUES[owner],0.23,1,target.p)
		if i>0:
			g.combo_hits[owner]+=1
			if burning: g.ignite(target,0,owner,false)
			elif cold: g.chill(target,int(rule.layers),owner,false)
		source=target.p
		g.damage(target,rule.damage*power,false,owner)
		if i+1<rule.limit: target=g.nearest(source,rule.reach,selected)
