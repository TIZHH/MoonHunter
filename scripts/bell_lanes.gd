extends RefCounted

static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/bell_lanes.json"))
const BRIDGE=1
const FORGE=2

var forge=preload("res://scripts/bell_forge.gd").new()
var id=0
var rects:Array[Rect2]=[]
var warning=false
var progress=0.0
var direction=Vector2.ZERO
var hint=""
var windup=0.0
var resonant=false
var escaped=false
var age=0.0

func clear():
	forge.clear()
	id=0
	rects.clear()
	warning=false
	progress=0.0
	direction=Vector2.ZERO
	hint=""
	windup=0.0
	resonant=false
	escaped=false
	age=0.0

func begin(g,which:int,target:Vector2):
	clear()
	if which not in [BRIDGE,FORGE] or g.boss==null or g.boss.hp<=0: return
	id=which
	warning=true
	var rule=rules.routes[id]
	var axis=1 if id==BRIDGE else 0
	var count=int(rule.lanes)
	var width=g.FIELD.size[axis]/count
	# Even the outside edge of the outermost strip must be escapable on foot.
	windup=maxf(rules.windup,rules.reaction_time+(width+g.PLAYER_RADIUS)/g.hunter.walk_speed)
	var first=_index(g.FIELD,axis,target,count)
	rects.append(_lane(g.FIELD,axis,first,count))
	if g.boss_enraged or g.boss.hp<=g.boss.maxhp*0.5:
		var second=first+2 if first<count/2 else first-2
		if second>=0 and second<count: rects.append(_lane(g.FIELD,axis,second,count))
	direction=Vector2.UP
	if id==BRIDGE: direction=Vector2.RIGHT if target.x<=g.FIELD.get_center().x else Vector2.LEFT
	if id==FORGE: forge.begin(g,target)
	_read_positions(g)
	g.play_fx("warning")

func preview(g,which:int,point:Vector2) -> Rect2:
	if which not in [BRIDGE,FORGE]: return Rect2()
	var axis=1 if which==BRIDGE else 0
	var count=int(rules.routes[which].lanes)
	return _lane(g.FIELD,axis,_index(g.FIELD,axis,point,count),count)

func _index(field:Rect2,axis:int,point:Vector2,count:int) -> int:
	var width=field.size[axis]/count
	var index=clampi(floori((point[axis]-field.position[axis])/width),0,count-1)
	# Fractional strip widths round to Vector2 precision on screen. A shared
	# boundary belongs to the next strip, including when that edge rounded down.
	if index+1<count and point[axis]>=_lane(field,axis,index+1,count).position[axis]: index+=1
	return index

func _lane(field:Rect2,axis:int,index:int,count:int) -> Rect2:
	var start=field.position
	var finish=field.end
	start[axis]+=field.size[axis]*index/count
	finish[axis]=field.position[axis]+field.size[axis]*(index+1)/count
	return Rect2(start,finish-start)

func _inside(g,p:Vector2):
	if g.bound(p)!=p: return false
	return rects.has(preview(g,id,p))

func danger(g,p):
	if not _inside(g,p): return false
	return not forge.safe or preview(g,id,p)!=forge.lane

func _read_positions(g):
	# Only the original lure lane punishes the keeper. A second lane adds danger.
	resonant=preview(g,id,g.boss.p)==rects[0]
	escaped=not _inside(g,g.hero)
	hint=rules.routes[id].dodge
	if resonant:
		hint="已锁住守钟者 · 留在安全区" if escaped else "已锁住守钟者 · 快离开亮区"

func tick(g,dt):
	if id==0: return
	if g.boss==null or g.boss.hp<=0:
		clear()
		return
	age+=dt
	if warning:
		_read_positions(g)
		if age+0.000001<windup:
			progress=age/windup
			return
		warning=false
		_strike(g)
	# The visible afterglow never deals a second hit or changes the verdict.
	progress=clampf((age-windup)/rules.duration,0,1)
	if age+0.000001>=windup+rules.duration: clear()

func _strike(g):
	var rule=rules.routes[id]
	var owner=g.current()
	var color=g.HUES[g.CROW] if id==BRIDGE else g.FLAME
	hint=rule.active
	g.play_fx(rule.cue)
	# A closed lane protects its occupants, but standing there cannot also
	# earn a positioning backlash. Returning fire replaces the old reward.
	var returned=forge.active and forge.impact(g)
	if danger(g,g.hero):
		if g.dash<=0 and g.invul<=0:
			g.hurt(rule.name,-direction)
			if id==BRIDGE: g.hero=g.bound(g.hero+direction*rule.push)
	elif escaped and resonant and not returned:
		var before=g.boss.hp
		g.damage(g.boss,rules.backlash,false,owner)
		g.boss.weak=maxf(g.boss.weak,rules.weak_seconds)
		g.fx("note",g.boss.p,g.GOLD,0.85,0,Vector2.ZERO,0,0,"反噬  −%d"%roundi(before-maxf(0,g.boss.hp)))
		g.fx("ring",g.boss.p,color,0.31,76)
		g.burst(g.boss.p,g.GOLD,10)
		g.impact_time=maxf(g.impact_time,0.048)
		g.play_fx("crack")
		hint="回响反噬 · 趁易伤追击"
	var affected=0
	for e in g.enemies:
		if e.hp<=0 or e.k>=g.BOSS or e.has("hare") or e.has("knot"): continue
		if not danger(g,e.p): continue
		if id==BRIDGE:
			if e.ice>0 or e.immune>0: continue
			g.chill(e,int(rule.layers),owner)
			if e.ice>0: e.push=direction*rule.foe_push
		else:
			if e.burn>0: continue
			g.ignite(e,0,owner)
			g.burst(e.p,color,4)
		affected+=1
		if affected>=rules.foe_limit: break
