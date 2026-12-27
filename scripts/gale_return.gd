extends RefCounted

static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/gale_return.json"))
var owner=-1
var partner=-1
var form=-1
var index=-1
var power=1.0
var support=1.0
var notice=""
var notice_left=0.0
var reflected=0
var hits=0
var arrows=[]
var relay=null

func clear():
	arrows.clear()
	index=-1
	owner=-1
	partner=-1
	form=-1
	notice=""
	notice_left=0.0
	reflected=0
	hits=0
	relay=null

func _destination(g):
	if g.bell_kind==g.GALE and g.boss!=null: return g.boss.p
	var dest=relay if relay!=null else g.gale.source
	var best=rules.reach
	var target=null
	for e in g.enemies:
		if e.hp<=0: continue
		var d=e.p.distance_to(dest)+e.get("gale_priority",0)*rules.arc_reach
		if d<best:
			best=d
			target=e
	if target==null: return dest
	target.gale_priority=target.get("gale_priority",0)+1
	return target.p

func _take(g,i):
	if reflected>=rules.limit: return false
	# Retain the real shot object, but remove it from the hostile pool.
	# t=0 also prevents the current update_shots snapshot moving it again.
	var b=g.shots[i]
	g.shots.remove_at(i)
	b.t=0
	b.back_left=rules.reach
	b.back_hits=[]
	b.v=b.p.direction_to(_destination(g))*rules.speed
	if b.v==Vector2.ZERO: b.v=(g.gale.source-g.gale.target).normalized()*rules.speed
	arrows.append(b)
	reflected+=1
	g.fx("ring",b.p,g.MINT,0.2,21)
	return true

func counter(g,mask,sub,point=null):
	var f=g.gale
	if not f.reverse(g): return
	clear()
	index=f.index
	owner=mask
	partner=sub
	form=g.imprint_form(mask)
	power=g.power if mask==g.current() else g.other_power
	support=g.power if sub==g.current() else g.other_power
	relay=point
	for e in g.enemies: e.erase("gale_priority")
	for i in range(g.shots.size()-1,-1,-1):
		var b=g.shots[i]
		if b.mask!=-1 or b.t<=0: continue
		if b.get("gale_event",-1)==index or f.entry(b.p,b.p)==0: _take(g,i)
	notice=("雷柱导风" if relay!=null else "逆风反射")+" ×%d · "%reflected+g.MASKS[sub]+rules.tips[sub]
	notice_left=rules.notice
	g.play_fx("crack")
	g.impact_time=maxf(g.impact_time,0.045)

func _hit(g,e,b):
	if e.get("gale_turn",-1)!=index:
		e.gale_turn=index
		e.gale_hits=0
	var keeper=g.bell_kind==g.GALE and is_same(e,g.boss)
	if not keeper and e.gale_hits>=rules.hits_per_target: return
	var first=e.gale_hits==0
	e.gale_hits+=1
	hits+=1
	var hue=g.HUES[partner]
	if first:
		match partner:
			g.CROW: g.chill(e,2,partner)
			g.FOX:
				var side=Vector2(35,35)
				g.fx("sever",e.p-side,hue,0.28,12,e.p+side)
				g.damage(e,rules.slash*support,false,partner)
			g.WOLF: g.ignite(e,0,partner)
			g.STAG:
				var foe=g.nearest(e.p,rules.arc_reach,[e])
				if foe!=null:
					g.fx("bolt",e.p,hue,0.25,1,foe.p)
					g.damage(foe,rules.arc*support,false,partner)
		if hits==1: g.play_fx(["frost","slash","ember","zap"][partner])
	elif partner==g.CROW: g.chill(e,1,partner)
	g.burst(e.p,hue,4)
	g.damage(e,rules.damage*power,false,owner)
	if keeper and e.hp>0 and b.get("bell_gale",false) and b.get("gale_event",-1)==index:
		g.gale_echo.contact(g,owner,power)

func tick(g,dt):
	notice_left=maxf(0,notice_left-dt)
	if index!=-1 and g.gale.index!=index: clear()
	if arrows.is_empty(): return
	var radius=rules.wide if form==g.growth.WIDE else rules.width
	var cap=rules.pierce if form==g.growth.FOCUSED else 1
	for i in range(arrows.size()-1,-1,-1):
		var b=arrows[i]
		var start=b.p
		var travel=minf(b.back_left,dt*rules.speed)
		b.p+=b.v.normalized()*travel
		b.back_left-=travel
		for e in g.enemies:
			if e.hp<=0 or e in b.back_hits or not g.sling.crosses(e.p,e.r,start,b.p,radius): continue
			b.back_hits.append(e)
			_hit(g,e,b)
			if b.back_hits.size()>=cap: break
		if b.back_left<=0 or b.back_hits.size()>=cap or not g.SCREEN.has_point(b.p):
			arrows.remove_at(i)

func draw(g):
	for b in arrows:
		var d=b.v.normalized()
		var p=b.p
		var tail=p-d*34
		var hue=g.HUES[partner]
		if form==g.growth.WIDE: g.draw_line(tail,p,Color(hue,0.24),rules.wide*2)
		if form==g.growth.FOCUSED: tail-=d*30
		g.draw_line(tail,p,g.INK,9)
		g.draw_line(tail,p,g.MINT,4)
		g.diamond(tail,6,hue)
		for sign_y in [-1,1]:
			var end=p-d.rotated(sign_y*0.5)*18
			g.draw_line(end,p,g.INK,8)
			g.draw_line(end,p,g.WHITE,4)
