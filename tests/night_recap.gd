extends "res://tests/night_weapons.gd"

var n
var recap

func _finish(win):
	if win:
		g.elapsed=n.rules.duration-0.01
	else:
		g.hp=1
		g.invul=0
		g.hurt("触碰敌人")
	g.impact_time=0
	g.attack_cd=INF
	g._process(DT)
	check(g.mode=="free_result" and g.win==win,"result reached via combat")
	check(not g.save_failed and g.checkpoint.is_empty() and g.RunSave.read(g,g.save_path).is_empty(),"result clears checkpoint")

func _click(action):
	if DisplayServer.get_name()=="headless":
		g.activate(action)
		return
	for button in g.buttons:
		if button[1]!=action: continue
		var event=InputEventMouseButton.new()
		event.button_index=MOUSE_BUTTON_LEFT
		event.position=button[0].get_center()
		event.pressed=true
		g._input(event)
		event.pressed=false
		g._input(event)
		return
	check(false,"missing result button "+action)

func _retry():
	key(KEY_ENTER)
	key(KEY_TAB)
	key(KEY_TAB)
	key(KEY_Q)
	key(KEY_ENTER)
	check(g.mode=="fight" and g.current()==g.STAG and g.pair[1-g.hand]==g.WOLF,"non-default lead and partner")
	g.enemies.clear()
	g.next_spawn=INF
	var target=dummy(150)
	g.damage(target,73.5)
	key(KEY_Q)
	g.damage(target,9999)
	check(g.dealt[g.STAG]==73.5 and g.dealt[g.WOLF]==126.5,"effective damage by mask excludes overkill")
	level_to(2)
	n.add_gold(g)
	n.resolve(g)
	key(KEY_1)
	check(g.growth.owned[g.WOLF].size()==1 and n.level==2,"learn an upgrade after swapping")
	var swapped=g.RunSave.snapshot(g)
	check(swapped.recap.lead==g.STAG and swapped.recap.damage==[126.5,73.5],"record by pair slot even with the second mask leading")
	g.elapsed=42
	_finish(false)
	check(recap.highlight(g).is_empty() and not recap.tip(g).is_empty(),"a tip is not an earned event")
	await snap("n137_loss")
	key(KEY_R)
	check(g.mode=="fight" and g.current()==g.STAG and g.pair[1-g.hand]==g.WOLF,"one key retries with original lead")
	check(g.kills==0 and g.elapsed==0 and g.hp==8 and n.level==1 and g.dealt.count(0.0)==4,"new run clears stats")
	check(g.growth.owned[g.WOLF].is_empty() and f.stats.count(0)==f.stats.size() and n.loot.active.is_empty(),"new run clears growth and drops")
	var fresh=g.RunSave.read(g,g.save_path)
	check(fresh.get("elapsed",-1)==0 and fresh.pair[fresh.hand]==g.STAG and fresh.kills==0,"retry wrote a fresh checkpoint")
	key(KEY_Q)
	_finish(true)
	key(KEY_TAB)
	check(g.mode=="free_menu" and g.pair[f.edit]==g.STAG and g.pair[1-f.edit]==g.WOLF,"Tab returns to original pairing")
	key(KEY_TAB)
	check(g.pair!=fresh.get("pair",[]),"menu can change the pair")

func _resume():
	key(KEY_ESCAPE)
	key(KEY_T)
	g.checkpoint=g.RunSave.read(g,g.save_path)
	key(KEY_ENTER)
	check(g.mode=="fight" and g.current()==g.WOLF,"restore current mask from the title")

func _minute():
	arena(g.CROW,g.WOLF)
	var front=dummy(86)
	var side=dummy(86,54)
	shoot()
	check(front.frost>0 and recap.event.is_empty(),"first slow has no shatter credit")
	key(KEY_Q)
	shoot()
	check(side.hp<side.maxhp and recap.event=="shatter" and not recap.highlight(g).is_empty(),"live volley earns shatter")
	g.elapsed=59.999
	g.impact_time=0
	g._process(DT)
	var score=g.dealt.duplicate()
	var saved=g.RunSave.read(g,g.save_path)
	check(saved.get("night_version")==4 and saved.elapsed>=60 and saved.has("recap"),"V4 minute checkpoint")
	if not saved.has("recap"): return
	var broken=saved.duplicate(true)
	broken.recap.damage[0]=INF
	check(not g.RunSave.write(g,g.save_path,broken),"non-finite damage cannot replace a good checkpoint")
	broken=saved.duplicate(true)
	broken.recap.lead=g.FOX
	check(not g.RunSave.valid(g,broken),"reject a lead outside the pair")
	broken=saved.duplicate(true)
	broken.recap.event="unknown"
	check(not g.RunSave.valid(g,broken),"reject an unknown event")
	_resume()
	check(g.dealt==score and recap.event=="shatter" and not recap.partial,"restored contributions and event")
	check(g.starting_pair==[g.CROW,g.WOLF],"saved lead differs from current mask")
	_finish(true)
	await snap("n137_win")
	_click("night_retry")
	check(g.mode=="fight" and g.current()==g.CROW and recap.event.is_empty(),"button retries without stale event")
	var old=saved.duplicate(true)
	old.night_version=3
	old.erase("recap")
	check(g.RunSave.write(g,g.save_path,old),"legacy checkpoint accepted")
	_resume()
	check(recap.partial and recap.highlight(g).is_empty() and g.dealt.count(0.0)==4,"no fabricated legacy history")
	var upgraded=g.RunSave.snapshot(g)
	check(g.RunSave.valid(g,upgraded) and upgraded.recap.partial and upgraded.recap.lead==g.WOLF,"partial stats survive re-save")
	_finish(false)
	await snap("n137_legacy")
	_click("night_repick")
	check(g.mode=="free_menu" and g.pair[f.edit]==g.WOLF,"legacy reselect uses resumed mask")
	key(KEY_ENTER)
	check(not recap.partial,"new run clears partial status")
	_finish(false)
	key(KEY_ESCAPE)
	check(g.mode=="title" and g.checkpoint.is_empty(),"Esc leaves result without a stale resume")

func _partners():
	for pair in n.PAIRS:
		for hand in 2:
			g.new_hunt(true)
			g.pair=pair.duplicate()
			f.edit=hand
			g.launch_wave()
			check(recap.tip(g).begins_with(g.MASKS[g.current()]),"tip starts with actual lead "+str(g.starting_pair))
	arena(g.CROW,g.WOLF)
	var p=g.hero+Vector2.RIGHT*110
	g.bond.ready=true
	g.bond.dash(g,g.hero,p)
	check(recap.event.is_empty(),"empty charged dash earns no credit")
	var runner=dummy(110)
	runner.hp=1
	g.bond.count=int(g.bond.rules.interval)-1
	g.bond.strike(g,g.CROW,runner,g.hero,Vector2.RIGHT)
	check(recap.event=="aid_2" and g.dealt[g.WOLF]==1,"lethal reserve assist counts")
	dummy(110)
	g.bond.dash(g,g.hero,p)
	check(recap.event=="dash_02","successful ice and fire dash replaces assist")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.save_path="res://.build/night137-"+DisplayServer.get_name()+".dat"
	f=g.free_build
	n=g.night
	recap=n.recap
	await _retry()
	await _minute()
	_partners()
	print("night recap failures: ",errors)
	quit(int(errors>0))
