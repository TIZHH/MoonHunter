extends SceneTree

var g
var rule
var errors=0

func check(ok,reason):
	if ok: return
	errors+=1
	printerr("FAIL ",reason)

func guard(distance=180):
	g.begin_hunt(true)
	g.enemies.clear()
	g.attack_cd=9
	g.next_spawn=9
	var e=g.foes.spawn(g,"warden",g.hero+Vector2.RIGHT*distance)
	e.post=e.p+Vector2.RIGHT*24
	return e

func lock(e,lure=null):
	e.cd=0
	g.update_enemy(e,0.01,lure)
	check(e.windup==rule.windup and e.charge==0 and e.launch==e.p,"locked warning precedes movement")

func launch(e):
	g.update_enemy(e,rule.windup+0.01,null)
	check(e.charge==rule.duration and e.windup==0 and e.p==e.launch,"charge starts on warning expiry")

func sidestep():
	var e=guard()
	g.update_enemy(e,0.01,null)
	check(e.k==3 and e.windup==0 and e.cd>0,"spawn delay")
	lock(e)
	var finish=e.lock
	g.hero+=Vector2.UP*(rule.radius+1)
	var safe=g.hero
	launch(e)
	g.update_enemy(e,rule.duration,null)
	check(g.hero==safe and g.hp==8 and e.p==finish and not e.shield_hit,"no retargeting outside the lane")
	g.update_enemy(e,rule.pause*0.75,null)
	check(e.p==finish and e.breath>0 and e.cd>0,"recovery window")
	g.update_enemy(e,rule.pause*0.5,null)
	check(e.p.distance_to(e.post)<finish.distance_to(e.post),"returns to the post")

func shield():
	var e=guard(120)
	lock(e)
	launch(e)
	var start=g.hero
	g.update_enemy(e,rule.duration*0.20,null)
	check(g.hp==8,"no hit ahead of shield")
	g.update_enemy(e,rule.duration*0.32,null)
	check(g.hp==7 and g.hero==start+e.dir*rule.push and e.shield_hit,"one hit and one shove")
	var shoved=g.hero
	g.invul=0
	g.update_enemy(e,rule.duration,null)
	check(g.hp==7 and g.hero==shoved and e.pattern==1,"one hit per charge even without immunity")
	e.cd=0
	g.update_enemy(e,rule.pause+0.01,null)
	check(e.windup>0 and not e.shield_hit,"next charge can hit again")
	e=guard()
	var shift=Vector2.RIGHT*(g.FIELD.position.x+10-g.hero.x)
	g.hero+=shift
	e.p+=shift
	e.post+=shift
	lock(e)
	launch(e)
	g.update_enemy(e,rule.duration,null)
	check(g.hp==7 and e.p.x==g.FIELD.position.x and g.hero.x==e.p.x,"wall clips charge and push")

func counterplay():
	var e=guard()
	var bait=g.zone("bait",e.p+Vector2.UP*115,3)
	lock(e,bait.p)
	check(e.lured and e.dir==Vector2.UP,"decoy draws charge")
	g.zones.clear()
	launch(e)
	g.update_enemy(e,rule.duration,null)
	check(g.hp==8 and e.p.y<e.post.y-100 and not e.lured,"guard leaves post after decoy expires")
	e=guard()
	lock(e)
	launch(e)
	g.walking=Vector2.RIGHT
	g.do_dash()
	for i in ceili(rule.duration*60)+1: g.step(1.0/60)
	check(e.shield_hit and g.hero.x>e.p.x and g.hp==8,"dash through active shield")
	e=guard()
	lock(e)
	g.chill(e,3)
	check(e.ice>0 and e.windup==0 and e.cd>=rule.recover,"freeze cancels warning")
	e=guard()
	lock(e)
	launch(e)
	g.update_enemy(e,0.05,null)
	g.thread_anchor=e.p+Vector2.RIGHT*45
	g.update_enemy(e,0.01,null)
	check(e.get("bound_until",0)>g.elapsed and e.charge==0 and g.hp==8,"silk cancels moving shield")
	e=guard()
	lock(e)
	launch(e)
	g.pull(g.hero,g.hero)
	check(e.charge==0 and e.p.distance_to(g.hero)<=26 and e.breath>0,"wind pulls guard off route")
	g.update_enemy(e,0.1,null)
	check(g.hp==8,"cancelled charge has no body hit")

func _initialize():
	g=load("res://scripts/combat.gd").new()
	rule=g.foes.rules.warden
	sidestep()
	shield()
	counterplay()
	g.free()
	print("Warden failures: ",errors)
	quit(1 if errors else 0)
