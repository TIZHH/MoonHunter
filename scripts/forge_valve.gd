extends RefCounted

static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/forge_valve.json"))
var active=false
var foe=null
var safe=false
var failed=false
var frozen=false
var lane=Rect2()
var start=Vector2.ZERO
var target=Vector2.ZERO
var radius:float=rules.radius
var hint=""
var owner=-1
var successes=0
var last_event=-1

func begin(enabled:bool):
	_clear()
	active=enabled
	successes=0
	last_event=-1

func _clear():
	if foe!=null:
		# An expired event can be skipped entirely by a long frame. Retire its
		# runner without a blast, loot or a live core in the next hazard.
		foe.spent=true
		foe.hp=0
		foe=null
	safe=false
	failed=false
	frozen=false
	lane=Rect2()
	start=Vector2.ZERO
	target=Vector2.ZERO
	hint=""
	owner=-1

func finish(g):
	# Stage cleanup runs before enemy iteration, so release the spawn slot now.
	if foe!=null: g.enemies.erase(foe)
	_clear()

func _has_room(g):
	if g.enemies.size()>=g.MOB_LIMIT: return false
	var stage=g.stage.rules[g.stage.id]
	var total=0
	var cores=0
	for other in g.enemies:
		if other.hp<=0 or not other.has("breed"): continue
		total+=1
		if other.breed=="core": cores+=1
	return total<stage.foe_cap and cores<stage.breed_caps.core

func warn(g):
	if not active or g.stage.id!=g.stage.FORGE or not g.stage.warning: return
	var index=g.stage.hazard_index
	if index==last_event or index<0 or index>=rules.events.size() or not rules.events[index]: return
	last_event=index
	_clear()
	if g.stage.rects.is_empty() or not _has_room(g): return
	var best=INF
	for r in g.stage.rects:
		var distance=absf(r.get_center().x-g.hero.x)
		if distance<best:
			lane=r
			best=distance
	var y=clampf(g.hero.y,lane.position.y+rules.inset,lane.end.y-rules.inset)
	target=Vector2(lane.get_center().x,y)
	start=target+Vector2.DOWN*(rules.offset if y<lane.get_center().y else -rules.offset)
	var state=g.encounter_rng.state
	foe=g.foes.spawn(g,"core",start)
	g.encounter_rng.state=state
	foe.valve=true
	foe.hp=rules.hp
	foe.maxhp=foe.hp
	foe.speed=rules.offset/g.stage.rules[g.stage.id].warning
	foe.dir=start.direction_to(target)
	hint="击倒、冻结或挂引信 · 熄灭连线炉排"
	g.fx("ring",start,g.GOLD,0.26,32)
	g.fx("ring",target,g.FLAME,0.28,42)

func enemy(_g,e,dt):
	if not is_same(e,foe) or e.hp<=0: return
	if e.p!=target: e.dir=e.p.direction_to(target)
	e.p=e.p.move_toward(target,e.speed*dt)

func defeat(g,e,mask):
	if e.hp>0: return false
	return _cut(g,e,mask,false)

func freeze(g,e,mask):
	return _cut(g,e,mask,true)

func fuse(g,e,mask):
	return _cut(g,e,mask,false)

func _cut(g,e,mask,ice):
	if foe==null or not is_same(e,foe): return false
	# Detach before lethal damage. Its death callback and any status reaction
	# must see a spent core with neither a live valve nor a second fuse.
	foe=null
	safe=true
	frozen=ice
	owner=mask if mask>=0 else g.current()
	successes+=1
	e.spent=true
	e.mark=0
	e.gen=0
	e.burn=0
	var center=e.p
	if e.hp>0: g.damage(e,e.hp,false,owner)
	var color=g.HUES[g.CROW] if ice else g.MINT
	hint="断火成功 · 青色炉排可通行"
	g.fx("bolt",center,color,0.22,0,target)
	g.fx("frost_ring" if ice else "pulse",center,color,0.31,radius)
	g.fx("note",center,color,0.72,0,Vector2.ZERO,0,0,"霜爆断火" if ice else "反爆断火")
	g.burst(center,color,10)
	g.play_fx("crack" if ice else "boom")
	g.impact_time=maxf(g.impact_time,0.045)
	var hits=0
	for other in g.enemies:
		if other.hp<=0 or other.k>=g.BOSS or other.has("hare") or other.has("knot"): continue
		if other.get("breed","")=="core" or other.p.distance_squared_to(center)>radius*radius: continue
		if ice: g.chill(other,int(rules.layers),owner,false)
		g.damage(other,rules.damage,false,owner)
		hits+=1
		if hits>=rules.limit: break
	return true

func ignite(g):
	if foe==null: return
	# Only the fixed marked outlet detonates, even if the runner was displaced.
	var e=foe
	foe=null
	failed=true
	e.spent=true
	e.hp=0
	g.enemies.erase(e)
	hint="供火爆炸 · 避开燃烧的炉排"
	if e.p.distance_to(target)>1: g.fx("bolt",e.p,g.FLAME,0.16,1,target)
	g.fx("pulse",target,g.FLAME,0.31,radius)
	g.burst(target,g.FLAME,12)
	if g.dash<=0 and g.invul<=0 and target.distance_squared_to(g.hero)<=radius*radius:
		g.hurt(rules.source,target-g.hero)
