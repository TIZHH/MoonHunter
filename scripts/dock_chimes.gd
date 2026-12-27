extends RefCounted

static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/dock_chimes.json"))
var spent=false
var duet=false
var fired=[false,false]
var flashes=[0.0,0.0]
var encore=false
var _returned=[false,false]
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
	encore=false
	fired.fill(false)
	_returned.fill(false)
	flashes.fill(0.0)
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
	for i in 2: retarget(g,i)

func retarget(g,i):
	if owner[i]>=0 or fired[i]: return
	var f=g.dock
	var p=f.bells[i]
	dir[i]=p.direction_to(f.target if p!=f.target else g.CENTER)

func ready(g):
	return not spent and g.dock.phase in ["warn","ring"] and g.dock.foe!=null

func available(g,i):
	return ready(g) and not fired[i] and owner[i]<0

func tick(dt):
	for i in 2: flashes[i]=maxf(0.0,flashes[i]-dt)
	flash=maxf(flashes[0],flashes[1])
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
	if i<0 or not available(g,i): return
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
	if g.bell_kind==g.DOCK:
		var which="近钟" if i==0 else "远钟"
		_report(which+"转向 · "+g.MASKS[sub]+rules.tips[sub])
		if not (-1 in owner):
			_report("双钟就位 · "+("换面合奏" if owner[0]!=owner[1] else "准备破防"))
	elif -1 in owner:
		_report(("上钟" if i==0 else "下钟")+"转向 · "+g.MASKS[sub]+rules.tips[sub]+" · 再转另一口")
	else:
		_report("双钟就位 · 退到钟后避开主环")

func _post(g,i,p,aim,w,combo):
	for z in g.zones:
		if z.k!="post" or z.t<=0 or z.p.distance_to(g.dock.bells[i])>rules.post_radius: continue
		if g.sling.aim_at(g,z.p,26,g.STAG,p,aim,w,combo): return z.p
	return null

func preview(g,i):
	if not available(g,i) or not g.manual: return false
	var m=g.current()
	var w=g.next_weapon()
	if m==g.STAG and _post(g,i,g.hero,g.aim,w,g.combo)!=null: return true
	return g.sling.aim_at(g,g.dock.bells[i],rules.bell_radius,m,g.hero,g.aim,w,g.combo)

func melee(g,mask,p,aim,w,combo):
	if not ready(g): return
	for i in 2:
		if not available(g,i): continue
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
		if available(g,i) and g.sling.crosses(g.dock.bells[i],rules.bell_radius,old,b.p,g.SHOT_RADIUS):
			_turn(g,i,b.mask,b.volley.dock_partner)

func _pick(g,card,point):
	if card not in [g.WIND,g.THROW] or not ready(g): return -1
	var at=g.hero if card==g.WIND else point
	var closest=g.WIND_REACH if card==g.WIND else rules.throw_radius
	var result=-1
	for i in 2:
		if not available(g,i): continue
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

func _damage(i):
	return (rules.focused_damage if _focused[i] else rules.damage)*_power[i]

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
	g.damage(e,_damage(i),false,owner[i])

# Every lane is resolved against the positions at its own strike time.
# The fourth act keeps one shared snapshot for its simultaneous pair.
func _sweep(g,i,victims,repeat=false,hero=null):
	flashes[i]=rules.flash
	flash=rules.flash
	var a=g.dock.bells[i]
	var b=end_point(g,i)
	if owner[i]<0:
		if g.dash<=0 and g.sling.crosses(g.hero if hero==null else hero,g.PLAYER_RADIUS,a,b,width(i)):
			g.hurt(rules.echo_source if g.bell_kind==g.DOCK else rules.source,-dir[i])
		return false
	var landed=false
	for e in victims:
		if e.hp<=0 or not g.sling.crosses(e.p,e.r,a,b,width(i)): continue
		if is_same(e,g.dock.foe): landed=true
		if repeat:
			# Only the opening mask's base hit can repeat. Never replay
			# the reserve, a second stagger or a fresh turn of the bell.
			g.burst(e.p,g.HUES[owner[i]],4)
			g.damage(e,_damage(i)*rules.encore_scale,false,owner[i])
		else: _strike(g,i,e)
	return landed

func _impact(g):
	g.impact_time=maxf(g.impact_time,0.065)
	g.shaken=maxf(g.shaken,0.11)
	g.fx("ring",g.dock.p,g.GOLD,0.32,90)
	g.play_fx("crack")

func ring(g):
	if not ready(g) or g.bell_kind==g.DOCK: return
	var striker=g.dock.foe
	spent=true
	fired.fill(true)
	duet=not (-1 in owner)
	if duet: striker.weak=maxf(striker.weak,rules.duet_weak)
	var victims=g.enemies.duplicate()
	for i in 2: _sweep(g,i,victims)
	if duet:
		_report("双钟齐鸣 · 声环消散" if striker.hp<=0 else "双钟齐鸣 · 声环消散，击钟人易伤")
		_impact(g)
	elif owner[0]>=0 or owner[1]>=0:
		_report("副钟反击 · 仍要躲开声环" if striker.hp>0 else "副钟反击 · 击钟人倒下")
		g.play_fx("parry")
	else: g.play_fx("bell")

# Keeper only. The first bell closes independently. It cannot be turned
# by a late arrow while the second bell still accepts input.
func sound(g,i,hero=null):
	if g.bell_kind!=g.DOCK or g.dock.phase!="ring" or not ready(g): return false
	if fired[i] or (i==1 and not fired[0]): return false
	fired[i]=true
	var victims=g.enemies.duplicate()
	var keeper=g.dock.foe
	_returned[i]=_sweep(g,i,victims,false,hero)
	g.play_fx("parry" if _returned[i] else "bell")
	if i==0:
		if _returned[i]:
			_report("近钟命中 · 主环减速" if owner[1]>=0 else "主环减速 · 瞄远钟反击")
			g.fx("ring",keeper.p,g.MINT,0.27,66)
			g.impact_time=maxf(g.impact_time,0.04)
		elif owner[1]<0: _report("远钟锁定 · 侧移出红线")
		else: _report("远钟已转 · 仍要躲主环")
	else:
		spent=true
		duet=_returned[0] and _returned[1]
		if duet and keeper.hp>0:
			keeper.weak=maxf(keeper.weak,rules.duet_weak)
			encore=owner[0]!=owner[1]
			if encore:
				_sweep(g,0,victims,true)
				_report("换面合奏 · 近钟再响，守钟者易伤")
			else: _report("双钟破防 · 守钟者易伤")
			_impact(g)
		elif not duet: _report("双钟已响 · 仍要躲主环")
	return _returned[i]
