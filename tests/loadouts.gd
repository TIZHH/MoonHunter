extends SceneTree

var g
var errors=0

func _initialize():
	call_deferred("run")

func check(ok,reason):
	if not ok:
		errors+=1
		printerr("FAIL ",reason)

func key(k):
	var event=InputEventKey.new()
	event.keycode=k
	event.pressed=true
	root.push_input(event,true)
	event.pressed=false
	root.push_input(event,true)

func snap(id):
	if DisplayServer.get_name()=="headless": return
	g.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://.build/loadouts_"+id+".png")

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	g.trained=true
	g.pair=[g.CROW,g.FOX]
	g.variant_index=1
	g.hunt_seed=16
	g.begin_hunt(true)
	var target=g.spawn(3,g.hero+Vector2.RIGHT*114)
	target.hp=2000
	key(KEY_E)
	check(g.current()==g.CROW and g.previous_card==g.THROW and g.slot==1 and g.borrowed.source==g.FOX,"cast without switching")
	var delay=g.card_cd
	key(KEY_Q)
	check(g.current()==g.FOX and g.slot==0 and g.swaps==1 and g.card_cd==delay and g.borrowed.left==0,"switch only")
	key(KEY_Q)
	key(KEY_E)
	check(g.current()==g.FOX and g.swaps==1,"independent cooldowns")
	g.card_cd=0
	key(KEY_E)
	check(target.has("wire") and g.other_slot==1 and g.slot==1,"cross-mask throw to fuse")
	await snap("cast")
	g.mask_cd=0
	key(KEY_Q)
	check(g.slot==1 and g.borrowed.left==1 and g.previous_card==g.FUSE,"keep personal progress and shared last card")
	g.finish_wave()
	g.preview_choice=0
	await snap("reward")
	key(KEY_1)
	key(KEY_RIGHT)
	key(KEY_E)
	check(g.current()==g.FOX and g.deck==[1,0] and g.other_deck==[0,1,2],"independent deck")
	key(KEY_3)
	key(KEY_2)
	key(KEY_3)
	check(g.deck==[1,2,0] and g.other_deck==[0,1,2],"same reward available to both")
	await snap("deck")
	var state=g.Checkpoint.snapshot(g)
	var corrupt=state.duplicate(true)
	corrupt.other_deck=[0,0]
	check(not g.Checkpoint.valid(corrupt),"reject invalid reserve")
	g.begin_hunt(true)
	check(g.Checkpoint.restore(g,state) and g.current()==g.FOX and g.deck==[1,2,0],"resume editing")
	key(KEY_ENTER)
	check(g.current()==g.CROW and g.forms==[2,1,0,0] and g.deck==[0,1,2],"two routes locked")
	g.finish_wave()
	key(KEY_0)
	key(KEY_1)
	key(KEY_ENTER)
	key(KEY_ENTER)
	g.finish_wave()
	key(KEY_0)
	key(KEY_LEFT)
	key(KEY_E)
	key(KEY_RIGHT)
	await snap("mastery")
	key(KEY_ENTER)
	check(g.masteries==[1,2,0,0] and g.forms==[2,1,0,0],"mix routes")
	g.strikes[g.CROW]=2
	g.slot=1
	key(KEY_E)
	g.manual=true
	g.cursor=g.hero+Vector2.RIGHT*150
	g.attack_cd=0
	g.step(1.0/60)
	check(g.strikes[g.CROW]==0 and g.next_weapon().get("frost")==3,"keep matching opener after third strike")
	key(KEY_Q)
	var record=g.Trial.summary(g)
	check(g.Trial.valid_result(record) and record.cards[1]==g.FUSE and record.reserve[0]==g.FUSE and record.masteries==g.masteries,"record both decks in start order")
	g.mask_cd=0
	key(KEY_Q)
	check(g.next_weapon().get("frost")==3,"opener stays on its mask")
	g.attack_cd=0
	g.step(1.0/60)
	check(not g.next_weapon().has("title"),"opener spent once")
	for m in 4:
		for branch in [1,2]:
			g.pair=[m,(m+1)%4]
			g.begin_hunt(true)
			g.forms[m]=3-branch
			g.masteries[m]=branch
			g.manual=true
			g.cursor=g.hero+Vector2.RIGHT*155
			g.spawn(3,g.hero+Vector2.RIGHT*115).hp=5000
			for n in 3:
				check(g.next_weapon().get("title","")==("" if n<2 else g.Armory.boosted(m,branch).title),"solo cadence %d/%d/%d"%[m,branch,n])
				g.attack_cd=0
				g.step(1.0/60)
			check(g.strikes[m]==0 and g.swaps==0 and g.combo==3,"solo reset")
			if m==g.CROW and branch==1:
				check(g.shots.size()==11,"two heavy arrows then radial volley")
				await snap("solo")
	print("loadouts failures: ",errors)
	quit(1 if errors else 0)
