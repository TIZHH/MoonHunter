extends RefCounted

static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/dock_chimes.json"))
var spent=false
var duet=false
var owner=[-1,-1]
var partner=[-1,-1]
var dir=[Vector2.ZERO,Vector2.ZERO]
var _wide=[false,false]
var _focused=[false,false]
var _power=[1.0,1.0]
var _support=[1.0,1.0]
var flash=0.0
var notice=""
var notice_left=0.0

func clear():
	spent=false
	duet=false
	flash=0.0
	notice=""
	notice_left=0.0
	owner.fill(-1)
	partner.fill(-1)
	dir.fill(Vector2.ZERO)
	_wide.fill(false)
	_focused.fill(false)
	_power.fill(1.0)
	_support.fill(1.0)

func prepare(g):
	clear()
	var f=g.dock
	for i in 2:
		var p=f.bells[i]
		dir[i]=p.direction_to(f.target if p!=f.target else g.CENTER)

func ready(g):
	return not spent and g.dock.phase in ["warn","ring"] and g.dock.foe!=null

func tick(dt):
	flash=maxf(0.0,flash-dt)
	notice_left=maxf(0.0,notice_left-dt)
	if notice_left<=0: notice=""

func width(i):
	return rules.wide if _wide[i] else rules.width

func end_point(g,i):
	return g.dock.bells[i]+dir[i]*(rules.focused_length if _focused[i] else rules.length)

func _report(msg):
	notice=msg
	notice_left=rules.notice

func _turn(g,i,mask,sub):
	if i<0 or owner[i]>=0 or not ready(g): return
	var p=g.dock.bells[i]
	owner[i]=mask
	partner[i]=sub
	dir[i]=p.direction_to(g.dock.p)
	var form=g.imprint_form(mask)
	_wide[i]=form==g.growth.WIDE
	_focused[i]=form==g.growth.FOCUSED
	_power[i]=g.power if mask==g.current() else g.other_power
	_support[i]=g.power if sub==g.current() else g.other_power
	g.fx("ring",p,g.MINT,0.26,47)
	g.burst(p,g.HUES[sub],6)
	g.play_fx("parry")
	if -1 in owner:
		_report(("上钟" if i==0 else "下钟")+"转向 · "+g.MASKS[sub]+rules.tips[sub]+" · 再转另一口")
	else:
		_report("双钟就位 · 退到钟后避开主环")

func _post(g,i,p,aim,w,combo):
	for z in g.zones:
		if z.k!="post" or z.t<=0 or z.p.distance_to(g.dock.bells[i])>rules.post_radius: continue
		if g.sling.aim_at(g,z.p,26,g.STAG,p,aim,w,combo): return z.p
	return null

func preview(g,i):
	if not ready(g) or owner[i]>=0 or not g.manual: return false
	var m=g.current()
	var w=g.next_weapon()
	if m==g.STAG and _post(g,i,g.hero,g.aim,w,g.combo)!=null: return true
	return g.sling.aim_at(g,g.dock.bells[i],rules.bell_radius,m,g.hero,g.aim,w,g.combo)

func melee(g,mask,p,aim,w,combo):
	if not ready(g): return
	for i in 2:
		if owner[i]>=0: continue
		var bell=g.dock.bells[i]
		var post=_post(g,i,p,aim,w,combo) if mask==g.STAG else null
		if post==null and not g.sling.aim_at(g,bell,rules.bell_radius,mask,p,aim,w,combo): continue
		if mask==g.STAG:
			if post!=null: g.fx("bolt",p,g.MINT,0.2,1,post)
			g.fx("bolt",p if post==null else post,g.HUES[mask],0.22,1,bell)
		_turn(g,i,mask,g.pair[1-g.hand])

func projectile(g,b,old):
	if not ready(g): return
	for i in 2:
		if owner[i]<0 and g.sling.crosses(g.dock.bells[i],rules.bell_radius,old,b.p,g.SHOT_RADIUS):
			_turn(g,i,b.mask,b.volley.dock_partner)

func _pick(g,card,point):
	if card not in [g.WIND,g.THROW] or not ready(g): return -1
	var at=g.hero if card==g.WIND else point
	var closest=g.WIND_REACH if card==g.WIND else rules.throw_radius
	var result=-1
	for i in 2:
		if owner[i]>=0: continue
		var d=at.distance_to(g.dock.bells[i])
		if d>closest or (result>=0 and d==closest): continue
		result=i
		closest=d
	return result

func skill_target(g):
	if not ready(g) or g.card_cd>0: return -1
	var card=g.next_card()
	var near=null if g.manual else g.auto_target(g.hero,g.current())
	return _pick(g,card,g.aimed_point(card,near))

func cast(g,card,point):
	var i=_pick(g,card,point)
	if i>=0: _turn(g,i,g.current(),g.pair[1-g.hand])

func _strike(g,i,e):
	var sub=partner[i]
	var hue=g.HUES[sub]
	match sub:
		g.CROW: g.chill(e,int(rules.frost),sub)
		g.FOX:
			var offset=dir[i].orthogonal()*33
			g.fx("sever",e.p-offset,hue,0.22,11,e.p+offset)
			g.damage(e,rules.slash*_support[i],false,sub)
		g.WOLF: g.ignite(e,0,sub)
		g.STAG:
			var other=g.nearest(e.p,rules.arc_reach,[e])
			if other!=null:
				g.fx("bolt",e.p,hue,0.24,1,other.p)
				g.damage(other,rules.arc*_support[i],false,sub)
	g.burst(e.p,hue,6)
	g.damage(e,(rules.focused_damage if _focused[i] else rules.damage)*_power[i],false,owner[i])

# A single sweep per lane. Keep the same victims even if callbacks
# retire the striker. Returned sound cannot rotate or ring another bell.
func ring(g):
	if not ready(g): return
	var f=g.dock
	var striker=f.foe
	spent=true
	flash=rules.flash
	duet=not (-1 in owner)
	if duet: striker.weak=maxf(striker.weak,rules.duet_weak)
	var victims=g.enemies.duplicate()
	for i in 2:
		var a=f.bells[i]
		var b=end_point(g,i)
		if owner[i]<0:
			if g.sling.crosses(g.hero,g.PLAYER_RADIUS,a,b,width(i)) and g.dash<=0:
				g.hurt(rules.source,-dir[i])
			continue
		for e in victims:
			if e.hp>0 and g.sling.crosses(e.p,e.r,a,b,width(i)): _strike(g,i,e)
	if duet:
		_report("双钟齐鸣 · 声环消散" if striker.hp<=0 else "双钟齐鸣 · 声环消散，击钟人易伤")
		g.impact_time=maxf(g.impact_time,0.065)
		g.shaken=maxf(g.shaken,0.11)
		g.fx("ring",f.p,g.GOLD,0.32,90)
		g.play_fx("crack")
	elif owner[0]>=0 or owner[1]>=0:
		_report("副钟反击 · 仍要躲开声环" if striker.hp>0 else "副钟反击 · 击钟人倒下")
		g.play_fx("parry")
	else: g.play_fx("bell")
