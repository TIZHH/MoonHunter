extends SceneTree

var g
var errors=0
func _initialize():
	call_deferred("run")

func check(ok,msg):
	if not ok:
		printerr("FAIL ",msg)
		errors+=1

func solo(mask,distance,post):
	g.begin_hunt()
	g.wave=4
	g.start_wave()
	g.boss.p=g.hero+Vector2.RIGHT*distance
	if post: g.zone("post",g.hero+Vector2.RIGHT*250,8)
	var wait=0.0
	var strikes=0
	for t in 480:
		wait-=1.0/60
		if wait<=0:
			wait=g.attack(mask,g.hero,Vector2.RIGHT,strikes,1.0,-1,false,false)
			if wait>0.1: strikes+=1
		g.update_shots(1.0/60)
		g.update_zones(1.0/60)
	return [roundi(g.dealt[mask]),g.combo_hits[mask]]

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	for d in [100,300,520]:
		var result=[]
		for m in 4: result.append(solo(m,d,false))
		result.append(solo(g.STAG,d,true))
		print("stationary boss 8s ",d,"px [damage,proc] crow fox wolf stag stag+post ",result)
		check(result[4][1]==0 and result[4][0]==(264 if d==520 else 394),"single target, staff via relay")
	g.pair=[g.STAG,g.FOX]
	g.begin_hunt()
	g.enemies.clear()
	g.spawn(g.BOSS,g.hero+Vector2(340,0))
	var post=g.zone("post",g.hero+Vector2(220,0),8)
	var outside=g.hero+Vector2(80,19)
	var inside=g.hero+Vector2(90,-18)
	var distant=g.hero+Vector2(158,0)
	var beyond=g.hero+Vector2(260,0)
	for p in [distant,beyond,inside,outside]: g.projectile(p,Vector2.LEFT)
	g.attack(g.CROW,g.hero,Vector2.RIGHT,0,1.0,-1,false,false)
	g.update_zones(0.02)
	g.attack(g.STAG,g.hero,Vector2.RIGHT,0,0.5,-1,false,false)
	check(g.shots.size()==5,"passive post and shade cannot intercept")
	g.attack(g.STAG,g.hero,Vector2.RIGHT,0,1.0,-1,false,false)
	check(g.shots.size()==4 and g.shots[0].p==distant and g.shots[2].p==outside,"auto relay blocks only closest shot")
	g.cursor=post.p
	g.attack(g.STAG,g.hero,Vector2.RIGHT,0,1.0,-1,false,true)
	check(g.shots.size()==3 and g.shots[0].p==beyond,"manual relay")
	g.attack(g.STAG,g.hero,Vector2.RIGHT,0,1.0,-1,false,true)
	check(g.shots.size()==3 and g.shots.back().mask==g.CROW and g.parries==0,"line bounds, allies and fox stats")
	g.enemies.clear()
	g.projectile(inside,Vector2.LEFT)
	g.attack(g.STAG,g.hero,Vector2.RIGHT,0,1.0,-1,false,true)
	check(g.shots.size()==4,"no interception without a target")
	print("relay checks failed: ",errors)
	quit(1 if errors else 0)
