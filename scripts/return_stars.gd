extends RefCounted

static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/return_stars.json"))
var flights=[]
var pool=[]
var hits=0
var sent=0
var pierced=0
var flash=0.0
var last_owner=-1
var label=""

func _recycle(i):
	var a=flights[i]
	a.seen.clear()
	pool.append(a)
	flights.remove_at(i)

func clear():
	for i in range(flights.size()-1,-1,-1): _recycle(i)
	hits=0
	sent=0
	pierced=0
	flash=0.0
	last_owner=-1
	label=""

func preview(g):
	var f=g.bell_well
	if not g.manual or f.phase!="open" or f.stored<=0: return false
	return g.sling.aim_at(g,f.p,f.rules.radius,g.current(),g.hero,g.aim,g.next_weapon(),g.combo)

func melee(g,mask,p,dir,w,index):
	var f=g.bell_well
	if not g.sling.aim_at(g,f.p,f.rules.radius,mask,p,dir,w,index): return
	if _launch(g,mask,g.imprint_form(mask),false) and mask==g.STAG:
		g.fx("bolt",p,g.HUES[mask],0.16,1,f.p)

func projectile(g,b,old):
	if not g.sling.crosses(g.bell_well.p,g.bell_well.rules.radius,old,b.p,g.SHOT_RADIUS): return
	# A multishot fan shares the claim. A swap cannot change its shape.
	b.volley.erase("echo_well")
	_launch(g,b.mask,b.volley.echo_form,false)

func cast(g):
	_launch(g,g.current(),-1,true)

func _launch(g,owner,form,salvo):
	var f=g.bell_well
	if f.phase!="open" or f.stored<=0 or g.boss==null or g.boss.hp<=0: return false
	var wide=form==g.growth.WIDE
	var focus=form==g.growth.FOCUSED
	var n=f.stored if salvo else mini(f.stored,2 if wide else 1)
	f.stored-=n
	var amount=rules.single
	if salvo: amount=rules.salvo
	elif focus: amount=rules.focused
	elif wide: amount=rules.wide
	var axis=f.p.direction_to(g.boss.p).orthogonal()
	if axis==Vector2.ZERO: axis=Vector2.RIGHT
	for i in n:
		var a={"seen":[]} if pool.is_empty() else pool.pop_back()
		a.owner=owner
		a.power=g.power if owner==g.current() else g.other_power
		a.focus=focus
		a.amount=amount
		a.origin=f.p
		a.at=f.p
		a.axis=axis*rules.curve*(1 if i%2==0 else -1)*(1.0+i*0.15)
		if focus: a.axis=Vector2.ZERO
		elif n==1: a.axis*=0.4
		a.t=-i*rules.stagger if salvo else 0.0
		flights.append(a)
	sent+=n
	label="齐射 × %d"%n if salvo else ("贯星" if focus else ("双星" if n==2 else "反投"))
	g.fx("note",f.p,g.HUES[owner],0.53,0,Vector2.ZERO,0,0,label)
	g.fx("ring",f.p,g.MINT,0.22,f.rules.core)
	g.play_fx("pluck")
	return true

func _pierce(g,a,old):
	if a.seen.size()>=rules.pierce: return
	for e in g.enemies:
		if e.hp<=0 or e.k>=g.BOSS or e in a.seen: continue
		var point=Geometry2D.get_closest_point_to_segment(e.p,old,a.at)
		if point.distance_to(e.p)>rules.width+e.r: continue
		a.seen.append(e)
		pierced+=1
		g.fx("cut",e.p,g.HUES[a.owner],0.18,23)
		g.damage(e,rules.pierce_damage*a.power,false,a.owner)
		if a.seen.size()>=rules.pierce: return

func _impact(g,a):
	var boss=g.boss
	if boss==null or boss.hp<=0: return
	hits+=1
	last_owner=a.owner
	flash=rules.notice
	g.damage(boss,a.amount*a.power,false,a.owner)
	var breaks=hits==rules.break_count and boss.hp>0
	if breaks:
		boss.weak=maxf(boss.weak,rules.weak)
		g.fx("pulse",boss.p,g.GOLD,0.33,95)
		g.play_fx("crack")
	else: g.play_fx("thud")
	g.fx("ring",boss.p,g.HUES[a.owner],0.2,51)
	g.burst(boss.p,g.MINT if breaks else g.HUES[a.owner],6)
	g.impact_time=maxf(g.impact_time,0.05 if breaks else 0.025)

func tick(g,dt):
	if g.boss==null or g.boss.hp<=0 or g.hp<=0:
		clear()
		return
	for i in range(flights.size()-1,-1,-1):
		var a=flights[i]
		a.t+=dt
		if a.t<0: continue
		var t=minf(1.0,a.t/rules.flight)
		var old=a.at
		a.at=g.bound(a.origin.lerp(g.boss.p,t)+a.axis*(4*t*(1-t)))
		if a.focus: _pierce(g,a,old)
		if t>=1:
			_impact(g,a)
			_recycle(i)
		if g.boss.hp<=0:
			clear()
			return

func draw(g):
	if g.boss==null: return
	for a in flights:
		var hue=g.HUES[a.owner]
		var t=clampf(a.t/rules.flight,0.0,1.0)
		var previous=a.at
		for i in (2 if g.subtle else 6):
			t=maxf(0.0,t-0.064)
			var q=g.bound(a.origin.lerp(g.boss.p,t)+a.axis*(4*t*(1-t)))
			g.draw_line(previous,q,g.INK,11-i)
			g.draw_line(previous,q,hue,7-i)
			previous=q
		if a.focus: g.draw_line(a.at,g.boss.p,Color(hue,0.5),2)
		g.draw_circle(a.at,14,g.INK)
		g.draw_arc(a.at,13,0,TAU,8,hue,3)
		g.well_art._star(g,a.at,10,g.WHITE)

func overlay(g):
	if flash<=0 or g.boss==null or g.boss.hp<=0: return
	var at=g.boss.p
	var x=clampf(at.x,130,1150)
	var y=at.y-62 if at.y>200 else at.y+82
	var broken=hits>=rules.break_count
	var msg=g.MASKS[last_owner]+" · "+("%d 星破钟"%hits if broken else "反投 %d/%d"%[hits,rules.break_count])
	g.draw_rect(Rect2(x-93,y-21,186,29),g.INK)
	g.mid(msg,x,y,17,g.GOLD if broken else g.MINT,true)
