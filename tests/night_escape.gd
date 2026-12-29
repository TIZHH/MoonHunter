extends "res://tests/night_weapons.gd"

# Both the forest and the practice room must use the equipped E, current aim
# and real cooldowns. Reading a cue must not redirect the next shot.
func _targets():
	for mask in [g.CROW,g.FOX,g.WOLF,g.STAG]:
		arena(mask,g.STAG if mask==g.WOLF else g.WOLF)
		g.manual=true
		g.cursor=g.hero+Vector2.RIGHT*280
		var aim=g.aim
		for y in [-45,0,45]: dummy(75,y)
		dummy(-450)
		var art=g.night_art
		art.skill_group(g)
		check(art._group.size()==3 and art.pincer_tip(g).begins_with("E ") and g.aim==aim,"E aims at group "+str(mask))
		g.card_cd=1
		art.skill_group(g)
		check(art.pincer_tip(g).is_empty(),"no prompt on cooldown")
		g.card_cd=0
		f.mains[0]=g.THROW
		f.equip(g)
		g.cursor=g.hero+Vector2.LEFT*295
		art.skill_group(g)
		check(art.pincer_tip(g).is_empty(),"distant throw uses actual landing")
		g.manual=false

func _capture(room,id):
	room.queue_redraw()
	await snap("n1351_"+id)

func _drill():
	g.new_hunt(true)
	g.pair=[g.CROW,g.WOLF]
	g.subtle=false
	g.guide=true
	var saved=g.checkpoint.duplicate(true)
	var original=f.mains.duplicate()
	await snap("n1351_menu")
	key(KEY_R)
	key(KEY_TAB)
	key(KEY_TAB)
	var room=g.trial_room
	check(room!=null and room.pincer_live(),"R then two Tabs")
	if room==null: return
	check(room.free_build.ranks==[1,1] and room.next_card()==g.WIND,"temporary practice upgrades")
	for i in 150: room.step(DT)
	check(room.pincer_ready() and room.pincer_live(),"both ranks before contact")
	await _capture(room,"approach")
	room.walking=Vector2.LEFT
	for i in 125: room.step(DT)
	check(room.pincer_result==1 and room.dash_cd<=0,"walk out without dash")
	await _capture(room,"exit")
	key(KEY_R)
	check(room.pincer_live() and room.pincer_batch==1 and room.card_cd<=0,"restart after escape")
	for i in 360: room.step(DT)
	check(room.pincer_result==-1,"contact fails the exercise")
	var time=room.elapsed
	key(KEY_E)
	key(KEY_Q)
	room.step(DT)
	check(room.elapsed==time and room.current()==g.CROW and room.card_cd<=0,"frozen result")
	key(KEY_R)
	for i in 166: room.step(DT)
	var art=room.night_art
	art.skill_group(room)
	check(art.pincer_tip(room).begins_with("E 聚风"),"gather cue")
	await _capture(room,"wind")
	room.guide=false
	room.subtle=true
	await _capture(room,"subtle")
	room.guide=true
	room.subtle=false
	key(KEY_E)
	room.swap_cue=room.night.reactions.opportunity(room)!=null
	art.skill_group(room)
	check(art.pincer_tip(room).begins_with("Q 换烬狼"),"ice to fire cue")
	room.other_card_cd=2
	check(not art.pincer_tip(room).contains("E "),"no second E hint when reserve on cooldown")
	room.other_card_cd=0
	await _capture(room,"switch")
	key(KEY_Q)
	check(room.card_cd<=0 and room.other_card_cd>0,"reserve skill ready")
	key(KEY_E)
	check(room.card_cd>0 and room.zones.any(func(z):return z.k=="wall"),"independent fire wall")
	for i in 30: room.step(DT)
	check(room.night.reactions.splash_count>0,"first shotgun shatters crowd after both E casts")
	await _capture(room,"fire")
	key(KEY_TAB)
	check(room.crossfire_drill and room.free_build.mains==original and not room.pincer_live(),"practice loadout removed")
	key(KEY_TAB)
	check(room.clash_drill and room.drill_archer==null,"clear archer for clash")
	key(KEY_TAB)
	check(room.swap_drill and room.drill_archer==null,"return to swap lesson")
	key(KEY_ESCAPE)
	check(g.mode=="free_menu" and g.checkpoint==saved and f.mains==original and f.ranks==[0,0],"isolated from run")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.save_path=""
	f=g.free_build
	_targets()
	await _drill()
	print("night escape failures: ",errors)
	quit(int(errors>0))
