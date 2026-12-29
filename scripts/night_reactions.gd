extends RefCounted

const Forms=preload("res://scripts/night_forms.gd")
static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/night_reactions.json"))
var sound_at=-1.0
var label_at=-1.0
var pause_at=-1.0
var armed=false
var grass_cue=false
var last_shatter=-INF
var splash_count=0
var _near=[]

func reset():
	sound_at=-1.0
	label_at=-1.0
	pause_at=-1.0
	armed=false
	grass_cue=false
	last_shatter=-INF
	splash_count=0
	_near.clear()

# hand_revision also advances on automatic deck changes. Only the Q action
# may arm a shot, and only slows from the immediately preceding turn qualify.
func switched(g):
	armed=g.current()==g.WOLF and g.pair[1-g.hand]==g.CROW

func launch(g,volley):
	if not armed: return
	armed=false
	volley.frost_turn=g.hand_revision-1

func _marked(g,e,turn):
	return e.frost>0 and e.get("frost_turn",-1)==turn and g.elapsed<e.get("frost_until",0.0)

func _inside(center,e):
	return e.hp>0 and e.p.distance_squared_to(center)<=rules.shatter.radius**2

# Only suggest a swap when the automatic centre pellet has a clear path
# through the ice. Side pellets and manually aimed shots still count in play.
func _grass_target(g):
	if not g.night.active or not g.glade.active or not g.free_build.active: return null
	for i in g.glade.patches.size():
		if g.grass.frost[i]<=0 or g.grass.rest[i]>0: continue
		var patch=g.glade.patches[i]
		var radius=g.glade.rules.radius
		if g.hero.distance_squared_to(patch)>(rules.shatter.reach+radius)**2: continue
		var target=g.auto_target(g.hero,g.WOLF)
		if target==null or g.hero.distance_squared_to(target.p)>rules.shatter.reach**2: return null
		var size=g.SHOT_RADIUS*g.free_build.projectile_size()
		var axis=g.hero.direction_to(target.p)
		var edge=g.hero.distance_to(target.p)-target.r-size
		if edge<=0: return null
		if Forms.entry_depth(patch-g.hero,axis,edge,radius)>=edge: continue
		var group=false
		for e in g.enemies:
			if is_same(e,target) or e.hp<=0: continue
			if Forms.entry_depth(e.p-g.hero,axis,edge,e.r+size)<=edge: return null
			if _inside(target.p,e): group=true
		if group: return target
	return null

# Show one actionable target. Single enemies do not gain a damage bonus.
func opportunity(g):
	grass_cue=false
	if g.free_build.ranks.is_empty() or g.CROW not in g.pair or g.WOLF not in g.pair: return null
	if g.current()==g.CROW:
		if g.mask_cd>0: return null
	elif not armed: return null
	var turn=g.hand_revision-int(armed)
	var closest=null
	var best=rules.shatter.reach**2
	for e in g.enemies:
		if e.hp<=0 or not _marked(g,e,turn): continue
		var distance=e.p.distance_squared_to(g.hero)
		if distance>best: continue
		for other in g.enemies:
			if is_same(e,other) or not _inside(e.p,other): continue
			closest=e
			best=distance
			break
	if closest!=null: return closest
	var through_grass=_grass_target(g)
	grass_cue=through_grass!=null
	return through_grass

# Resolve after the direct pellet, even on a lethal hit. Every pellet and
# penetration shares one volley. No recursive hit, crit, transfer or aid.
func shatter(g,b,target):
	var r=rules.shatter
	var volley=b.volley
	if not volley.has("frost_turn"): return
	if target.p.distance_squared_to(volley.origin)>r.reach**2: return
	# A mark takes precedence. Only the pellet that crossed the ice can
	# replace a missing mark, and both paths spend the same first volley.
	var borrowed=not _marked(g,target,volley.frost_turn)
	if borrowed and not b.has("grass_frost"): return
	var center=target.p
	for e in g.enemies:
		if is_same(e,target) or not _inside(center,e): continue
		var distance=e.p.distance_squared_to(center)
		var index=_near.size()
		while index>0 and _near[index-1].p.distance_squared_to(center)>distance: index-=1
		if index>=r.limit: continue
		if _near.size()>=r.limit: _near.pop_back()
		_near.insert(index,e)
	if _near.is_empty(): return
	volley.erase("frost_turn")
	splash_count=_near.size()
	last_shatter=g.elapsed
	for e in _near:
		if e.k<g.BOSS and not e.get("night_elite",false) and not e.has("panther") and e.windup<=0 and e.charge<=0:
			e.push=volley.origin.direction_to(e.p)*r.push
		g.damage(e,r.damage*g.power,false,g.WOLF,center)
	_near.clear()
	g.night.recap.record(g,"grass_shatter" if borrowed else "shatter")
	g.fx("shatter",center,g.HUES[g.CROW],r.life,r.radius,Vector2.ZERO,b.v.angle())
	if borrowed:
		g.fx("grass_shatter",center,g.HUES[g.CROW],r.life,r.radius,b.grass_frost,b.v.angle())
	_show(g,center,"火铳借霜" if borrowed else "碎冰 %d 敌"%splash_count,g.GOLD)
	g.play_fx("shatter")
	if not g.subtle: g.impact_time=maxf(g.impact_time,r.stop)

func _show(g,p,text,color):
	if g.elapsed<label_at or g.subtle: return
	label_at=g.elapsed+rules.caption.gap
	g.fx("chain_label",p,color,rules.caption.life,0,Vector2.ZERO,0,0,text)

# Reserve one pickup for the entire fan, including missed and returning arrows.
# Store the crossing point, not a reference to a patch that may expire.
func take_grass(g,b,point:Vector2) -> bool:
	if not g.night.active or b.mask!=g.CROW or b.mult!=1.0: return false
	if b.heated or b.get("coast",false) or b.volley.get("grass_taken",false): return false
	if b.has("ember_source") or b.get("fire_spent",false): return false
	b.volley.grass_taken=true
	b.grass_ember=point
	return true

# Grass and an enemy share one transfer per projectile. Only an enemy
# source adds direct damage. The fire wall's existing split takes priority.
func transfer(g,b,e,hot):
	if b.get("fire_spent",false): return 0
	if b.has("grass_ember"):
		if e.hp<=0: return 0
		var point=b.grass_ember
		b.erase("grass_ember")
		b.fire_spent=true
		if b.heated: return 0
		g.ignite(e,0,b.mask)
		g.night.recap.record(g,"grass_ember")
		g.fx("grass_ember",e.p,g.FLAME,rules.carry.life,0,point)
		_show(g,e.p,"霜箭借火",g.GOLD)
		g.play_fx("ember")
		return 0
	if b.has("ember_source"):
		if is_same(e,b.ember_source): return 0
		b.fire_spent=true
		g.ignite(e,0,b.mask)
		if e.hp>0: g.night.recap.record(g,"carry")
		g.fx("carry_fire",e.p,g.FLAME,rules.carry.life,0,b.ember_at)
		b.erase("ember_source")
		_show(g,e.p,"穿透传火",g.GOLD)
		g.play_fx("ember")
		return rules.carry.bonus
	elif hot:
		b.ember_source=e
		b.ember_at=e.p
	return 0

# A jump is allowed to light its destination, never to start another
# chain. The original jump still owns its target count and its damage.
func conduct(g,source,target,hot):
	if not hot or target==null or target.hp<=0 or g.free_build.ranks.is_empty(): return
	g.ignite(target,0,g.STAG)
	g.night.recap.record(g,"relay")
	g.fx("arc_fire",target.p,g.HUES[g.STAG],rules.jump.life,0,source)
	_show(g,target.p,"跳电传火",Color("e2bfff"))

func jump(g,source,hot,amount):
	var other=g.nearest(source.p,rules.jump.reach,[source])
	if other==null: return
	_show(g,source.p,"雷火暴击" if hot else "暴击跳电",Color("e2bfff"))
	g.fx("bolt",source.p,g.HUES[g.STAG],0.21,1,other.p)
	conduct(g,source.p,other,hot)
	g.damage(other,amount*g.power,false,g.STAG,source.p)
	g.night.recap.record(g,"storm" if hot else "jump")

# Only real weapon hits reach this function. Crit visuals are coalesced
# per victim; the damage multiplier is always applied by the weapon.
func critical(g,e,mask,mult,hot):
	var r=rules.critical
	if e.get("crit_ready",-1)<=g.elapsed:
		e.crit_ready=g.elapsed+r.repeat
		g.fx("critical",e.p,g.GOLD,r.life,mult)
	if g.elapsed>=sound_at:
		sound_at=g.elapsed+r.sound_gap
		g.play_fx("critical")
	if not g.subtle and g.elapsed>=pause_at:
		pause_at=g.elapsed+r.stop_gap
		g.impact_time=maxf(g.impact_time,r.stop)
	# Multiple pellets impacting one enemy in the same tick only detonate once.
	if e.get("crit_tick",-1)==g.elapsed: return
	e.crit_tick=g.elapsed
	if mask==g.STAG: jump(g,e,hot,rules.jump.damage)
	if not hot: return
	var blast=rules.flare
	g.fx("flare",e.p,g.FLAME,blast.life,blast.radius)
	_show(g,e.p,"暴击燃爆",Color("ffb26b"))
	var count=0
	for other in g.enemies:
		if other.hp<=0 or is_same(other,e) or e.p.distance_squared_to(other.p)>(blast.radius+other.r)**2: continue
		g.ignite(other,0,mask)
		g.damage(other,blast.damage*g.power,false,mask,e.p)
		count+=1
		if count>=blast.limit: break
	if count>0: g.night.recap.record(g,"flare")
