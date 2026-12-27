extends RefCounted

static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/lantern_return.json"))
var stock=0
var releases=0
var returned=0
var owner=-1
var partner=-1
var notice=""
var notice_left=0.0
var swept=0
var jumps=0

func clear():
	stock=0
	releases=0
	returned=0
	owner=-1
	partner=-1
	notice=""
	notice_left=0.0
	swept=0
	jumps=0

func tick(dt):
	notice_left=maxf(0.0,notice_left-dt)

func scene(g):
	return g.bell_river if g.bell_kind==g.RIVER else g.river

func in_range(g):
	if scene(g).foe==null: return false
	var w=g.next_weapon()
	var extra=g.SHOT_RADIUS if g.current() in [g.CROW,g.WOLF] else 0
	return g.hero.distance_to(scene(g).boat)<=w.get("reach",g.ARC_REACH)+rules.radius+extra

func aimed(g):
	return g.manual and in_range(g) and g.sling.aim_at(g,scene(g).boat,rules.radius,g.current(),g.hero,g.aim,g.next_weapon(),g.combo)

func catch_arrow(g):
	stock+=1
	g.play_fx("parry")
	if stock>=rules.capacity:
		_release(g,g.current(),g.pair[1-g.hand],"满载")
	else:
		var text="收弹 +1" if g.bell_kind==g.RIVER else "接箭 +1"
		g.fx("note",scene(g).boat,g.GOLD,0.44,0,Vector2.ZERO,0,0,text)

func cast(g):
	if stock>0: _release(g,g.current(),g.pair[1-g.hand],"借招")

func melee(g,mask,p,dir,w,index):
	if stock<=0 or not g.sling.aim_at(g,scene(g).boat,rules.radius,mask,p,dir,w,index): return
	if mask==g.STAG: g.fx("bolt",p,g.HUES[mask],0.18,1,scene(g).boat)
	_release(g,mask,-1,"普攻")

func projectile(g,b,old):
	if stock<=0 or b.volley.river_batch!=releases: return
	if not g.sling.crosses(scene(g).boat,rules.radius,old,b.p,g.SHOT_RADIUS): return
	b.volley.erase("river_index")
	_release(g,b.mask,-1,"普攻")

func _conduction(g,start,finish,n):
	# One fresh off-lane target per stored arrow, never a second chain.
	var used=[]
	for i in n:
		var target=null
		var from=start
		var best=rules.arc_range
		for e in g.enemies:
			if e.hp<=0 or e in used: continue
			var p=Geometry2D.get_closest_point_to_segment(e.p,start,finish)
			var d=e.p.distance_to(p)
			if d<=rules.width+e.r or d>best: continue
			best=d
			from=p
			target=e
		if target==null: break
		used.append(target)
		jumps+=1
		g.fx("bolt",from,g.HUES[g.STAG],0.24,1,target.p)
		g.damage(target,rules.arc_damage*g.other_power,false,g.STAG)

func _release(g,mask,sub,reason):
	var f=scene(g)
	if stock<=0 or f.foe==null or f.foe.hp<=0: return
	var n=stock
	stock=0
	returned+=n
	releases+=1
	owner=mask
	partner=sub
	var power=g.power if owner==g.current() else g.other_power
	if g.bell_kind==g.RIVER:
		g.river_echo.release(g,n,mask,sub,reason,power)
		return
	var archer=f.foe
	var end=f.source
	var start=Vector2(g.FIELD.position.x if f.dir.x<0 else g.FIELD.end.x,f.boat.y)
	var color=g.HUES[sub] if sub>=0 else g.GOLD
	g.fx("beam",start,color,0.24,rules.width,end)
	g.fx("river_return",f.boat,color,0.32,n,end)
	g.fx("slam",end,g.GOLD,0.28,56)
	g.play_fx("crack")
	g.impact_time=maxf(g.impact_time,0.046)
	notice=reason+"反射 × %d"%n
	notice_left=rules.notice
	if sub>=0:
		notice+=" · "+g.MASKS[sub]+rules.names[sub]
		g.fx("assist",f.boat,color,0.56,sub,Vector2.ZERO,0,0,g.MASKS[sub]+" · "+rules.names[sub])
		g.play_fx(["frost","slash","gun","zap"][sub])
	# Capture endpoints before damage. Killing the archer cancels future
	# volleys without cancelling the rest of this one.
	for e in g.enemies:
		if e.hp<=0 or not g.sling.crosses(e.p,rules.width,start,end,e.r): continue
		if sub==g.CROW:
			g.chill(e,int(rules.freeze),sub)
			g.fx("frost_ring",e.p,color,0.24,e.r+20)
		if is_same(e,archer): continue
		swept+=1
		g.damage(e,rules.sweep*n*power,false,mask)
	g.damage(archer,(rules.per_arrow*n+(rules.full_bonus if n==rules.capacity else 0))*power,false,mask)
	match sub:
		g.FOX:
			g.deflect(start,rules.parry,null,-f.dir,end)
			g.fx("sever",start,color,0.29,30,end)
		g.WOLF:
			var z=g.zone("wall",start.lerp(end,0.5),rules.fire_life)
			z.axis=(end-start)*0.5
			z.mask=sub
			z.mult=rules.fire_share
			z.technique=g.Book.technique(sub,-1)
			g.fx("fireline",start,color,0.26,20,end)
		g.STAG: _conduction(g,start,end,n)
