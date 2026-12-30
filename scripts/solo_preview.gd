extends RefCounted

# Silent tabletop range. The real simulator runs against immortal dummies
# with a copy of the pending build. No calls reach the player's RNG or loot.
const STEP=1.0/60
var build=preload("res://scripts/solo_build.gd").new()
var firearm=preload("res://scripts/solo_weapon.gd").new()
var solo_id=1
var solo_rng=RandomNumberGenerator.new()
var hero=Vector2.ZERO
var aim=Vector2.RIGHT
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

func setup(g,card):
	solo_id=g.solo_id
	if not build.restore(solo_id,g.build.snapshot()) or not build.apply(card.id): return false
	solo_rng.seed=173
	firearm.reset(self)
	_still=g.subtle
	if solo_id==0:
		_bow_setup(card)
		return true
	var w=firearm.profile
	var span=clampf(w.reach,260,475)
	_scale=205.0/span
	_speed=clampf(0.62*span/260.0*630.0/w.speed,0.3,0.95)
	var sites=[Vector2(0.41,0),Vector2(0.65,0),Vector2(0.89,0)]
	if card.id=="blast":
		sites=[Vector2(0.53,0),Vector2(0.76,-0.17),Vector2(0.82,0.16)]
	elif not w.cannon and card.id!="pierce":
		sites=[Vector2(0.65,0),Vector2(0.77,-0.19),Vector2(0.77,0.19)]
	for site in sites:
		enemies.append({"p":site*span,"hp":999,"r":13.0,"hit":0.0})
	# Start with a representative frame even when motion is reduced.
	var time=span/w.speed*(0.73 if card.id=="blast" else (0.7 if w.cannon or w.storm else 0.53))
	for i in maxi(1,roundi(time/STEP)): _step()
	return true

func _bow_setup(card):
	var w=firearm.profile
	var span=minf(w.reach,540.0) if w.star else w.reach
	_scale=198.0/span
	_crossing=span/w.speed
	_speed=0.72
	var sites=[Vector2(0.72,0),Vector2(0.81,-0.16),Vector2(0.81,0.16)]
	var pose=0.54
	if card.id=="repeater": firearm._count=int(firearm.rules.mods.repeater.every)-1
	_show_crit=card.id=="headshot"
	if w.star:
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
		enemies.append({"p":site*span,"hp":999,"r":13.0,"hit":0.0})
	for i in maxi(1,roundi(pose*_crossing/STEP)): _step()

func nearest(p,limit,skip=[]):
	var found=null
	for e in enemies:
		if e in skip: continue
		var distance=p.distance_to(e.p)
		if distance<limit:
			found=e
			limit=distance
	return found

func solo_fire(kind,_dir):
	if kind=="shot": _flash=0.10

func solo_blast(at,radius):
	_at=at
	_blast=0.22
	_blast_size=radius

func solo_hit(foe,_amount,crit,_dir,_push,_source):
	foe.hit=0.16
	if _show_crit and crit: foe.flash=0.21

func _step():
	if solo_id==0 and firearm.profile.moon:
		# Shift the shooter sideways during flight so the return visibly
		# sweeps a second lane. Subsequent shots keep their original aim.
		_time+=STEP
		hero.y=(1.0-cos(_time/_crossing*PI))*12.5/_scale
	_flash=maxf(0,_flash-STEP)
	_blast=maxf(0,_blast-STEP)
	for e in enemies:
		e.hit=maxf(0,e.hit-STEP)
		if e.has("flash"): e.flash=maxf(0,e.flash-STEP)
	if _restart>=0:
		_restart-=STEP
		if _restart<=0:
			_restart=-1.0
			attack_cd=0.0
			firearm.reset(self)
	else:
		attack_cd-=STEP
		if attack_cd<=0:
			attack_cd=firearm.shoot(self,true)+maxf(attack_cd,-STEP)
			if solo_id==1 and firearm.ammo==0:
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
	var w=firearm.profile
	g.draw_dashed_line(origin+Vector2(0,3),origin+Vector2(208,3),Color(tint,0.16),2,5)
	for e in enemies:
		var p=(origin+e.p*_scale).round()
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
		var r=minf(42,_blast_size*_scale)*(1.0-f*f)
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
			g.solo_art.preview_arrow(g,b,pos,minf(30.0,pos.distance_to(pivot)))
			continue
		var p=(origin+delta).round()+Vector2(0,b.barrel*3)
		var color=Color("ffda80") if b.shard else tint
		var width=clampf(b.r*_scale,2,6)
		var length=minf(delta.length(),30 if b.cannon else 10)
		g.draw_line(p-b.dir*length,p,Color(color,0.66),width+1)
		g.diamond(p,width+1,color)
		g.diamond(p,maxf(1,width-1),g.WHITE)
	origin+=hero*_scale
	var muzzle=(origin-Vector2(39+_flash*60,0)).round()
	if solo_id==0: g.solo_art.preview_bow(g,w,muzzle)
	else: g.solo_art.preview_gun(g,w,muzzle)
	if _flash>0:
		g.diamond(origin,9*_flash*10,tint)
		g.diamond(origin,5*_flash*10,g.WHITE)
	for i in firearm.capacity:
		g.draw_rect(Rect2(x-112+i*9,322,6,9),tint if i<firearm.ammo else g.BLUE)
