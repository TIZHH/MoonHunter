extends RefCounted

# Each knot telegraphs exactly one strike. Lock the sequence at the start
# of a set, even if the queen drops below half health during a warning.
const HALF_WIDTH=16.0
const GAP=78.0
const MAX_HP=96.0
var knots=[]
var order=[]
var index=0
var cycle=0
var wait=1.45
var left=0.0
var duration=0.0
var line=[]
var broken=0
var locked_lure=false
var taut=0.0

func current():
	if index>=order.size(): return null
	return knots[order[index]]

func weave(g):
	var phase=g.boss_enraged
	order=[2,0,1] if phase else [0,1,2]
	var side=1 if (g.hunt_seed+cycle)%2 else -1
	var y=1 if cycle%2 else -1
	var positions=[Vector2(side*264,y*194),Vector2(-side*342,-y*180),Vector2(side*470,-y*60)]
	if cycle%3==1: positions=[Vector2(-side*398,-48),Vector2(side*245,196),Vector2(side*322,-182)]
	var state=g.encounter_rng.state
	knots.clear()
	index=0
	cycle+=1
	for i in 3:
		var k=g.spawn(0,g.CENTER+positions[i])
		k.knot=i
		k.hp=MAX_HP+(18 if phase else 0)
		k.maxhp=k.hp
		k.r=18
		k.speed=0
		knots.append(k)
		g.fx("ring",k.p,g.HUES[g.STAG],0.35,46)
	g.encounter_rng.state=state
	wait=0.5

func lock(g,target,decoy):
	var start=current().p
	var delta=target-start
	if delta.length_squared()<1: delta=g.CENTER-start
	var dir=delta.normalized()
	# Stop at the edge. For a target between the wall and the knot,
	# extend the thread backwards through the knot as well.
	var reach=distance_to_edge(g,start,dir)
	var a=start
	if reach<360: a=start-dir*distance_to_edge(g,start,-dir)
	var b=start+dir*reach
	var length=a.distance_to(b)
	if length<320:
		a=Vector2(g.FIELD.position.x,start.y)
		b=Vector2(g.FIELD.end.x,start.y)
		length=a.distance_to(b)
		dir=Vector2.RIGHT
	var offset=0.38 if (cycle+index)%2 else 0.64
	var gap=a.lerp(b,offset)
	# Choose a legible escape route without moving it once the warning starts.
	for fraction in [0.64,0.38,0.5,0.75,0.25]:
		if gap.distance_to(g.boss.p)>130 and gap.distance_to(start)>104: break
		var point=a.lerp(b,fraction)
		if minf(fraction,1.0-fraction)*length>GAP+23 and point.distance_to(g.boss.p)>130 and point.distance_to(start)>104:
			gap=point
	line=[a,gap-dir*GAP,gap+dir*GAP,b]
	locked_lure=decoy
	duration=1.13 if g.boss_enraged else 1.55
	left=duration
	g.play_fx("weave")

func distance_to_edge(g,p,dir):
	var length=1800.0
	for axis in 2:
		if absf(dir[axis])<0.00001: continue
		var edge=g.FIELD.end[axis] if dir[axis]>0 else g.FIELD.position[axis]
		length=minf(length,(edge-p[axis])/dir[axis])
	return maxf(0,length)

func danger(g,p):
	if line.is_empty(): return false
	for i in [0,2]:
		var q=Geometry2D.get_closest_point_to_segment(p,line[i],line[i+1])
		if p.distance_to(q)<=HALF_WIDTH+g.PLAYER_RADIUS: return true
	return false

func advance(g):
	line=[]
	taut=0
	left=0
	index+=1
	wait=(1.8 if g.boss_enraged else 2.3) if index>=3 else 0.42

func cut(g,knot,owner):
	broken+=1
	g.fx("note",knot.p,g.MINT,0.68,0,Vector2.ZERO,0,0,"断丝")
	g.burst(knot.p,g.MINT,11)
	g.play_fx("crack")
	if current()==knot: advance(g)
	# Damage is credited to the destroying mask, never a second kill or a gem.
	g.damage(g.boss,86,false,owner)
	if knot.mark>0: g.explode(knot)

func tick(g,dt,lure):
	if g.boss.hp<=0: return
	wait-=dt
	if wait>0: return
	var k=current()
	if k==null:
		weave(g)
	elif k.hp<=0:
		advance(g)
	elif line.is_empty():
		var lead=0.0 if index==0 else (180.0 if index==1 else 110.0)
		lock(g,lure if lure!=null else g.bound(g.hero+g.walking.normalized()*lead),lure!=null)
	else:
		if left>0:
			left-=dt
			if left>0: return
			taut=1.45
			for i in [0,2]: g.fx("web",line[i],g.RED,0.23,HALF_WIDTH,line[i+1])
			g.play_fx("pluck")
		taut-=dt
		if g.invul<=0 and danger(g,g.hero):
			g.hurt("收网",k.p-g.hero)
			taut=0
		if taut<=0:
			k.hp=0
			advance(g)

func prefer(g,origin,mask,near):
	var k=current()
	if k==null or k.hp<=0 or line.is_empty(): return near
	var reach=149.0 if mask==g.FOX else 265.0
	var d=origin.distance_to(k.p)
	if d>reach or (near!=null and near!=k and origin.distance_to(near.p)<80): return near
	return k
