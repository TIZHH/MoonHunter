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
	if g.practice!=null: g.practice.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://.build/cardless_"+id+".png")

func reload_boundary():
	var state=g.Checkpoint.snapshot(g)
	check(g.Checkpoint.restore(g,state),"restore "+g.mode+" "+str(g.wave))

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	key(KEY_ENTER)
	check(g.variant_index==g.Book.BARE and g.mode=="pick","fresh selection")
	await snap("pick")
	key(KEY_V)
	g.practice.set_process(false)
	key(KEY_E)
	check(g.practice.deck.is_empty() and g.practice.previous_card==-1,"bare practice")
	key(KEY_RIGHT)
	check(g.practice.deck.size()==2,"compare preset")
	key(KEY_LEFT)
	key(KEY_ESCAPE)
	key(KEY_ENTER)
	check(g.collection.is_empty() and g.deck.is_empty() and g.other_deck.is_empty(),"no hidden cards")
	reload_boundary()
	g.elapsed=3
	g.manual=true
	g.cursor=g.hero+Vector2.RIGHT*200
	await snap("bare")
	var foe=g.spawn(3,g.hero+Vector2.RIGHT*108)
	var pos=foe.p
	key(KEY_E)
	check(foe.ice>0 and foe.p==pos and g.borrowed.left==0 and g.previous_card==-1,"frost without pull or loan")
	await snap("skill")
	key(KEY_Q)
	g.card_cd=0
	key(KEY_E)
	check(g.combo_hits[g.FOX]>0 and g.borrowed.left==0,"shatter without a card")
	key(KEY_ESCAPE)
	await snap("pause")
	key(KEY_ENTER)
	g.finish_wave()
	reload_boundary()
	g.choices=[g.WIND,g.ECHO,g.FIRE]
	g.preview_choice=0
	key(KEY_R)
	check(g.practice==null,"no empty review")
	await snap("offer")
	key(KEY_V)
	g.practice.set_process(false)
	key(KEY_E)
	check(g.practice.borrowed.left==3,"trial uses reward strength")
	key(KEY_Q)
	key(KEY_TAB)
	key(KEY_E)
	check(g.practice.borrowed.left==0 and g.practice.deck.is_empty(),"same mask without reward")
	await snap("compare")
	key(KEY_TAB)
	check(g.practice.deck==[0] and g.collection.is_empty(),"try again without committing")
	key(KEY_ESCAPE)
	key(KEY_1)
	check(g.deck==[0] and g.other_deck.is_empty(),"first reward only on selected mask")
	key(KEY_E)
	await snap("reserve")
	reload_boundary()
	key(KEY_1)
	check(g.deck==[0] and g.other_deck==[0],"shared first card")
	g.activate("card",0,true)
	key(KEY_ENTER)
	check(g.deck==[0] and g.other_deck.is_empty() and is_equal_approx(g.power-g.other_power,0.15),"first reward power")
	foe=g.spawn(3,g.hero+Vector2.RIGHT*155)
	pos=foe.p
	key(KEY_E)
	check(foe.p!=pos and g.slot==0 and g.previous_card==g.WIND and g.borrowed.left==3,"one card adds pull and loan")
	await snap("one")
	key(KEY_Q)
	g.card_cd=0
	key(KEY_E)
	check(g.previous_card==g.WIND and g.link_notice.is_empty() and g.borrowed.left==0,"base skill is not a card")
	g.finish_wave()
	key(KEY_R)
	check(g.practice!=null and g.practice.turns.size()==1,"one card review")
	key(KEY_ESCAPE)
	key(KEY_0)
	key(KEY_1)
	key(KEY_ENTER)
	key(KEY_F)
	key(KEY_ENTER)
	g.damage(g.hunt.foe,99999)
	g.finish_wave()
	reload_boundary()
	check(g.hunt.copy_id==1 and g.collection.size()==2,"early elite copy")
	for mask in 4:
		g.pair=[mask,(mask+1)%4]
		g.begin_hunt(true)
		key(KEY_E)
		check(g.card_cd==4 and g.previous_card==-1 and g.last_card==g.Book.technique(mask,-1).name,"base skill "+str(mask))
		await snap("cast"+str(mask))
	for take_late in [false,true]:
		g.begin_hunt(true)
		for wave in 4:
			g.finish_wave()
			reload_boundary()
			key(KEY_1 if take_late and wave==2 else KEY_0)
			reload_boundary()
			if g.mode=="awaken":
				key(KEY_1)
				key(KEY_ENTER)
			check(g.mode=="deck","empty skips never block progression")
			key(KEY_ENTER)
			reload_boundary()
		check(g.boss!=null and g.awake==(0 if take_late else -1),"late awakening")
		var r=g.Trial.summary(g)
		check(g.Trial.valid_result(r),"short decks in results")
		for pair in g.Ledger.PAIRS:
			for rev in 2:
				r.opening=pair.duplicate()
				if rev: r.opening.reverse()
				var code=g.Ledger.decode(g.Ledger.encode(r))
				check(code.variant==g.Book.BARE and code.pair==r.opening and code.seed==r.seed,"share code")
	print("cardless failures: ",errors)
	quit(1 if errors else 0)
