extends RefCounted

# Silent tabletop range. The real simulator runs against independent dummies
# with a copy of the pending build. No calls reach the player's RNG or loot.
const STEP=1.0/60
var build=preload("res://scripts/solo_build.gd").new()
var firearm=preload("res://scripts/solo_weapon.gd").new()
var solo_id=1
var solo_rng=RandomNumberGenerator.new()
var hero=Vector2.ZERO
var aim=Vector2.RIGHT
var cursor=Vector2.ZERO
var attack_cd=0.0
var attack_fired=false
var enemies=[]
var _scale=1.0
var _acc=0.0
var _restart=-1.0
var _flash=0.0
var _blast=0.0
var _blast_size=0.0
var _at=Vector2.ZERO
var _speed=1.0
var _still=false
var _time=0.0
var _crossing=0.0
var _show_crit=false
var _effect=""
var _point=Vector2.ZERO
var _age=1.0
var _relay_targets=false
var _demo=""
var _lane=0

func setup(g,card):
	solo_id=g.solo_id
	if not build.restore(solo_id,g.build.snapshot()) or not build.apply(card.id): return false
	solo_rng.seed=173
	firearm.reset(self)
	_still=g.subtle
	if solo_id==0:
		_bow_setup(card)
		return true
	_demo=card.id
	var w=firearm.profile
	var span=clampf(w.reach,260,475)
	_scale=205.0/span
	_speed=clampf(0.62*span/260.0*630.0/w.speed,0.3,0.95)
	_crossing=span/w.speed
	var sites=[Vector2(0.41,0),Vector2(0.65,0),Vector2(0.89,0)]
	if _demo=="breach":
		var near=firearm.rules.mods.breach.reach/span
		# The centre dummy triggers the wave before the flanking pair,
		# including with a slug which only breaches on direct contact.
		sites=[Vector2(0.45,0)*near,Vector2(0.86,-0.22)*near,
			Vector2(0.86,0.22)*near,Vector2(0.84,0)]
	elif _demo in ["evade","crossfire"]:
		_lane=-1
		hero.y=_lane*18.0/_scale
		cursor=Vector2(span*0.78,0)
		sites=[cursor/span]
	elif _demo=="sunder":
		sites=[Vector2(70.0/span,0)]
	elif _demo=="blast":
		sites=[Vector2(0.53,0),Vector2(0.76,-0.17),Vector2(0.82,0.16)]
	elif not w.cannon and _demo not in ["pierce","focus"]:
		sites=[Vector2(0.65,0),Vector2(0.77,-0.19),Vector2(0.77,0.19)]
	for site in sites:
		enemies.append({"p":site*span,"hp":999,"r":13.0,"hit":0.0})
	# Open on the actual special shot or reload even in still mode. For
	# crossfire, start with one shell and let normal firing leave the casing.
	var time=_crossing*(0.73 if _demo=="blast" else (0.7 if w.cannon or w.storm else 0.53))
	if _demo in ["compact","evade","crossfire"]: firearm.ammo=1
	if _demo in ["compact","evade"]:
		time=w.reload*0.52
	elif _demo in ["breach","focus","crossfire","sunder"]:
		for i in ceili((2*w.interval+w.reload+_crossing+0.1)/STEP):
			_step()
			if _effect==_demo: break
		match _demo:
			"focus": time=_crossing*0.55/(firearm.rules.mods.focus.speed if w.cannon else 1.0)
			"crossfire": time=_crossing*0.40
			"breach": time=minf(0.085,_crossing*0.43)
			"sunder": time=0.056
	for i in maxi(1,roundi(time/STEP)): _step()
	return true

func _bow_setup(card):
	var w=firearm.profile
	_relay_targets=card.id=="relay"
	var span=minf(w.reach,540.0) if w.star or _relay_targets else w.reach
	_scale=198.0/span
	_crossing=span/w.speed
	_speed=0.72
	var sites=[Vector2(0.72,0),Vector2(0.81,-0.16),Vector2(0.81,0.16)]
	var pose=0.54
	if card.id=="repeater": firearm._count=int(firearm.rules.mods.repeater.every)-1
	_show_crit=card.id=="headshot"
	if card.id=="pin":
		sites=[Vector2(0.62,0)]
	elif _relay_targets:
		sites=[Vector2(0.34,0),Vector2(0.56,-0.16),Vector2(0.87,0.065)]
	elif card.id=="crescent":
		sites=[Vector2(0.45,0),Vector2(0.25,0.068)]
	elif card.id=="lance":
		sites=[Vector2(0.34,0),Vector2(0.55,0),Vector2(0.74,0.065)]
	elif w.star:
		sites=[Vector2(0.34,0),Vector2(0.52,-0.155),Vector2(0.72,0.14),Vector2(0.93,-0.11)]
		pose=0.95
	elif w.moon:
		sites=[Vector2(0.32,0),Vector2(0.63,0),Vector2(0.53,0.095)]
		pose=1.14
	elif card.id=="split":
		sites=[Vector2(0.40,0),Vector2(0.76,-0.16),Vector2(0.76,0.16)]
		pose=0.65
	elif card.id=="pierce":
		sites=[Vector2(0.36,0),Vector2(0.74,0)]
	if _show_crit:
		# Pick a demonstration seed where the first shot is critical.
		# Use the real crit chance on this and every subsequent shot.
		for i in 64:
			var prior=solo_rng.state
			if solo_rng.randf()<w.crit:
				solo_rng.state=prior
				break
		pose=0.8 if not w.star and not w.moon else 0.43
	for site in sites:
		enemies.append({"p":site*span,"hp":1 if _relay_targets else 999,"r":13.0,"hit":0.0})
	if card.id in ["pin","relay","crescent","lance"]:
		# Pick the representative frame from actual contact or turn events.
		# Heavy bolts, haste and feathers can all change the timing.
		for i in ceili((_crossing+w.interval+0.15)/STEP):
			_step()
			if w.pin and firearm.pin_count>=int(firearm.rules.mods.pin.hits)-1:
				# Two lit notches and the third incoming bolt explain the
				# trigger better than freezing on an unmarked explosion.
				return
			if _effect==card.id: break
		var pause=_crossing*(0.135 if _relay_targets else (0.20 if w.lance else 0.10))
		for i in maxi(1,roundi(pause/STEP)): _step()
		return
	for i in maxi(1,roundi(pose*_crossing/STEP)): _step()

func nearest(p,limit,skip=[]):
	var found=null
	for e in enemies:
		if e.hp<=0 or e in skip: continue
		var distance=p.distance_to(e.p)
		if distance<limit:
			found=e
			limit=distance
	return found

func solo_fire(kind,dir):
	if kind=="shot": _flash=0.10
	if kind=="reload": _lane=-_lane
	if kind in ["pin","relay","crescent","lance"] or (kind==_demo and kind in ["breach","focus","crossfire","sunder"]):
		_effect=kind
		match kind:
			"breach": _point=firearm.wave_point
			"focus": _point=hero
			_: _point=dir
		_age=0.0

func solo_blast(at,radius):
	_at=at
	_blast=0.22
	_blast_size=radius

func solo_hit(foe,amount,crit,dir,push,source):
	foe.hit=0.16
	if (firearm.profile.crescent or source=="breach") and push>0:
		# The full-size sweep pushes away from the hunter. Show the same
		# direction on a spring-mounted target within the preview frame.
		foe.kick=dir*minf(22,push*_scale)
	if _relay_targets:
		foe.hp-=amount
		if foe.hp<=0: foe.revive=0.46
	if _show_crit and crit: foe.flash=0.21

func _step():
	if solo_id==0 and firearm.profile.moon:
		# Shift the shooter sideways during flight so the return visibly
		# sweeps a second lane. Subsequent shots keep their original aim.
		_time+=STEP
		var shift=5.0 if firearm.profile.crescent else 12.5
		hero.y=(1.0-cos(_time/_crossing*PI))*shift/_scale
	_flash=maxf(0,_flash-STEP)
	_blast=maxf(0,_blast-STEP)
	_age+=STEP/(maxf(0.25,_crossing*0.75) if _effect=="crossfire" else 0.22)
	for e in enemies:
		e.hit=maxf(0,e.hit-STEP)
		if e.has("kick") and e.hit==0: e.erase("kick")
		if _relay_targets and e.hp<=0:
			e.revive-=STEP
			if e.revive<=0: e.hp=1
		if e.has("flash"): e.flash=maxf(0,e.flash-STEP)
	if _restart>=0:
		_restart-=STEP
		if _restart<=0:
			_restart=-1.0
			attack_cd=0.0
			_effect=""
			firearm.reset(self)
	else:
		attack_cd-=STEP
		if _lane!=0:
			# Move only while reloading. Aim from both sides of the shooting
			# lane at a single point, just like a held mouse target.
			if firearm.reload_left>0:
				var progress=clampf(1.0-attack_cd/firearm.reload_time,0,1)
				hero.y=_lane*lerpf(-18,18,progress)/_scale
			aim=hero.direction_to(cursor)
		if attack_cd<=0:
			attack_cd=firearm.shoot(self,true)+maxf(attack_cd,-STEP)
			var cycle=_lane!=0 or _demo=="compact" or (_demo=="focus" and _effect!="focus")
			if solo_id==1 and firearm.ammo==0 and not cycle:
				_restart=minf(0.85,firearm.profile.reach/firearm.profile.speed+0.19)
	firearm.tick(self,STEP)

func advance(dt):
	if _still: return
	_acc+=minf(dt,0.1)*_speed
	while _acc>=STEP:
		_step()
		_acc-=STEP

func draw(g,x,tint):
	var origin=Vector2(x-70,290)
	g.draw_dashed_line(origin+Vector2(0,3),origin+Vector2(208,3),Color(tint,0.16),2,5)
	if firearm.casing!=null:
		g.solo_art.wolf.casing(g.solo_art,g,(origin+firearm.casing*_scale).round(),true)
	for e in enemies:
		var p=(origin+e.p*_scale).round()
		if _relay_targets and e.hp<=0:
			g.sprite(g.mobs[0],p,2,Color(0.7,1,0.86,0.23))
			continue
		if e.has("kick"): p+=(e.kick*sin(PI*e.hit/0.16)).round()
		# Keep pushed dummies and blast rings inside the 302 x 106 panel.
		if solo_id==1: p.y=clampf(p.y,origin.y-34,origin.y+34)
		g.sprite(g.mobs[0],p+Vector2.RIGHT*roundf(32*e.hit),2,Color.WHITE if e.hit<=0 else Color(1,0.48,0.31))
		if e.hit>0: g.draw_arc(p,17-e.hit*30,-1.25,1.25,7,Color(tint,e.hit*5),3)
		if e.get("flash",0)>0:
			for axis in [Vector2.RIGHT,Vector2.DOWN]:
				var arm=axis*minf(20.0,e.flash*160)
				g.draw_line(p-arm,p+arm,g.GOLD,4)
				g.draw_line(p-arm*0.67,p+arm*0.67,g.WHITE,2)
	if _blast>0:
		var f=_blast/0.22
		var pos=origin+_at*_scale
		var room=minf(50-absf(pos.y-origin.y),148-absf(pos.x-x))
		var r=minf(room,minf(42,_blast_size*_scale))*(1.0-f*f)
		g.draw_circle(pos,r,Color("ff77333f"))
		g.draw_arc(pos,r,0,TAU,16,Color("ffad59",f),4)
		g.diamond(pos,12*f,Color.WHITE)
	for b in firearm.bullets:
		var delta=b.p*_scale
		if delta.x>217 or delta.x<0 or absf(delta.y)>45: continue
		if solo_id==0:
			var pos=(origin+delta).round()
			var pivot=origin+b.pivot*_scale
			if b.star and b.pivot!=b.origin:
				g.draw_line(origin+b.prev_pivot*_scale,pivot,Color("68cfffad"),2)
				g.draw_line(pivot,pos,Color("68cfffad"),2)
			elif b.relay and b.hops>0:
				g.draw_line(origin+b.prev_pivot*_scale,pivot,Color("70ffabbb"),3)
				g.draw_line(pivot,pos,Color("70ffabbb"),3)
			g.solo_art.preview_arrow(g,b,pos,minf(30.0,pos.distance_to(pivot)))
			continue
		var p=(origin+delta).round()+Vector2(0,b.barrel*3)
		var width=clampf(b.r*_scale,2,6)
		var flight=b.p.distance_to(b.origin)*_scale
		if _demo=="crossfire" and not b.shard and b.dir.dot(b.origin.direction_to(cursor))>0.99999:
			g.draw_line(origin+b.origin*_scale,p,Color(tint if b.echo else g.GOLD,0.75),2)
		if b.breach or b.focused or b.echo:
			g.solo_art.wolf.tracer(g,b,p,width,flight)
			continue
		var color=Color("ffda80") if b.shard or _demo=="crossfire" else tint
		var length=minf(flight,30 if b.cannon else 10)
		g.draw_line(p-b.dir*length,p,Color(color,0.66),width+1)
		g.diamond(p,width+1,color)
		g.diamond(p,maxf(1,width-1),g.WHITE)
	if solo_id==0: g.solo_art.preview_branch(g,firearm,origin,_scale,_effect,_point,_age)
	elif _age<1:
		g.solo_art.wolf.effect(g.solo_art,g,_effect,(origin+_point*_scale).round(),aim,_age,minf(0.62,_scale))
	origin+=hero*_scale
	var muzzle=(origin-Vector2(39+_flash*60,0)).round()
	if solo_id==0: g.solo_art.preview_bow(g,firearm.profile,muzzle)
	else:
		g.solo_art.preview_gun(g,firearm,muzzle)
		if firearm.reload_left>0 and _demo in ["compact","evade"]:
			var progress=1.0-firearm.reload_left/firearm.reload_time
			g.draw_rect(Rect2(x-47,327,108,4),g.BLUE)
			g.draw_rect(Rect2(x-47,327,108*progress,4),tint)
			g.diamond(Vector2(x-47+108*progress,329),4,g.WHITE)
			if _demo=="evade":
				g.solo_art.wolf.sprint(g,muzzle,Vector2(0,-_lane),progress)
	if _flash>0:
		g.diamond(origin,9*_flash*10,tint)
		g.diamond(origin,5*_flash*10,g.WHITE)
	for i in firearm.capacity:
		g.draw_rect(Rect2(x-120+i*9,325,6,9),tint if i<firearm.ammo else g.BLUE)
