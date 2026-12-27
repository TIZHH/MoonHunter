extends RefCounted

var config=preload("res://scripts/card_book.gd").balance.moon_hare
var foe=null
var start=Vector2.ZERO
var exit_point=Vector2.ZERO
var announced=false
var dispatched=false
var charges=0
var joint_cast=false
var notice=""
var until=0.0

func tick(g):
	if g.elapsed<config.warning or g.elapsed>=config.end or dispatched: return
	if not announced:
		announced=true
		var side=1 if g.hunt_seed&1 else -1
		var lane=g.CENTER.y+(config.lane_offset if g.hunt_seed&2 else -config.lane_offset)
		start=Vector2(g.FIELD.position.x if side==1 else g.FIELD.end.x,lane)
		exit_point=Vector2(g.FIELD.end.x if side==1 else g.FIELD.position.x,lane)
		g.play_fx("ready")
	if g.elapsed<config.start or g.enemies.size()>=g.MOB_LIMIT: return
	dispatched=true
	# This optional hunt cannot advance the regular spawn or reward sequence.
	var rng=g.encounter_rng.state
	foe=g.spawn(0,start)
	g.encounter_rng.state=rng
	foe.hare=true
	foe.hp=config.hp
	foe.maxhp=foe.hp
	foe.speed=config.speed
	foe.r=config.radius
	g.fx("ring",start,g.GOLD,0.35,46)

func run(g,dt):
	if foe.ice<=0:
		foe.p=foe.p.move_toward(exit_point,foe.speed*dt*(0.72 if foe.frost>0 else 1.0))
	if foe.p.distance_to(exit_point)>3 and g.elapsed<config.end: return
	g.burst(foe.p,g.GOLD,8)
	foe.hp=0
	foe=null
	notice="月兔逃走了"
	until=g.elapsed+0.95

func catch_hare(g):
	if foe==null: return
	g.fx("bolt",foe.p,g.GOLD,0.33,1,g.hero)
	g.fx("ring",g.hero,g.GOLD,0.34,96)
	g.play_fx("ready")
	foe=null
	charges=int(config.charges)
	g.swap_cd=0
	notice="击败月兔，Q 已就绪    /    本幕接下来 %d 次换面双面齐发"%charges
	until=g.elapsed+2.2
