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

func setup(g,card):
	if not build.restore(1,g.build.snapshot()) or not build.apply(card.id): return false
	solo_rng.seed=173
	firearm.reset(self)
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
	_still=g.subtle
	var time=span/w.speed*(0.73 if card.id=="blast" else (0.7 if w.cannon or w.storm else 0.53))
	for i in maxi(1,roundi(time/STEP)): _step()
	return true

func solo_fire(kind,_dir):
	if kind=="shot": _flash=0.10

func solo_blast(at,radius):
	_at=at
	_blast=0.22
	_blast_size=radius

func solo_hit(foe,_amount,_crit,_dir,_push,_source):
	foe.hit=0.16

func _step():
	_flash=maxf(0,_flash-STEP)
	_blast=maxf(0,_blast-STEP)
	for e in enemies: e.hit=maxf(0,e.hit-STEP)
	if _restart>=0:
		_restart-=STEP
		if _restart<=0:
			_restart=-1.0
			attack_cd=0.0
			firearm.reset(self)
	else:
		attack_cd-=STEP
		if attack_cd<=0:
			attack_cd=firearm.shoot(self,true)
			if firearm.ammo==0:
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
		var p=(origin+delta).round()+Vector2(0,b.barrel*3)
		var color=Color("ffda80") if b.shard else tint
		var width=clampf(b.r*_scale,2,6)
		var length=minf(delta.length(),30 if b.cannon else 10)
		g.draw_line(p-b.dir*length,p,Color(color,0.66),width+1)
		g.diamond(p,width+1,color)
		g.diamond(p,maxf(1,width-1),g.WHITE)
	g.solo_art.preview_gun(g,w,(origin-Vector2(39+_flash*60,0)).round())
	if _flash>0:
		g.diamond(origin,9*_flash*10,tint)
		g.diamond(origin,5*_flash*10,g.WHITE)
	for i in firearm.capacity:
		g.draw_rect(Rect2(x-112+i*9,322,6,9),tint if i<firearm.ammo else g.BLUE)
