extends "res://tests/ferry_play.gd"

func choose(mask,id):
	var i=f.offers.find([mask,id])
	check(g.mode=="growth" and i>=0,"offer %s / %d"%[g.MASKS[mask],id])
	if i<0: return
	key(KEY_1+i)
	check(g.mode=="fight" and id in g.growth.owned[mask],"immediate pick")

func end_stage():
	g.free_build.leg=g.free_build.rules.legs_per_stage-1
	g.elapsed=29.999
	g.impact_time=0.0
	g._process(DT)
	check(g.mode=="free_menu" and not g.save_failed,"camp checkpoint")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	f=g.free_build
	g.save_path="res://.build/unified-test.dat"
	await snap("unified_title")
	check(g.title_actions()==["free_open","help","settings"],"one start mode")
	key(KEY_DOWN)
	key(KEY_ENTER)
	await snap("unified_help")
	key(KEY_ESCAPE)
	# Exercise archived multi-map rules independently of the live title.
	g.new_hunt()
	check(g.mode=="free_menu" and f.active and g.pair==[0,1],"one opening")
	key(KEY_D)
	key(KEY_S)
	key(KEY_1)
	key(KEY_TAB)
	key(KEY_Q)
	check(g.pair==[0,2] and f.edit==1 and f.mains==[-1,-1] and f.links==[-1,-1],"no starter card")
	for i in 5: key(KEY_TAB)
	key(KEY_Q)
	await snap("unified_menu")
	key(KEY_ENTER)
	check(g.deck.is_empty() and g.other_deck.is_empty() and g.mode=="fight" and g.glade_selected,"bare")
	g.invul=100
	key(KEY_E)
	var cd=g.card_cd
	key(KEY_Q)
	check(g.hand==1 and g.other_card_cd==cd and cd>0 and g.card_cd==0 and f.casts==1,"swap never casts")
	key(KEY_E)
	frames(15)
	check(g.card_cd>0 and g.other_card_cd<cd and f.casts==2,"independent E")
	await snap("unified_duo")
	frames(68)
	key(KEY_Q)
	frames(460)
	check(f.offers.size()==6 and g.mode=="growth","natural first pause")
	await snap("unified_growth")
	choose(0,0)
	frames(20)
	g.elapsed=21
	frames(1)
	choose(0,1)
	end_stage()
	check(f.stage==1 and f.mains==[0,1] and f.links==[-1,-1],"main unlock")
	key(KEY_G)
	key(KEY_D)
	key(KEY_W)
	key(KEY_ESCAPE)
	g.checkpoint=g.RunSave.read(g,g.save_path)
	var damaged=g.checkpoint.duplicate(true)
	damaged.owned[0]=[3]
	check(not g.RunSave.write(g,g.save_path,damaged) and g.RunSave.read(g,g.save_path)==g.checkpoint,"bad dependency rejected atomically")
	key(KEY_ENTER)
	check(g.mode=="free_menu" and f.stage==1 and f.stats[0]==1 and f.mains==[1,1] and f.links==[-1,-1] and g.cave_selected and g.growth.owned[0]==[0,1],"restore camp")
	key(KEY_ENTER)
	key(KEY_E)
	check(g.next_card()==g.THROW and g.card_cd>0 and g.cave.active,"fixed skill and route")
	for n in 2:
		g.elapsed=9+12*n
		frames(1)
		choose(0,2+n)
	end_stage()
	key(KEY_D)
	key(KEY_D)
	key(KEY_D)
	check(f.mains[0]==-1 and f.links==[2,4],"base plus link")
	await snap("unified_links")
	key(KEY_ENTER)
	key(KEY_E)
	check(g.delayed.size()==1 and g.next_card()==-1,"base echo")
	frames(35)
	check(g.delayed.is_empty(),"echo triggered")
	key(KEY_ESCAPE)
	key(KEY_T)
	g.checkpoint=g.RunSave.read(g,g.save_path)
	key(KEY_ENTER)
	check(g.mode=="fight" and g.elapsed==0 and g.wave==2 and g.growth.owned[0].size()==4,"continue from start")
	g.elapsed=14
	frames(1)
	choose(1,1)
	end_stage()
	key(KEY_D)
	key(KEY_F)
	key(KEY_Q)
	key(KEY_F)
	check(f.wind[0]==1 and f.returns[1],"both evolutions")
	key(KEY_ENTER)
	key(KEY_E)
	check(g.blade.phase=="aim" and g.hand==1,"returning blade")
	key(KEY_Q)
	key(KEY_E)
	check(g.wind_evo.kind==g.wind_evo.SHIELD,"shield on second hand")
	g.elapsed=14
	frames(1)
	choose(1,2)
	end_stage()
	key(KEY_Q)
	await snap("unified_camp")
	key(KEY_ENTER)
	key(KEY_E)
	check(g.delayed.size()==2 and g.boss!=null,"boss and upgraded echo")
	frames(10)
	key(KEY_ESCAPE)
	await snap("unified_pause")
	key(KEY_ESCAPE)
	if g.boss!=null: g.boss.hp=0
	g.impact_time=0.0
	g._process(DT)
	check(g.mode=="free_result" and g.win and g.RunSave.read(g,g.save_path).is_empty(),"win clears save")
	await snap("unified_result")
	key(KEY_R)
	check(f.mains==[-1,-1] and g.growth.owned[0].is_empty() and f.stats[0]==0,"new run reset")
	# Check combinations that used to rely on a nonempty cycle or a subsequent card.
	for i in 2: f.advance()
	g.wave=2
	f.mains=[-1,-1]
	f.links=[g.SHADE,g.ECHO]
	f.roads[2]=3
	g.launch_wave()
	check(g.hunt.route==1 and g.hunt.active(),"priest instead of star")
	key(KEY_E)
	check(g.zones.any(func(z): return z.k=="shade" and z.mask==1),"base shade")
	g.damage(g.hunt.foe,1e6)
	await snap("unified_elite")
	g.hp=0
	g.impact_time=0.0
	g._process(DT)
	check(g.mode=="free_result" and not g.win and g.checkpoint.is_empty(),"loss clears run")
	key(KEY_R)
	for i in 5: key(KEY_TAB)
	key(KEY_ENTER)
	g.invul=100
	frames(541)
	await snap("unified_wolf")
	choose(2,1)
	g.elapsed=21
	frames(1)
	choose(3,1)
	end_stage()
	g.launch_wave()
	g.elapsed=9
	frames(1)
	await snap("unified_lines")
	choose(2,2)
	g.elapsed=21
	frames(1)
	choose(3,2)
	end_stage()
	f.mains=[g.BAIT,g.FUSE]
	f.links=[g.SHADE,g.FIRE]
	g.launch_wave()
	key(KEY_E)
	check(g.live_decoy()!=null and g.next_card()==g.BAIT,"fixed decoy")
	key(KEY_Q)
	key(KEY_E)
	check(g.elements_tool.fire_time>0 and g.next_card()==g.FUSE,"fixed fuse plus fire")
	g.elapsed=14
	frames(1)
	await snap("unified_finishers")
	choose(2,3)
	print("unified errors ",errors)
	quit(int(errors>0))
