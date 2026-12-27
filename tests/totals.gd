extends SceneTree
var errors=0
func check(ok,msg):
	if not ok:
		printerr(msg)
		errors+=1

func _initialize():
	call_deferred("run")

func run():
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.pair=[g.CROW,g.WOLF]
	g.begin_hunt()
	g.enemies.clear()
	var t=g.spawn(0,g.hero+Vector2(66,0))
	g.ignite(t,2,g.CROW)
	g.hand=1
	g.update_enemy(t,0.20,null)
	check(g.dealt==[5.0,0.0,0.0,0.0],"burn owner survives swap")
	g.hit(t,80,g.WOLF)
	g.damage(t,42)
	check(g.dealt[g.WOLF]==t.maxhp-5 and g.final_hits[g.WOLF]==1,"overkill or duplicate")
	var elite=g.spawn(3,g.hero+Vector2(121,0))
	elite.mark=3.0
	elite.fuse_owner=g.CROW
	g.damage(elite,20,true,g.WOLF)
	g.explode(elite)
	check(g.dealt[g.CROW]==11.0 and g.dealt[g.WOLF]==t.maxhp-5+20,"fuse ownership")
	g.start_wave()
	check(g.dealt[g.CROW]==11.0,"between waves")
	g.begin_hunt()
	check(g.dealt[g.CROW]==0 and g.final_hits[g.WOLF]==0,"restart")
	g.pair=[g.CROW,g.FOX]
	g.begin_hunt()
	g.enemies.clear()
	var a=g.spawn(0,g.hero)
	var b=g.spawn(0,g.hero+Vector2(24,0))
	g.chill(a,3)
	g.hit(a,90,g.FOX)
	check(g.combo_hits==[1,1,0,0] and g.dealt[g.FOX]==a.maxhp+17 and b.hp==b.maxhp-17 and g.final_hits[g.FOX]==1,"shatter attribution")
	print("stats checks failed: ",errors)
	quit(1 if errors else 0)
