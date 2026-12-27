extends RefCounted

static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/star_sling.json"))
var flights=[]
var pool=[]
var notice=""
var notice_left=0.0
var hits=0
var sent=0
var wave_index=-1
var launches=0
var streak=0
var reaction=""
var impact_time=0.0

func _recycle(i):
	var a=flights[i]
	a.body.erase("well_fired")
	a.clear()
	pool.append(a)
	flights.remove_at(i)

func clear():
	for i in range(flights.size()-1,-1,-1): _recycle(i)
	notice=""
	notice_left=0.0
	hits=0
	sent=0
	wave_index=-1
	launches=0
	streak=0
	reaction=""
	impact_time=0.0

func remaining(f):
	return int(f.rules.capacity)-(sent if wave_index==f.index else 0)

func crosses(center,radius,start,end,width):
	var q=Geometry2D.get_closest_point_to_segment(center,start,end)
	return q.distance_to(center)<=radius+width

func aim_at(g,center,radius,mask,p,dir,w,index):
	var reach=w.get("reach",g.ARC_REACH)
	if mask==g.FOX:
		var delta=center-p
		if delta.length()>reach+radius: return false
		var half=g.blade_arc(w,index)*0.5
		var angle=clampf(dir.angle_to(delta),-half,half)
		return crosses(center,radius,p,p+dir.rotated(angle)*reach,0)
	if mask==g.STAG: return crosses(center,radius,p,p+dir*reach,0)
	var lanes=int(w.count/2)
	for i in range(-lanes,lanes+1):
		if crosses(center,radius,p,p+dir.rotated(i*w.spread)*reach,g.SHOT_RADIUS): return true
	return false

func preview(g):
	var f=g.well
	if not g.manual or f.phase!="open" or f.members.is_empty() or remaining(f)<=0: return false
	return aim_at(g,f.p,f.rules.core,g.current(),g.hero,g.aim,g.next_weapon(),g.combo)

func melee(g,mask,p,dir,w,index):
	if not aim_at(g,g.well.p,g.well.rules.core,mask,p,dir,w,index): return
	if _launch(g,mask,false,0) and mask==g.STAG:
		g.fx("bolt",p,g.HUES[mask],0.18,1,g.well.p)

func projectile(g,b,old):
	if not crosses(g.well.p,g.well.rules.core,old,b.p,g.SHOT_RADIUS): return
	# A volley spends its opportunity once, including all pellets and pierces.
	b.volley.erase("well_index")
	_launch(g,b.mask,false,0)

func cast(g):
	var f=g.well
	if f.phase!="open" or remaining(f)<=0: return
	f.capture(g)
	var count=0
	while _launch(g,g.current(),true,count): count+=1
	if count>0:
		notice="星井齐射 × %d  ·  %s"%[count,g.MASKS[g.current()]]
		notice_left=rules.notice
		g.fx("pulse",f.p,g.MINT,0.24,f.rules.core)

func _launch(g,mask,salvo,slot):
	var f=g.well
	if f.phase!="open" or f.foe==null or f.foe.hp<=0 or remaining(f)<=0: return false
	var e=f.pop_member()
	if e==null: return false
	if wave_index!=f.index:
		sent=0
		streak=0
		reaction=""
		wave_index=f.index
	sent+=1
	launches+=1
	e.well_fired=true
	e.slung=f.index
	e.push=Vector2.ZERO
	var a={} if pool.is_empty() else pool.pop_back()
	a.body=e
	a.target=f.foe
	a.from=e.p
	a.to=f.foe.p
	a.at=e.p
	a.axis=(a.to-a.from).orthogonal().normalized()*rules.curve*(1 if sent%2 else -1)*(1.0+slot*0.26)
	a.owner=mask
	a.power=g.power if mask==g.current() else g.other_power
	a.damage=rules.salvo if salvo else rules.single
	a.t=-slot*rules.stagger
	flights.append(a)
	g.fx("ring",e.p,g.HUES[mask],0.20,32)
	if slot==0: g.play_fx("pluck")
	if not salvo:
		notice=g.MASKS[mask]+"反投 · "+("E 可齐射" if g.card_cd<=0 and remaining(f)>0 and not f.members.is_empty() else "命中青井")
		notice_left=rules.notice
	return true

func _impact(g,a):
	var body=a.body
	var target=a.target
	# A body can die midair. Its committed trajectory still carries the hit,
	# but never a second kill. Only statuses still present at impact transfer.
	if target.hp>0:
		hits+=1
		streak+=1
		impact_time=rules.notice
		var was_cold=target.ice>0
		var was_burning=target.burn>0
		if body.ice>0 or body.frost>0:
			g.chill(target,3 if body.ice>0 else int(body.frost),a.owner,false)
		if body.burn>0: g.ignite(target,0,a.owner,false)
		# A single primary reaction per well. Spread uses the existing
		# non-recursive element rules, even when a whole volley lands.
		if reaction.is_empty() and target.ice>0 and target.burn>0 and not (was_cold and was_burning):
			reaction="群冻" if was_burning else "飞焰"
			g.element_reaction(target,was_burning,a.owner)
		g.damage(target,a.damage*a.power,false,a.owner)
		g.fx("pulse",a.to,g.HUES[a.owner],0.21,57)
		g.burst(a.to,g.GOLD,6)
		g.impact_time=maxf(g.impact_time,0.035)
		g.play_fx("thud")
	if body.hp>0:
		body.bound_until=maxf(body.get("bound_until",0.0),g.elapsed+rules.stun)
		g.damage(body,rules.collision*a.power,false,a.owner)

func tick(g,dt):
	impact_time=maxf(0.0,impact_time-dt)
	notice_left=maxf(0.0,notice_left-dt)
	for i in range(flights.size()-1,-1,-1):
		var a=flights[i]
		a.t+=dt
		if a.t<0: continue
		var t=minf(1,a.t/rules.flight)
		a.at=g.bound(a.from.lerp(a.to,t)+a.axis*(4*t*(1-t)))
		a.body.p=a.at
		if t>=1:
			_impact(g,a)
			_recycle(i)

func overlay(g):
	if impact_time<=0: return
	var at=g.well.source
	var msg="反投命中 × %d"%streak
	if g.well.foe!=null:
		if not reaction.is_empty(): msg="反投 × %d · 冰火"%streak
		elif g.well.foe.burn>0: msg="反投 × %d · 传火"%streak
		elif g.well.foe.ice>0: msg="反投 × %d · 冰封"%streak
		elif g.well.foe.frost>0: msg="反投 × %d · 叠霜"%streak
	var x=clampf(at.x,123,1157)
	var y=at.y-66 if at.y>168 else at.y+75
	g.draw_rect(Rect2(x-87,y-20,174,27),g.INK)
	g.mid(msg,x,y,16,g.MINT,true)

func draw(g):
	for a in flights:
		var hue=g.HUES[a.owner]
		var t=clampf(a.t/rules.flight,0,1)
		var prev=a.at
		for i in (2 if g.subtle else 6):
			t=maxf(0.0,t-0.07)
			var p=g.bound(a.from.lerp(a.to,t)+a.axis*(4*t*(1-t)))
			g.draw_line(prev,p,g.INK,10-i)
			g.draw_line(prev,p,hue,7-i)
			prev=p
		g.draw_arc(a.at,21,0,TAU,12,g.INK,6)
		g.draw_arc(a.at,21,0,TAU,12,hue,3)
		if a.body.hp<=0:
			var star=g.FLAME if a.body.burn>0 else (g.HUES[g.CROW] if a.body.ice>0 or a.body.frost>0 else g.GOLD)
			g.diamond(a.at,15,star)
			g.diamond(a.at,8,g.WHITE)
