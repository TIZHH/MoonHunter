extends RefCounted

static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/keg_blast.json"))
var owner=-1
var partner=-1
var link=-1
var first=-1
var next=-1
var wait=0.0
var radius=0.0
var blasts=0
var hits=0
var held=0
var notice=""
var notice_left=0.0
var _power=1.0
var _support=1.0
var _reserved=false
var _focused=false
var _shade=null

func clear():
	owner=-1
	partner=-1
	link=-1
	first=-1
	next=-1
	wait=0.0
	blasts=0
	hits=0
	held=0
	notice=""
	notice_left=0.0
	radius=rules.radius
	_reserved=false
	_focused=false
	_shade=null

func reset_wave(g):
	clear()
	var state=g.encounter_rng.state
	var mid=g.powder.barrels[0]
	for sign in [-1,1]:
		if g.enemies.size()>=g.MOB_LIMIT: break
		var p=mid+Vector2(0,sign*rules.escort_offset)
		if not g.FIELD.has_point(p) or p.distance_to(g.hero)<rules.safe: continue
		g.spawn(0,p)
		g.fx("ring",p,g.GOLD,0.23,22)
	g.encounter_rng.state=state

func _target(g,mask,p,dir,w,index):
	var f=g.powder
	if f.phase!="burn": return null
	var barrel=f.barrels[f.slot]
	if g.sling.aim_at(g,barrel,rules.barrel,mask,p,dir,w,index): return barrel
	if g.sling.aim_at(g,f.spark,rules.spark,mask,p,dir,w,index): return f.spark
	return null

func aim_point(g):
	if not g.manual or g.powder.phase!="burn": return null
	return _target(g,g.current(),g.hero,g.aim,g.next_weapon(),g.combo)

func melee(g,mask,p,dir,w,index):
	var point=_target(g,mask,p,dir,w,index)
	if point==null: return
	if mask==g.STAG: g.fx("bolt",p,g.HUES[mask],0.17,1,point)
	if _take(g,mask,-1): commit(g)

func projectile(g,b,old):
	var f=g.powder
	if f.phase!="burn": return
	if not g.sling.crosses(f.barrels[f.slot],rules.barrel,old,b.p,g.SHOT_RADIUS) and not g.sling.crosses(f.spark,rules.spark,old,b.p,g.SHOT_RADIUS): return
	if _take(g,b.mask,-1): commit(g)

func _close(g,card,point):
	var f=g.powder
	if f.phase!="burn": return false
	var p=point if card==g.THROW else g.hero
	var reach=rules.throw_range if card==g.THROW else (g.WIND_REACH if card==g.WIND else rules.near)
	return minf(p.distance_to(f.spark),p.distance_to(f.barrels[f.slot]))<=reach

func can_cast(g):
	if g.card_cd>0 or g.powder.phase!="burn": return false
	var card=g.next_card()
	var target=g.auto_target(g.hero,g.current()) if card==g.THROW and not g.manual else null
	return _close(g,card,g.aimed_point(card,target))

# Secure the lit fuse before an E can kill the rat. Let the main action
# finish pulling its targets and creating its shade before the barrel fires.
func reserve(g,card,point):
	if _close(g,card,point): _take(g,g.current(),g.free_build.links[g.hand])

func _take(g,mask,chain):
	var f=g.powder
	if mask not in g.pair or not f.claim(g): return false
	owner=mask
	partner=g.pair[1-g.pair.find(mask)]
	link=chain
	first=f.slot
	_power=g.power if owner==g.current() else g.other_power
	_support=g.power if partner==g.current() else g.other_power
	var form=g.imprint_form(owner)
	radius=rules.wide if form==g.growth.WIDE else rules.radius
	_focused=form==g.growth.FOCUSED
	_reserved=true
	return true

func _say(text):
	notice=text
	notice_left=rules.notice

func commit(g):
	if not _reserved: return
	_reserved=false
	var f=g.powder
	var p=f.barrels[first]
	if link==g.SHADE:
		for z in g.zones:
			if z.k=="shade" and z.armed: _shade=z
		next=first
		wait=rules.delay
		for e in g.enemies:
			if held>=rules.limit: break
			if e.hp<=0 or e.has("fire_rat") or e.p.distance_to(p)>rules.reach: continue
			g.interrupt_attack(e,g.MINT)
			g.fx("bolt",e.p,g.MINT,0.27,1,p)
			e.p=g.bound(p+(e.p-p).limit_length(radius*0.55))
			e.push=Vector2.ZERO
			e.bound_until=maxf(g.elapsed+wait,e.get("bound_until",0))
			held+=1
		g.fx("pull",p,g.HUES[partner],wait,rules.reach,p)
		_say("留身困敌 × %d · 拉开夹击可提前炸"%held)
		return
	_explode(g,first)
	if link==g.ECHO:
		next=1
		wait=g.free_build.rules.echo_delay
		g.fx("ember",p,g.MINT,wait,0,f.barrels[next])
		_say("回响 · 半秒后再炸一轮")

func pincer(g,z):
	if next>=0 and link==g.SHADE and is_same(_shade,z): _release(g)

func _release(g):
	var slot=next
	next=-1
	wait=0.0
	_shade=null
	_explode(g,slot)

func tick(g,dt):
	notice_left=maxf(0,notice_left-dt)
	if notice_left<=0: notice=""
	var f=g.powder
	if f.phase=="claimed" and next>=0:
		wait=maxf(0,wait-dt)
		if wait<0.000001: _release(g)
	elif f.phase=="burn" and g.elements_tool.trail_count>0:
		# Only live footprints, never an unrelated flame wall. A swap
		# does not transfer ownership of the trail to the new lead.
		if g.elements_tool.fire_crossing(f.spark,f.barrels[f.slot])!=null:
			if _take(g,g.elements_tool.fire_owner,g.FIRE): commit(g)

func _support_hit(g,e):
	match partner:
		g.CROW: g.chill(e,3,partner)
		g.FOX:
			var edge=Vector2(24,-24)
			g.fx("sever",e.p-edge,g.HUES[partner],0.22,10,e.p+edge)
			g.damage(e,rules.slash*_support,false,partner)
		g.WOLF: g.ignite(e,0,partner)
		g.STAG:
			var other=g.nearest(e.p,rules.chain,[e])
			if other!=null:
				g.fx("bolt",e.p,g.HUES[partner],0.18,1,other.p)
				g.damage(other,rules.arc*_support,false,partner)

func _explode(g,slot):
	if blasts>=2: return
	blasts+=1
	var f=g.powder
	var p=f.barrels[slot]
	var flame=link==g.FIRE
	var spike=p+p.direction_to(f.start)*rules.spike
	var count=0
	g.fx("keg_burst",p,g.HUES[partner],rules.flash,radius)
	g.burst(p,g.GOLD,16)
	if flame: g.fx("keg_fire",f.start,g.FLAME,rules.flash,rules.line_width,f.barrels[1])
	if _focused: g.fx("beam",p,g.MINT,rules.flash,rules.beam,spike)
	for e in g.enemies:
		if count>=rules.limit: break
		if e.hp<=0: continue
		var lit=flame and g.sling.crosses(e.p,e.r,f.start,f.barrels[1],rules.line_width)
		var in_blast=e.p.distance_to(p)<=radius+e.r or (_focused and g.sling.crosses(e.p,e.r,p,spike,rules.beam))
		if not lit and not in_blast: continue
		count+=1
		if lit: g.ignite(e,0,owner)
		if in_blast: _support_hit(g,e)
		g.damage(e,(rules.damage if in_blast else rules.scorch)*_power,false,owner)
	hits+=count
	g.impact_time=maxf(g.impact_time,0.055)
	g.shaken=maxf(g.shaken,0.13)
	g.play_fx("boom")
	var action="夺火" if link<0 else g.CARDS[link]
	if flame: action="余火烧穿引线"
	elif link==g.ECHO: action="回响双爆"
	elif link==g.SHADE: action="留身引爆"
	_say("%s · 命中 %d 次 · %s%s"%[action,hits,g.MASKS[partner],rules.tips[partner]])

func draw_fire(g,f,t):
	var fade=1.0-t
	g.draw_line(f.p,f.to,Color(g.FLAME,0.23*fade),f.r*2)
	g.draw_line(f.p,f.to,Color(g.GOLD,fade),4)
	var n=9 if g.subtle else 22
	for i in n:
		var at=f.p.lerp(f.to,(i+0.5)/n)
		var h=7 if g.subtle else 9+roundi(22*absf(sin(i*7+t*5)))
		var tip=at+Vector2(-4,-h)
		g.draw_line(at+Vector2.DOWN*6,tip,Color(g.FLAME,fade),12)
		g.draw_line(at,at.lerp(tip,0.64),Color(g.GOLD,fade),6)
		g.diamond(tip,4,Color(g.WHITE,fade))

func draw_burst(g,f,t):
	var p=f.p
	var fade=1.0-t
	var r=f.r*(1.0-pow(1.0-t,4))
	g.draw_circle(p,r,Color(g.GOLD,0.16*fade))
	g.draw_arc(p,f.r,0,TAU,44,Color(g.MINT,fade),3)
	g.draw_arc(p,r,0,TAU,36,Color(g.GOLD,fade),5)
	var count=6 if g.subtle else 14
	for i in count:
		var d=Vector2.from_angle(TAU*i/count)
		var q=p+d*r*(0.77 if i%2 else 1.0)
		g.draw_line(q-d*19*fade,q,Color(f.c,fade),7)
		g.diamond(q,7*fade,Color(g.WHITE,fade))
