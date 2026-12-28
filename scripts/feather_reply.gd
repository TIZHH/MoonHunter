extends RefCounted

static var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/feather_reply.json"))
var owners=[-1,-1,-1]
var _partners=[-1,-1,-1]
var _forms=[-1,-1,-1]
var _power=[1.0,1.0,1.0]
var _support=[1.0,1.0,1.0]
var _fired=[false,false,false]
var _chain=[]
var attacks=0
var skill=-1
var triggers=0
var notice=""
var notice_left=0.0

func clear():
	owners.fill(-1)
	_partners.fill(-1)
	_forms.fill(-1)
	_fired.fill(false)
	_chain.clear()
	attacks=0
	skill=-1
	triggers=0
	notice=""
	notice_left=0.0

func partner(i):
	return _partners[i] if i>=0 and i<3 else -1

func begin(g):
	clear()
	var f=g.plumes
	var state=g.encounter_rng.state
	# Keep the birds' two escorts on the far side of the feathers. Neither
	# escort blocks a hunter shooting at the middle feather from the start.
	for i in [0,2]:
		if g.enemies.size()>=g.MOB_LIMIT: break
		var at=f.spots[i]-f.dir*rules.flank
		if not g.FIELD.has_point(at) or at.distance_to(g.hero)<rules.safe: continue
		var e=g.spawn(0,at)
		e.hp=rules.escort
		e.maxhp=e.hp
		g.fx("ring",at,g.GOLD,0.2,20)
	g.encounter_rng.state=state

func tick(dt):
	notice_left=maxf(0,notice_left-dt)
	if notice_left<=0: notice=""

func _say(text):
	notice=text
	notice_left=rules.notice

func _remaining(g,mask):
	if g.plumes.phase!="warn": return 0
	return maxi(0,(2 if g.imprint_form(mask)==g.growth.WIDE else 1)-attacks)

func remaining(g):
	return _remaining(g,g.current())

func _aim(g,mask,p,dir,w,index):
	if _remaining(g,mask)<=0: return -1
	var f=g.plumes
	var best=-1
	var near=INF
	for i in 3:
		# Holding a wide swing on a marked quill must not spend the
		# second capture until the cursor leaves that quill.
		if f.taken[i]:
			if g.cursor.distance_to(f.spots[i])<=rules.radius: return -1
			continue
		var spot=f.spots[i]
		if not g.sling.aim_at(g,spot,rules.radius,mask,p,dir,w,index): continue
		var d=spot.distance_squared_to(g.cursor)
		if d<near:
			best=i
			near=d
	return best

func preview(g):
	return _aim(g,g.current(),g.hero,g.aim,g.next_weapon(),g.combo) if g.manual else -1

func _nearest(g):
	var f=g.plumes
	if f.phase!="warn" or skill>=0: return -1
	var best=-1
	var near=rules.cast
	for i in [1,0,2]:
		if f.taken[i]: continue
		var d=g.hero.distance_to(f.spots[i])
		if d<=near and (best<0 or d<near):
			best=i
			near=d
	return best

func extra(g):
	return _nearest(g) if g.card_cd<=0 and g.next_card()<0 else -1

func _take(g,i,mask,from_skill):
	if i<0 or mask not in g.pair or not g.plumes.claim(i): return
	if from_skill: skill=i
	else: attacks+=1
	var sub=g.pair[1-g.pair.find(mask)]
	owners[i]=mask
	_partners[i]=sub
	_forms[i]=g.imprint_form(mask)
	_power[i]=g.power if mask==g.current() else g.other_power
	_support[i]=g.power if sub==g.current() else g.other_power
	var p=g.plumes.spots[i]
	g.fx("ring",p,g.HUES[mask],0.26,35)
	g.burst(p,g.HUES[sub],6)
	g.play_fx("pluck")
	_say(("E 截羽" if from_skill else "截羽")+" · "+rules.actions[mask]+" + "+rules.support[sub])

func cast(g):
	_take(g,_nearest(g),g.current(),true)

func melee(g,mask,p,dir,w,index):
	var i=_aim(g,mask,p,dir,w,index)
	if i<0: return
	if mask==g.STAG: g.fx("bolt",p,g.HUES[mask],0.2,1,g.plumes.spots[i])
	_take(g,i,mask,false)

func tag(g,volley,mask,p,dir,w,index):
	var i=_aim(g,mask,p,dir,w,index)
	if i<0: return
	volley.plume_index=g.plumes.index
	volley.feather=i

func projectile(g,b,old):
	var i=b.volley.feather
	if not g.sling.crosses(g.plumes.spots[i],rules.radius,old,b.p,g.SHOT_RADIUS): return
	b.volley.erase("plume_index")
	if _remaining(g,b.mask)>0: _take(g,i,b.mask,false)

func _fire(g,a,b,share):
	if a.distance_squared_to(b)<1: return
	var z=g.zone("wall",a.lerp(b,0.5),rules.fire_time)
	z.axis=(b-a)*0.5
	z.mask=g.WOLF
	z.mult=share
	z.technique=g.Book.technique(g.WOLF,-1)
	g.fx("fireline",a,g.FLAME,0.3,20,b)

func _arc(g,p,bird,n,amount,carry_fire=false):
	_chain.clear()
	_chain.append(bird)
	for j in n:
		var other=g.nearest(p,rules.chain_range,_chain)
		if other==null: break
		_chain.append(other)
		g.fx("bolt",p,g.HUES[g.STAG],0.3,1,other.p)
		p=other.p
		if carry_fire: g.ignite(other,0,g.WOLF)
		g.damage(other,amount,false,g.STAG)
	_chain.clear()

# The stag behind a wolf draws lightning out of the long edges of the
# fire road, reaching enemies that would never step into the flames.
func _edge_arcs(g,a,b,bird,amount):
	var n=0
	for e in g.enemies:
		if e.hp<=0 or is_same(e,bird): continue
		var foot=Geometry2D.get_closest_point_to_segment(e.p,a,b)
		var d=e.p.distance_to(foot)
		if d<=g.crossing.wall_half_width+e.r or d>rules.edge_reach: continue
		g.fx("bolt",foot,g.HUES[g.STAG],0.33,1,e.p)
		g.damage(e,amount,false,g.STAG)
		n+=1
		if n>=rules.edge_arcs: break
	if n==0: _arc(g,a,bird,1,amount)

func _prepare(g,p,bird,sub):
	if sub not in [g.FOX,g.CROW]: return
	var n=0
	for e in g.enemies:
		if n>=rules.limit: break
		if e.hp<=0 or is_same(e,bird) or p.distance_to(e.p)>rules.assist_reach: continue
		n+=1
		if sub==g.CROW:
			g.chill(e,3,sub)
		else:
			g.fx("sever",e.p,g.HUES[sub],0.2,8,p)
			g.interrupt_attack(e,g.MINT)
			e.push=Vector2.ZERO
			e.p=g.bound(p+(e.p-p).limit_length(rules.pull))
	if sub==g.CROW: g.fx("frost_ring",p,g.HUES[sub],0.24,rules.assist_reach)
	else: g.fx("pull",p,g.HUES[sub],0.22,rules.assist_reach,p)

func _sweep(g,p,end,bird,mask,power):
	var n=0
	for e in g.enemies:
		if n>=rules.limit: break
		if is_same(e,bird) or e.hp<=0: continue
		if mask==g.CROW:
			if p.distance_to(e.p)>rules.frost+e.r: continue
			g.chill(e,3,mask)
		elif not g.sling.crosses(e.p,e.r,p,end,rules.edge): continue
		n+=1
		g.damage(e,rules.sweep*power,false,mask)

func trigger(g,i):
	var f=g.plumes
	var mask=owners[i]
	var bird=f.foe
	if mask<0 or _fired[i] or bird==null or bird.hp<=0: return
	_fired[i]=true
	triggers+=1
	var sub=_partners[i]
	var p=f.spots[i]
	var end=g.bound(p+f.dir*rules.trail)
	var power=_power[i]
	_prepare(g,p,bird,sub)
	match mask:
		g.CROW:
			g.fx("frost_ring",p,g.HUES[mask],0.35,rules.frost)
			g.chill(bird,3,mask)
			_sweep(g,p,end,bird,mask,power)
		g.FOX:
			g.fx("sever",p,g.HUES[mask],0.28,rules.edge,end)
			_sweep(g,p,end,bird,mask,power)
		g.WOLF:
			_fire(g,p,end,rules.fire_share)
			g.ignite(bird,0,mask)
		g.STAG: _arc(g,p,bird,int(rules.jumps),rules.zap*power,sub==g.WOLF)
	if sub==g.WOLF: _fire(g,p,end,rules.support_fire)
	elif sub==g.STAG:
		if mask==g.WOLF: _edge_arcs(g,p,end,bird,rules.arc*_support[i])
		else: _arc(g,p,bird,1,rules.arc*_support[i])
	var damage=rules.damage+(rules.focused if _forms[i]==g.growth.FOCUSED else 0)
	g.damage(bird,damage*power,false,mask)
	g.fx("ring",p,g.HUES[sub],0.29,48)
	g.burst(p,g.HUES[mask],9)
	g.impact_time=maxf(g.impact_time,0.048)
	g.shaken=maxf(g.shaken,0.085)
	g.play_fx(["frost","slash","ember","zap"][mask])
	if mask==g.STAG and sub==g.WOLF: _say("鸣鹿连电 · 烬狼点燃沿途敌人")
	elif mask==g.WOLF and sub==g.STAG: _say("烬狼铺火 · 鸣鹿电击两侧")
	else: _say(g.MASKS[mask]+rules.actions[mask]+" · "+g.MASKS[sub]+rules.support[sub])
