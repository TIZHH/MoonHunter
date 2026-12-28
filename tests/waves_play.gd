extends "res://tests/ferry_play.gd"

func bulk(value):
	for b in g.buttons:
		if b[1]=="free_stat" and b[2]==value:
			var ev=InputEventMouseButton.new()
			ev.button_index=MOUSE_BUTTON_RIGHT
			ev.pressed=true
			ev.position=b[0].get_center()
			g._input(ev)
			return
	check(false,"missing stat control "+str(value))

func resume_camp():
	var before=g.RunSave.snapshot(g)
	key(KEY_ESCAPE)
	g.checkpoint=g.RunSave.read(g,g.save_path)
	key(KEY_ENTER)
	check(g.mode=="free_menu" and before==g.RunSave.snapshot(g),"restore round "+str(f.round_index()))

func finish():
	g.elapsed=29.999
	g.impact_time=0
	g._process(DT)
	check(g.mode=="free_menu" and not g.save_failed,"round ends clean")

func migration():
	var data=g.RunSave.snapshot(g)
	data.version=2
	for field in ["cycle","leg","traded"]: data.erase(field)
	data.stats=[5,0,0,0]
	data.owned=[[],[],[],[]]
	data.survived=30.0
	check(g.RunSave.valid(g,data),"V2 fixture")
	var old=g.save_path+".v2"
	check(g.RunSave.write(g,old,data),"write isolated V2 fixture")
	var migrated=g.RunSave.read(g,old)
	check(migrated.version==3 and migrated.leg==0 and migrated.stats[0]==5 and g.RunSave.valid(g,migrated),"restore legacy budget")

func campaign():
	g.new_hunt()
	g.hunt_seed=12601
	var names=[]
	for i in 13:
		check(g.mode=="free_menu" and f.round_index()==i,"wave "+str(i+1))
		check(f.budget()==3+i+2*f.traded,"point budget")
		check(g.waves.title(g) not in names,"unique formation")
		names.append(g.waves.title(g))
		if i==0:
			await snap("w126_start")
			key(KEY_1)
			key(KEY_2)
			key(KEY_4)
		if i==1:
			check(f.traded==1 and f.remaining()==3 and g.ferry_enabled,"carry traded points and rotate road")
			key(KEY_TAB)
			check(g.pair==[0,1],"pair locked")
			key(KEY_R)
			if DisplayServer.get_name()=="headless": g.activate("free_bulk",1)
			else:
				await snap("w126_clear")
				bulk(1)
			check(f.stats==[6,0,0,0] and not f.adjust(0,1),"beyond old cap")
			await snap("w126_stack")
			resume_camp()
			var broken=g.RunSave.snapshot(g)
			broken.traded=2
			check(not g.RunSave.valid(g,broken),"no double claim")
		if i==3:
			migration()
			check(f.mains==[0,1] and f.links==[-1,-1],"unlocks main")
			key(KEY_R)
			g.activate("free_bulk",4)
			check(is_equal_approx(g.cooldown(),4.0/1.8),"actual E cooldown")
			await snap("w126_haste")
			if DisplayServer.get_name()=="headless": g.activate("free_bulk",-4)
			else: bulk(-4)
			check(f.remaining()==f.budget(),"refund one row")
			g.activate("free_bulk",1)
		if i==6: check(f.links==[2,4],"unlocks links")
		if i==9:
			key(KEY_F)
			check(f.wind[0]==1,"evolution")
			await snap("w126_form")
		if i==12:
			check(f.traded==2 and f.budget()==19,"eight cards and two trades")
			resume_camp()
			await snap("w126_boss")
		key(KEY_ENTER)
		check(g.mode=="fight" and not g.save_failed,"launch wave")
		if i==0:
			check(g.deck.is_empty() and g.other_deck.is_empty(),"empty opener")
			frames(300)
			await snap("w126_fight")
			frames(250)
			check(g.mode=="growth","first natural upgrade")
			await snap("w126_choice")
			key(KEY_R)
			check(g.mode=="fight" and f.traded==1 and g.growth.owned[0].is_empty(),"trade")
		if i==2:
			check(g.enemies.any(func(e): return e.k==2),"archers in opening formation")
			frames(210)
			check(g.enemies.any(func(e): return e.k==2),"third wave archers")
			await snap("w126_archers")
		if i==12: break
		for pick in range(f.picks,f.reward_times().size()):
			g.elapsed=f.reward_times()[pick]-0.001
			frames(1)
			if g.mode=="growth": key(KEY_1)
		finish()
	check(g.boss!=null,"boss at thirteen")
	key(KEY_ESCAPE)
	await snap("w126_pause")
	key(KEY_ESCAPE)
	g.boss.hp=0
	g.impact_time=0
	g._process(DT)
	check(g.mode=="free_result" and g.win and g.checkpoint.is_empty(),"first victory")
	await snap("w126_win")
	key(KEY_ENTER)
	check(f.cycle==1 and f.round_index()==0 and f.tier()==4 and f.budget()==20 and g.hp==8,"endless carryover")
	resume_camp()
	await snap("w126_cycle")
	key(KEY_ENTER)
	key(KEY_E)
	check(g.wind_evo.kind==g.wind_evo.SHIELD and g.delayed.size()==2,"evolution and links carry")
	key(KEY_Q)
	check(g.other_card_cd>0 and g.card_cd<=0,"Q does not cast")
	g.elapsed=9
	frames(1)
	check(f.traded==3 and g.mode=="fight","full tree converts automatically")
	g.hp=0
	frames(1)
	key(KEY_ENTER)
	check(g.mode=="free_result" and not g.win,"no endless after loss")
	key(KEY_R)
	check(f.budget()==3 and f.traded==0 and f.cycle==0 and f.mains==[-1,-1],"fresh restart")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.save_path="res://.build/w126-"+DisplayServer.get_name()+".dat"
	f=g.free_build
	await campaign()
	print("wave campaign failures: ",errors)
	quit(int(errors>0))
