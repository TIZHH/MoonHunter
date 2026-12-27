extends SceneTree

var g
var errors=0

func _initialize():
	call_deferred("run")

func check(ok,desc):
	if not ok:
		printerr("FAIL ",desc)
		errors+=1

func key(k,shift=false):
	var event=InputEventKey.new()
	event.shift_pressed=shift
	event.keycode=k
	event.pressed=true
	root.push_input(event,true)
	event.pressed=false
	root.push_input(event,true)

func click(x,y,right=false):
	var motion=InputEventMouseMotion.new()
	motion.position=Vector2(x,y)
	root.push_input(motion,true)
	var mouse=InputEventMouseButton.new()
	mouse.position=motion.position
	mouse.button_index=MOUSE_BUTTON_RIGHT if right else MOUSE_BUTTON_LEFT
	mouse.pressed=true
	root.push_input(mouse,true)
	mouse.pressed=false
	root.push_input(mouse,true)

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sound_on=false
	key(KEY_DOWN)
	key(KEY_ENTER)
	check(g.mode=="help","keyboard manual")
	key(KEY_C)
	check(g.mode=="library" and g.library_status(g.WIND)=="","general library")
	key(KEY_ESCAPE)
	key(KEY_ENTER)
	check(g.mode=="pick" and g.variant_index==g.Book.BARE,"manual to empty picker")
	key(KEY_TAB)
	key(KEY_2)
	key(KEY_TAB)
	key(KEY_ENTER)
	check(g.mode=="pick" and g.pair==[0] and g.variant_index==0,"no start or hidden variant with one mask")
	key(KEY_1)
	key(KEY_ENTER)
	check(g.mode=="pick" and g.pair.is_empty(),"cannot start with no masks")
	key(KEY_1)
	key(KEY_2)
	key(KEY_Q)
	key(KEY_C)
	check(g.library_status(g.WIND)=="起手牌" and g.pair==[1,0],"picker shows current starter")
	key(KEY_C)
	key(KEY_Q)
	key(KEY_ESCAPE)
	key(KEY_UP)
	key(KEY_ENTER)
	var original=g.shake_on
	key(KEY_2)
	check(g.mode=="settings" and g.shake_on!=original,"toggle shake")
	key(KEY_2)
	key(KEY_ENTER)
	check(g.mode=="title" and g.shake_on==original,"return from settings")
	await process_frame
	await process_frame
	click(287,395)
	check(g.mode=="pick","mouse start")
	if g.mode!="pick": g.activate("pick")
	await process_frame
	await process_frame
	click(801,337)
	check(g.pair==[0,2],"mouse replace mask")
	key(KEY_2)
	check(g.pair==[0,1],"keyboard replace mask")
	key(KEY_TAB)
	key(KEY_TAB)
	check(g.variant_index==1,"alternate build")
	key(KEY_ENTER)
	check(g.collection==[g.THROW,g.FUSE],"starter")
	key(KEY_SPACE)
	check(g.dash>0,"dash")
	click(671,440,true)
	check(g.hand==0 and g.slot==1,"right click")
	key(KEY_ESCAPE)
	check(g.mode=="pause","pause")
	var before=g.elapsed
	key(KEY_C)
	g._process(0.1)
	check(g.mode=="library" and g.elapsed==before,"no simulation during lookup")
	key(KEY_ESCAPE)
	check(g.mode=="pause","return to pause")
	key(KEY_ESCAPE)
	check(g.mode=="fight","resume")
	for turn in 4:
		g.finish_wave()
		if turn==0:
			await process_frame
			await process_frame
			key(KEY_LEFT)
			check(g.focused_choice()==2,"keyboard preview from no selection")
			key(KEY_C)
			key(KEY_C)
			check(g.mode=="reward" and g.focused_choice()==2,"preserve draft preview")
			await process_frame
			await process_frame
			click(252,337)
			check(g.collection.back()==g.choices[0] and g.preview_choice==-1 and g.deck==[0,1,2],"mouse overrides keyboard preview and equips")
		elif turn==2:
			g.hover=Vector2(250,210)
			key(KEY_LEFT)
			key(KEY_TAB)
			check(g.focused_choice()==2 and g.preview_slot==0 and g.mode=="reward","wrap choice and change slot")
			key(KEY_RIGHT)
			key(KEY_RIGHT)
			key(KEY_ENTER)
			check(g.collection.back()==g.choices[1] and g.preview_choice==-1,"take preview with enter")
		elif turn==1:
			key(KEY_KP_1,true)
			check(g.deck==[0,1,2,3],"equip before awakening")
		else:
			key(KEY_TAB)
			key(KEY_TAB)
			await process_frame
			await process_frame
			click(252,337,true)
			check(g.deck==[0,5,2,3] and g.reserve_cards().has(1) and g.awake==1,"right click sends old awakened card to reserve")
			key(KEY_C)
			check(g.library_status(g.collection[1]).contains("+"),"reserved awakened card in library")
			await process_frame
			await process_frame
			click(72,52)
			check(g.mode=="deck" and g.deck==[0,5,2,3],"mouse return from library to arrangement")
		if turn==1:
			check(g.mode=="awaken","awaken")
			g.activate("card",0)
			key(KEY_C)
			key(KEY_ESCAPE)
			check(g.mode=="awaken" and g.selected==0,"preserve pending awakening")
			check(g.mode=="awaken" and g.awake==-1,"select before committing")
			key(KEY_ESCAPE)
			check(g.selected==-1 and g.mode=="awaken","cancel awakening selection")
			key(KEY_KP_2)
			key(KEY_KP_ENTER)
			check(g.awake==1,"confirm selected card")
		check(g.mode=="deck","arrange")
		if turn==0:
			await process_frame
			await process_frame
			click(790,196,true)
			check(g.deck.size()==2,"put auto-equipped card away")
			await process_frame
			await process_frame
			click(258,362)
			check(g.deck.size()==3,"click spare")
			await process_frame
			await process_frame
			click(790,196,true)
			check(g.deck.size()==2,"right-click unequip")
			key(KEY_3)
			key(KEY_2)
			key(KEY_3)
			check(g.deck==[0,2,1],"numbered exchange")
			key(KEY_2,true)
			check(g.deck==[0,1],"keyboard reserve")
			key(KEY_KP_3)
			key(KEY_TAB)
			check(g.pair==[1,0],"reverse starter")
			var turns=g.preview_chain()
			check(turns.size()==2 and turns[0][0]==1 and g.other_deck==[0,1,2],"reverse keeps deck with owner")
			key(KEY_TAB)
		key(KEY_ENTER)
		check(g.mode=="fight","next")
	check(g.deck.size()==4 and g.boss!=null,"four slots and boss")
	var old_seed=g.hunt_seed
	g.pair.reverse()
	g.hp=1
	g.hurt("冲锋")
	g.step(0.016)
	check(g.mode=="end" and not g.win,"defeat")
	key(KEY_ENTER)
	check(g.mode=="fight" and g.hp==8 and g.awake==-1 and g.deck.size()==2,"reset")
	check(g.pair==[0,1] and g.hunt_seed!=old_seed,"fresh run keeps starting pair")
	var opening=g.enemies.duplicate(true)
	old_seed=g.hunt_seed
	g.finish_wave()
	var offer=g.choices.duplicate()
	g.activate("take",0)
	g.activate("reverse")
	g.activate("continue")
	g.hp=1
	g.hurt("冲锋")
	g.step(0.016)
	key(KEY_R)
	check(g.hunt_seed==old_seed and g.enemies==opening and g.variant_index==1,"retry restores initial encounter")
	for i in 30: g.spawn(0,g.CENTER)
	g.finish_wave()
	check(g.choices==offer,"draft independent of prior spawns")
	key(KEY_0)
	check(g.mode=="deck","skip draft")
	g.activate("continue")
	g.wave=4
	g.start_wave()
	g.damage(g.boss,99999)
	g.step(0.016)
	check(g.mode=="end" and g.win,"victory")
	key(KEY_ESCAPE)
	check(g.mode=="title","return")
	g.activate("pick")
	g.activate("go")
	g.finish_wave()
	g.hover=Vector2(-1,-1)
	key(KEY_RIGHT)
	key(KEY_ENTER,true)
	check(g.mode=="deck" and g.deck==[0] and g.collection[0]==g.choices[0],"shift enter equips preview")
	key(KEY_ENTER)
	key(KEY_T)
	check(g.mode=="fight","T ignored in combat")
	g.manual=true
	g.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(g.mode=="pause" and not g.manual and g.buttons.is_empty(),"focus loss clears live inputs")
	var paused_at=g.elapsed
	g.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	g._process(0.1)
	check(g.mode=="pause" and g.elapsed==paused_at,"focus return never resumes combat")
	await process_frame
	await process_frame
	var held=InputEventMouseButton.new()
	held.button_index=MOUSE_BUTTON_LEFT
	held.position=Vector2(638,530)
	held.pressed=true
	root.push_input(held,true)
	check(g.mode=="fight" and g.menu_press and not g.manual_input(),"resume click cannot redirect attack")
	held.pressed=false
	root.push_input(held,true)
	check(not g.menu_press,"menu click released")
	held.pressed=true
	root.push_input(held,true)
	check(not g.menu_press,"new combat press available for aim")
	held.pressed=false
	root.push_input(held,true)
	key(KEY_ESCAPE)
	key(KEY_T)
	check(g.mode=="title","T returns from pause")
	g.mode="end"
	key(KEY_T)
	check(g.mode=="title","T returns from results")
	print("control checks failed: ",errors)
	quit(1 if errors else 0)
