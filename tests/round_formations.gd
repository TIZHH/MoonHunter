extends "res://tests/ferry_play.gd"

func setup(index,cycle=0):
	g.new_hunt()
	g.hunt_seed=12612
	for i in index: g.free_build.next_round()
	g.free_build.cycle=cycle
	g.launch_wave()
	g.enemies.clear()
	g.next_spawn=INF
	g.free_build.picks=g.free_build.reward_times().size()

func series(index):
	setup(index)
	var record=[]
	var kinds=[]
	for n in 6:
		g.elapsed=1+n*2
		g.waves.pack(g,4,1.0)
		var heavies=0
		for e in g.enemies:
			check(e.p.distance_to(g.hero)>=245 and g.FIELD.has_point(e.p),"spawn clear of player")
			if e.k==3: heavies+=1
			if not e.k in kinds: kinds.append(e.k)
			record.append([e.k,e.p,e.hp,g.next_spawn])
		check(heavies<=1,"stagger heavies")
		g.enemies.clear()
	for kind in g.waves.rules.rounds[index].kinds:
		check(int(kind) in kinds,"missing kind "+str(kind)+" wave "+str(index))
	return record

func high_haste():
	setup(0,5)
	var f=g.free_build
	check(f.adjust(1,f.budget()),"full attack speed")
	g.manual=true
	g.cursor=g.hero+Vector2.RIGHT*100
	frames(30)
	check(g.combo>=6,"successful sub-100ms swings still advance combo")
	f.refund()
	check(f.adjust(3,f.budget()) and g.cooldown()>0 and g.cooldown()<1,"skill haste remains positive")

func sample(index,build):
	setup(index)
	var f=g.free_build
	if build:
		f.adjust(0,7)
		f.adjust(1,f.remaining())
		for id in [0,1,2,3]: g.growth.take(g.CROW,id)
	g.launch_wave()
	f.picks=f.reward_times().size()
	# Repeat the same circular movement and E inputs for both builds.
	var peak=0
	for i in 1800:
		if g.mode!="fight": break
		if g.card_cd<=0: g.request_card()
		g.walking=Vector2.from_angle(i*DT*1.75)
		g.step(DT)
		peak=maxi(peak,g.enemies.size())
	check(peak<=g.MOB_LIMIT,"bounded enemies")
	print("wave ",index+1," built ",build," kills ",g.kills," peak ",peak," hp ",g.hp," time ",snappedf(g.elapsed,0.1))

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.save_path=""
	check(g.waves.rules.rounds.size()==g.free_build.rules.rounds,"data lengths")
	for i in 13:
		var first=series(i)
		check(first==series(i),"repeatable wave "+str(i))
	high_haste()
	for index in [7,11]:
		for build in [false,true]: sample(index,build)
	print("waves failures: ",errors)
	quit(int(errors>0))
