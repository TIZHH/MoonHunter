extends RefCounted

static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/route_stages.json"))
const BRIDGE=1
const FORGE=2

var id=0
var lanes:Array[Rect2]=[]
var rects:Array[Rect2]=[]
var warning=false
var progress=0.0
var direction=Vector2.ZERO
var hint=""
var group_index=0
var hazard_index=0
var struck=false
var ignited=0
var frozen=0

func title_for(which:int) -> String:
	return rules[which].name

func begin(g,which:int):
	id=which
	g.kiln.begin()
	group_index=0
	hazard_index=0
	_clear_hazard()
	lanes.clear()
	if id==0: return
	# Share exact lane boundaries with the terrain and warning renderer.
	var axis=1 if id==BRIDGE else 0
	var size=g.FIELD.size
	size[axis]/=rules[id].lanes
	for i in int(rules[id].lanes):
		var p=g.FIELD.position
		p[axis]+=size[axis]*i
		lanes.append(Rect2(p,size))

func _clear_hazard():
	rects.clear()
	hint=""
	direction=Vector2.ZERO
	progress=0.0
	warning=false
	struck=false
	ignited=0
	frozen=0

func _group(g,rule,group):
	# Reflect offsets at the arena edges instead of clamping an ambush onto
	# the hunter. Scheduling consumes no RNG apart from actual enemy creation.
	var room=g.FIELD.grow(-rule.inset)
	for entry in group.foes:
		if g.enemies.size()>=g.MOB_LIMIT: break
		var total=0
		var same=0
		for e in g.enemies:
			if e.hp<=0 or not e.has("breed"): continue
			total+=1
			if e.breed==entry[0]: same+=1
		if total>=rule.foe_cap: break
		if same>=rule.breed_caps[entry[0]]: continue
		var offset=Vector2(entry[1],entry[2])
		for axis in 2:
			var point=g.hero[axis]+offset[axis]
			if point<room.position[axis] or point>room.end[axis]: offset[axis]*=-1
		var pos=g.hero+offset
		# Position existing smiths on the farther furnace. The near switch
		# opens an escape route and has a target even with no roaming mobs.
		if group.has("grate"):
			var choices=rule.hazards[int(group.grate)].lanes
			var side=1 if g.hero.x<=g.FIELD.get_center().x else -1
			var grate=lanes[int(choices[1 if side==1 else 0])]
			pos=grate.get_center()+Vector2(side*entry[1],entry[2])
		g.foes.spawn(g,entry[0],pos)
		g.fx("ring",pos,g.MINT if id==BRIDGE else g.FLAME,0.28,34)

func _warn(g,event):
	warning=true
	hint=event.hint
	direction=Vector2.RIGHT*event.dir if id==BRIDGE else Vector2.UP
	if event.get("follow",false):
		# Lock the player's lane once, leaving the whole warning to evade it.
		var index=floori((g.hero.y-g.FIELD.position.y)/lanes[0].size.y)
		rects.append(lanes[clampi(index,0,lanes.size()-1)])
	else:
		for index in event.lanes: rects.append(lanes[int(index)])
	if g.crab.active: g.crab.warn(g)
	if g.valve.active:
		g.valve.warn(g)
		g.kiln.warn(g)
	g.play_fx("warning")

# Keep the announced rectangles intact, but suppress fire and ignition
# on exactly the same strip the renderer marks as disconnected.
func disconnected(g,r):
	return (g.valve.safe and r==g.valve.lane) or (g.kiln.safe and r==g.kiln.lane)

func _inside(g,p):
	# The player can stand exactly on the bottom or right arena boundary.
	for r in rects:
		if disconnected(g,r): continue
		if p.x>=r.position.x and p.x<=r.end.x and p.y>=r.position.y and p.y<=r.end.y: return true
	return false

func _freeze_lane(g,rule,priority,safe):
	for e in g.enemies:
		if e.hp<=0 or e.ice>0 or e.immune>0: continue
		var towed=e.get("towed_until",0.0)>g.elapsed
		if towed!=priority or not _inside(g,e.p): continue
		g.chill(e,int(rule.freeze_layers),g.reversal.owner if towed else g.current())
		if e.ice<=0: continue
		e.push=direction*rule.foe_push
		frozen+=1
		if priority and g.tow.active: g.tow_assist.frozen(g,e,safe)
		if frozen>=rule.freeze_limit: break

func _apply(g,rule,dt):
	# Judge cover before a wave can shove the hunter into the pocket.
	var exposed=_inside(g,g.hero) and not g.crab.protects(g.hero)
	if exposed and g.dash<=0:
		if not struck and g.invul<=0:
			struck=true
			g.hurt(rule.source,-direction)
		if struck and id==BRIDGE:
			g.hero=g.bound(g.hero+direction*rule.push_speed*dt)
	if id==BRIDGE:
		# Towed enemies get first claim on the same six slots as the rest of the lane.
		if frozen<rule.freeze_limit and g.reversal.active: _freeze_lane(g,rule,true,not exposed)
		if frozen<rule.freeze_limit: _freeze_lane(g,rule,false,not exposed)
		return
	if ignited>=rule.ignite_limit: return
	# Leave existing fire ownership intact. New burns belong to the mask
	# that lured the enemy into the grate, including ordinary ice reactions.
	for e in g.enemies:
		if e.hp<=0 or e.burn>0 or not _inside(g,e.p): continue
		g.ignite(e,0,g.current())
		g.burst(e.p,g.FLAME,5)
		ignited+=1
		if ignited>=rule.ignite_limit: break

func tick(g,dt):
	if id==0: return
	var rule=rules[id]
	while group_index<rule.groups.size():
		var group=rule.groups[group_index]
		# Let the opening gust pass before the first valve lights.
		var at=rule.hazards[int(group.grate)].at if group.has("grate") else group.at
		if g.valve.active: at=group.get("valve_at",at)
		if g.elapsed<at: break
		_group(g,rule,group)
		group_index+=1
	while hazard_index<rule.hazards.size():
		var event=rule.hazards[hazard_index]
		var age=g.elapsed-event.at
		if age<0: return
		if age>=rule.warning+rule.duration:
			if g.crab.active: g.crab.finish(g)
			if g.valve.active: g.valve.finish(g)
			if g.kiln.active: g.kiln.begin()
			_clear_hazard()
			hazard_index+=1
			continue
		if rects.is_empty(): _warn(g,event)
		if age<rule.warning:
			progress=age/rule.warning
			return
		if warning:
			if g.valve.active: g.valve.ignite(g)
			if g.kiln.active: g.kiln.ignite()
			warning=false
			hint=rule.active_hint
			g.play_fx(rule.cue)
		progress=(age-rule.warning)/rule.duration
		_apply(g,rule,dt)
		return
