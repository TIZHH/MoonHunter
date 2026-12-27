extends "res://tests/mask_growth.gd"

const FILE="res://.build/focused-forms.dat"

func forms():
	for mask in 4:
		setup(mask)
		var base=g.weapon(mask)
		check(growth.take(mask,4) and not growth.take(mask,0),"focused excludes wide")
		check(growth.options(mask)==[1] and g.weapon(mask).get("focused",false),"focused leaves passive chain")
		for id in [1,2,3]: check(growth.take(mask,id),"passive after focused")
		check(growth.options(mask).is_empty() and not base.get("focused",false),"complete without changing armory")
		growth.reset()
		check(growth.take(mask,0) and not growth.take(mask,4),"wide excludes focused")
		check(not g.weapon(mask).get("focused",false),"profile reset")

func piercing_arrow():
	setup(g.CROW)
	var speed=g.weapon(g.CROW).speed
	growth.take(g.CROW,1)
	growth.take(g.CROW,4)
	var line=[]
	for i in range(1,7): line.append(target(Vector2.RIGHT*75*i))
	var side=target(Vector2(270,68))
	fire()
	check(g.shots.size()==1 and g.shots[0].v.length()>speed,"one fast arrow")
	for i in 36: g.update_shots(DT)
	for i in 5:
		check(line[i].hp<line[i].maxhp and line[i].frost==2,"five pierces retain frost passive")
	check(line[5].hp==line[5].maxhp and side.hp==side.maxhp and g.shots.is_empty(),"arrow stops after five")

func thrust():
	setup(g.FOX)
	growth.take(g.FOX,4)
	var w=g.weapon(g.FOX)
	check(w.reach==225 and is_equal_approx(w.arc,0.86),"long narrow blade")
	var tip=target(Vector2.RIGHT*214)
	var side=target(Vector2(100,100))
	var rear=target(Vector2.LEFT*100)
	for index in 3:
		var hp=tip.hp
		g.attack(g.FOX,g.hero,Vector2.RIGHT,index,1.0,-1,false,true)
		check(tip.hp<hp and rear.hp==rear.maxhp and side.hp==side.maxhp,"narrow swing "+str(index+1))

func fire_round():
	setup(g.WOLF)
	# Avoid the stag's forward beam when measuring the third impact.
	g.pair[1]=g.FOX
	growth.take(g.WOLF,4)
	var a=target(Vector2.RIGHT*70)
	var b=target(Vector2.RIGHT*185)
	var c=target(Vector2.RIGHT*300)
	var last=target(Vector2.RIGHT*470)
	var side=target(Vector2(300,50))
	fire()
	check(g.shots.size()==1,"single fire round")
	for i in 36:
		g.update_shots(DT)
		if b.burn>0: break
	check(a.burn>0 and b.burn>0 and c.burn==0 and side.hp==side.maxhp,"no early shock")
	for i in 36: g.update_shots(DT)
	check(c.burn>0 and g.combo_hits[g.WOLF]==1 and side.hp<side.maxhp,"third hit produces one shock")
	check(side.burn==0 and last.hp==last.maxhp and g.shots.is_empty(),"only pierced enemies ignite")

func thunder_line():
	setup(g.STAG)
	growth.take(g.STAG,4)
	# Reverse insertion order to test nearest-first truncation along the ray.
	var line=[]
	for i in range(5,0,-1): line.push_front(target(Vector2.RIGHT*75*i))
	var side=target(Vector2(150,70))
	g.cursor=line[0].p
	fire()
	for i in 4: check(line[i].hp<line[i].maxhp,"four beam contacts")
	check(line[4].hp==line[4].maxhp and is_equal_approx(g.dealt[g.STAG],4*g.weapon(g.STAG).damage*g.power),"beam stops after four direct hits")
	check(side.hp<side.maxhp and side.ice>0 and g.stag_links.last_sub==g.CROW,"only reserve refraction reaches flank")

func checkpoint():
	g.new_hunt()
	g.free_build.advance()
	g.wave=1
	growth.take(g.CROW,4)
	growth.take(g.FOX,0)
	var save=g.RunSave.snapshot(g)
	check(g.RunSave.write(g,FILE,save),"opposite forms on different masks are valid")
	# Keep exactly two picks. A rejection must come from the conflict and
	# not from exceeding the first act's budget.
	for ids in [[0,4],[4,0]]:
		var bad=save.duplicate(true)
		bad.owned[g.CROW]=ids
		bad.owned[g.FOX]=[]
		check(not g.RunSave.restore(g,bad) and not g.RunSave.write(g,FILE,bad),"conflicting forms rejected in either order")
	g.new_hunt()
	var loaded=g.RunSave.read(g,FILE)
	check(loaded==save and g.RunSave.restore(g,loaded),"invalid write preserves prior camp")
	g.launch_wave()
	check(g.wave==1 and g.weapon(g.CROW).get("focused",false) and g.weapon(g.FOX).arc==TAU,"both forms restored")
	check(not growth.take(g.CROW,0) and not growth.take(g.FOX,4),"exclusion survives reload")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.save_path=""
	g.sound_on=false
	g.guide=false
	growth=g.growth
	forms()
	piercing_arrow()
	thrust()
	fire_round()
	thunder_line()
	checkpoint()
	print("focused forms failures: ",errors)
	quit(1 if errors else 0)
