extends "res://tests/ferry_play.gd"

func pool():
	g.new_hunt(true)
	g.launch_wave()
	var l=g.night.loot
	for i in 360:
		var p=g.bound(Vector2(110+i%23*48,140+i/23*31))
		l.drop(g,{"p":p})
		g.kills+=1
	var data=l.snapshot()
	var found=[0,0,0]
	for item in l.active: found[item.kind]+=item.value
	check(l.active.size()<=l.rules.capacity and l.totals==found and found[0]==360 and found[2]>0,"bounded pool and conserved drops")
	check(l.valid(data) and l.restore(data),"restorable pool")
	l.magnet()
	for i in 100: l.tick(g,DT)
	check(not l.active.any(func(item): return item.kind==0),"full-field pickup")
	l.begin(g)
	check(l.active.is_empty() and l.pool.size()<=l.rules.capacity and l.totals==[0,0,0],"no stale items")
	l._place(2,g.hero)
	l.tick(g,DT)
	check(l.active.size()==1,"heart waits at full life")
	g.hp-=1
	l.tick(g,DT)
	check(g.hp==8 and l.active.is_empty(),"heart collected once")

func endurance():
	g.new_hunt(true)
	g.hunt_seed=12712
	g.launch_wave()
	var n=g.night
	var peak=0
	var minute=0
	var stars=0
	var levels=0
	# One accelerated clock pass. Keep the scripted rider alive to exercise
	# every enemy schedule, including all four groups of late elites.
	g.invul=INF
	for frame in 73000:
		if g.mode=="free_result": break
		if g.mode=="night_stat":
			g.activate("night_stat",levels%3)
			levels+=1
			continue
		if g.mode=="growth":
			if stars%2==1 and n.skills_left(g):
				g.activate("night_e")
			else:
				g.activate("growth_take",0)
				stars+=1
			continue
		if g.mode=="night_skill":
			g.activate("night_skill",0)
			stars+=1
			continue
		if g.mode!="fight": break
		var target=g.CENTER+Vector2(cos(g.elapsed*0.65)*386,sin(g.elapsed*1.3)*163)
		for item in n.loot.active:
			if item.kind==1:
				target=item.p
				break
		g.walking=g.hero.direction_to(target)
		if g.card_cd<=0: g.request_card()
		g.step(DT)
		peak=maxi(peak,g.enemies.size())
		if g.elapsed>=60*(minute+1) and g.mode=="fight":
			minute+=1
			check(g.RunSave.valid(g,g.RunSave.snapshot(g)),"checkpoint minute "+str(minute))
			check(n.active and g.glade.active and g.wave==0,"single arena")
			if minute in [1,5,10,15,19]: print("minute ",minute," level ",n.level," kills ",g.kills," in field ",g.enemies.size()," stars ",stars)
	print("end at ",g.elapsed," peak ",peak," drops ",n.loot.totals," xp level ",n.level," gold spent ",stars)
	check(g.mode=="free_result" and g.win and peak<=g.MOB_LIMIT and minute==19,"uninterrupted 20-minute clock")
	var limit=int(g.growth.night_rules.path_limit)
	for mask in g.pair:
		check(g.growth.learned(mask)==limit and g.growth.shape_id(mask)>=0,"all passives and one weapon shape")
	check(stars==g.pair.size()*(limit+1+4) and f.ranks==[4,4],"gold spent on both weapons and all skill ranks")
	check(n.loot.active.size()<=n.loot.rules.capacity,"overflow remains bounded")
	# Isolate a pickup beyond the last evolution without changing the result above.
	g.mode="fight"
	var card=g.next_card()
	g.card_cd=2
	g.other_card_cd=3
	n.add_gold(g)
	n.resolve(g)
	check(g.card_cd==0 and g.other_card_cd==0 and g.next_card()==card,"full build gold refreshes both skills")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.save_path=""
	f=g.free_build
	pool()
	endurance()
	print("night checks: ",errors)
	quit(int(errors>0))
